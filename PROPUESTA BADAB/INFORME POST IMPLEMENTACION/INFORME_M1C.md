# INFORME POST IMPLEMENTACION - M1-C

**Fecha:** 2026-12-15
**Alcance:** M1-C (Location IDs, ownership por sistema/planeta, transferencia atomica con audit trail y proyeccion a legacy)
**Plan de referencia:** `PROPUESTA BADAB/PLAN_IMPLEMENTACION_M1.md` (seccion M1-C) y prompt de entrega M1-C
**Depende de:** M1-A (schema, save/load, migracion) y M1-B (actor registry), ya registrados en el proyecto
**Estado:** Implementado y verificado de forma estatica. Verificacion en runtime pendiente de rebuild (F5) por parte del usuario.

---

## 1. Resumen

M1-C agrega la capa de territorio sobre el estado politico de M1-A y el registry de M1-B, sin tocar gameplay legacy:

- Identidad duradera: `system_id` (string estable derivado del nombre) e indice de planeta 0-based persistido. Nunca `obj_star.id`, que cambia en cada carga.
- Ownership como datos planos en `global.political_state.ownership` (la misma coleccion que M1-A valida y persiste): actor IDs por sistema y por planeta, nunca numeros de faccion ni referencias a instancias.
- Unica via de escritura: `territory_transfer()`. Valida primero, muta, registra un fact de auditoria con `operation_id`, proyecta a `p_owner` legacy y hace rollback del registro si la proyeccion falla.
- Adapter unidireccional: `p_owner_actor` (autoridad) -> `p_owner` (proyeccion legacy). Nada lee `p_owner` de vuelta al registro.

---

## 2. Arquitectura final

Cuatro assets reales, colgados de la carpeta `save_load`, con `.yy` copiado de `scr_political_schema.yy` y entrada en `ChapterMaster.yyp` en orden alfabetico:

| Asset | Responsabilidad |
|---|---|
| `scripts/scr_location_ids/scr_location_ids.gml` | `location_*`: slugs de sistema, claves de planeta 0-based, ensure/resolucion sobre `obj_star` |
| `scripts/scr_territory_ownership/scr_territory_ownership.gml` | `territory_*`: get/set/find de ownership, validacion de actores y de claves |
| `scripts/scr_territory_transfer/scr_territory_transfer.gml` | `territory_transfer()` atomica + fact + event log + rollback |
| `scripts/scr_compat_ownership/scr_compat_ownership.gml` | `compat_adapter_*`: proyeccion ownership -> `p_owner` legacy |

30 funciones nuevas en total, sin colisiones de nombres en todo el proyecto (existe un `location_out_of_player_control` preexistente en `scr_mission_functions`; no se toco).

---

## 3. Modelo de datos

Ownership entry (identico a la forma que `political_state_validate_ownership` de M1-A exige):

```gml
{
    system_id: "system_deliverance",
    system_owner_actor_id: "player_chapter",
    planet_owner_actor_id: { "0": "player_chapter", "1": "player_chapter" },
    planet_controller_actor_id: {},
    planet_occupant_actor_id: {},
    recognized_by: [],
    contested: false,
    last_transfer_turn: 140,
}
```

Claves de planeta: **0-based canonico** (`"0"` = primer planeta). El adapter proyecta `planet_owner_actor_id["0"]` -> `p_owner[1]`, etc. `territory_planet_key_index()` centraliza la validacion: clave decimal canonica sin ceros a la izquierda, dentro del rango del sistema (planetas de la estrella si esta viva, `0..7` en el plano politico puro, correspondiente a `PLANET_ARRAY_SIZE = 9` con slot 0 sin usar).

Fact de auditoria (forma de M1-A, scope `location`):

```gml
{
    fact_id: "fact_transfer_140_system_deliverance_0",
    scope: "location",
    subject_id: "system_deliverance",
    confirmed: true,
    content: { type: "territory_transferred", system_id, planet_key,
               previous_owner, new_owner, transfer_type, operation_id, reason },
    source_turn: 140,
    source_actor: "player_chapter",
}
```

---

## 4. API publica

### 4.1 Location IDs

| Funcion | Retorno | Semantica |
|---|---|---|
| `location_system_id(_name)` | String | `"system_" + political_legacy_slug(name)`; reutiliza el slug de M1-A para que los IDs ensureados coincidan con los de la migracion. |
| `location_planet_key(_index)` | String | Clave canonica 0-based. |
| `location_planet_key_index(_key)` | Real | Parse no lanzador; -1 si la clave no es canonica o sale de rango. |
| `location_find_star_by_system_id(_id, _exclude)` | Instancia o `noone` | Primera estrella viva con ese `system_id`. |
| `location_find_star_by_name(_name)` | Instancia o `noone` | Primera estrella viva con ese nombre. |
| `location_ensure_system_id(_star)` | String | Usa el existente; si no, genera desde `star.name`, verifica unicidad y lo asigna. |
| `location_ensure_planet_index(_entry, _index)` | Real | Usa `planet_index` existente (mismatch = corrupcion, lanza); si no, lo asigna y lo escribe en `star.p_planet_index[planet]` para que `PlanetData.save()` lo persista. |
| `location_resolve_system_id(_star_or_name)` | String | Acepta instancia, ID existente o nombre; sin estrella viva deriva del nombre (capa politico pura). |

### 4.2 Ownership

| Funcion | Retorno | Semantica |
|---|---|---|
| `territory_ownership_get(_system_id)` | Struct | Get-or-create con la forma completa (maps vacios, `contested: false`, `last_transfer_turn: 0`). |
| `territory_ownership_find(_system_id)` | Struct/undefined | Lectura sin efecto secundario. |
| `territory_owner_get(_system_id, _planet_key)` | String | Actor ID o `""`. |
| `territory_owner_set(_system_id, _planet_key, _actor_id)` | Bool | Primitiva interna de escritura; valida actor activo y clave canonica; estampa `last_transfer_turn`. El gameplay debe pasar por `territory_transfer()`. |
| `territory_system_owner_get(_system_id)` | String | Owner del sistema; si no hay explicito, deriva del planeta capital (`"0"`). |
| `territory_owner_validate(_actor_id)` | Bool | Existe en registry y `status == "active"`; los tombstones no pueden recibir territorio. |
| `territory_planet_key_index(_system_id, _planet_key)` | Real | Indice 0-based valido o -1. |

### 4.3 Transfer

`territory_transfer(_system_id, _planet_key, _new_owner_actor_id, _transfer_type, _options = undefined)`

Orden de ejecucion:

1. Validaciones duras de argumentos (tipos, tipo de transfer en `capture | negotiated | ceded | secession`, `options` con claves solo `previous_owner_actor_id`, `reason`, `force`; clave desconocida lanza).
2. Validaciones de estado que devuelven `{ success: false, reason: ... }` sin mutar nada: `unknown_system`, `invalid_planet_key`, `invalid_new_owner` (inexistente o no activo), `owner_already_holds_territory` (no-op), `stale_previous_owner` (si `options.previous_owner_actor_id` no coincide y `force` es `false`).
3. Mutacion atomica: `territory_owner_set` (que estampa el turno), `system_owner_actor_id` cuando la clave es `"0"`, `contested = false`.
4. Fact de auditoria con `operation_id` unico (`transfer_<turn>_<system>_<planet>`, sufijo `_2`, `_3`, ... si el mismo turno ya transfirio el mismo planeta).
5. `compat_adapter_sync_all_ownership()` dentro de `try`: si la proyeccion falla, se restaura el mapa de planetas (o se elimina la clave nueva), el owner del sistema, `contested`, `last_transfer_turn`, se elimina el fact y se relanza el error.
6. Event log al jugador y `LOGGER.info`.
7. Retorno de exito con `success`, `operation_id`, `previous_owner`, `new_owner`, `system_id`, `planet_key`, `transfer_type`, `turn`.

### 4.4 Adapter

| Funcion | Retorno | Semantica |
|---|---|---|
| `compat_adapter_actor_to_faction(_actor_id)` | Real | `faction_ref` del actor o 0. |
| `compat_adapter_sync_ownership()` | Bool | Alias del sync completo (mismo patron que `actor_registry_delete` en M1-B). |
| `compat_adapter_sync_all_ownership()` | Bool | Ensura `system_id` en todas las estrellas vivas y proyecta todos los sistemas registrados. |
| `compat_adapter_project_system(_entry)` | Bool | Escribe `p_owner[indice + 1]` por cada clave del mapa; sistema sin estrella viva se omite (solo existe en la capa politica). |
| `compat_adapter_get_ownership(_faction)` | Real | Numero de planetas que la faccion tiene en la proyeccion legacy; 0 si ninguno. |

---

## 5. Integracion

| Archivo | Cambio |
|---|---|
| `objects/obj_star/Create_0.gml` | `system_id = "";` (se persiste solo: `copy_serializable_fields` copia strings que no empiezan por `p_`) y `p_planet_index = array_create(PLANET_ARRAY_SIZE, 0);` (se persiste via el loop `p_*` de `PlanetData.save()`/`deserialize`, igual que el resto de arrays de planeta). |
| `scripts/scr_load/scr_load.gml:117` | `compat_adapter_sync_ownership()` tras `political_load_from_game_save` (parte 3; las estrellas ya existen desde la parte 2). |
| `scripts/scr_political_migration/scr_political_migration.gml:538` | Claves de planeta de la migracion cambiadas de `string(planet)` a `string(planet - 1)` (ver decision 11.1). |
| `ChapterMaster.yyp` | 4 entradas nuevas de script. |
| `scripts/scr_save/scr_save.gml` | Sin cambios: `political_save_write` ya persiste `ownership`. |

`obj_star` no recibio enganches adicionales: el ensure de `system_id` es lazy (desde el adapter y desde `territory_transfer`), de modo que ninguna estrella con nombre vacio pueda romper la carga. Sembrar ownership en partida nueva queda para M1-G.

---

## 6. Decisiones y desviaciones

| Tema | Decision | Motivo |
|---|---|---|
| 11.1 Claves de planeta 0-based en la migracion | Cambio de una linea en `political_migration_create_ownership` (M1-A) | El prompt fija `"0"` como primera clave y el adapter mapea `"0" -> p_owner[1]`; la migracion de M1-A escribia claves 1-based, lo que habia dejado la proyeccion corrida un planeta en toda partida migrada. Sin este ajuste, test 1 y test 2 del prompt no podian pasar juntos. Los saves previos a este cambio con `Political` migrado tendrian claves viejas: ningun save de esa era ha pasado por runtime (verificacion de M1-A/B pendiente), y el nuevo formato entra antes de que existan. |
| `p_owner` vive en `obj_star`, no en `obj_controller` | El adapter escribe en `obj_star.p_owner` | Verificado en el codigo: todas las referencias de `obj_controller` a `p_owner` estan dentro de `with (obj_star)`. El test 2 del prompt (`obj_controller.p_owner[1]`) es incorrecto para este proyecto; el equivalente real es `_star.p_owner[1] == eFACTION.PLAYER`. |
| Placeholder del prompt (`disposition[_faction] = _faction`) descartado | Proyeccion real: `p_owner[indice + 1]` | El propio prompt lo marca como placeholder y remite a `obj_star.p_owner`. |
| `options` con claves estrictas | Clave desconocida lanza | Mismo criterio que `actor_query_validate_filter` (M1-B): un typo no debe pasar en silencio. |
| Fallo de sync = rollback + rethrow | No se devuelve `success: false` | Error interno (corrupcion/proyeccion invalida) debe ser loud; el rollback garantiza que ownership y `p_owner` nunca queden en desacuerdo. |
| `ensure_planet_index` con mismatch lanza | El indice persistido manda; contradecir el slot es corrupcion | Los planetas no se reordenan; un desacuerdo indica save danado. |
| Rango politico sin estrella: `0..7` | `PLANET_ARRAY_SIZE - 2` | El prompt dice "0-3" como ejemplo de sistema de 4 planetas; el limite real del juego son 8 planetas por estrella. `"99"` sigue rechazado. |
| Fact `scope: "location"` | Valor ya whitelisteado en `political_fact_scopes()` de M1-A | Sin cambios de schema. |
| `compat_adapter_get_ownership` = conteo de planetas | El prompt pide `Real` y "0 si no hay owner" | Es la unica lectura real util para UI legacy; el valor de `p_owner` de un planeta se lee directo del array. |
| Ubicacion: 4 assets `scr_*` en `save_load`, no `m1_territory/` | Igual que M1-B | GameMaker exige un script por asset; el propio prompt lista las rutas `scripts/scr_*/` en entregables. |

---

## 7. Verificacion realizada

Estatica (sin compilador local):

- 30 funciones `location_*` / `territory_*` / `compat_*` definidas, cada una una sola vez en el proyecto; sin colision con `location_out_of_player_control` ni con funciones built-in.
- Las 14 funciones del contrato del prompt existen con firma y nombres exactos (`location_system_id`, `location_planet_key`, `location_ensure_system_id`, `location_ensure_planet_index`, `location_resolve_system_id`, `territory_ownership_get`, `territory_owner_get`, `territory_owner_set`, `territory_system_owner_get`, `territory_owner_validate`, `territory_transfer`, `compat_adapter_sync_ownership`, `compat_adapter_sync_all_ownership`, `compat_adapter_actor_to_faction`) mas las auxiliares documentadas.
- Los 4 `.yy` son identicos al de `scr_political_schema.yy` salvo el nombre; `ChapterMaster.yyp` con llaves balanceadas 3306/3306 y las 4 entradas nuevas en orden alfabetico.
- Los 4 `.gml`: ASCII puro, LF, sin tabs, llaves y parentesis balanceados, terminan en linea vacia.
- Coherencia con M1-A: la entry vacia de ownership pasa `political_state_validate_ownership`; el fact pasa `political_state_validate_facts` (scope `location` whitelisteado); las referencias de actor pasan `political_validate_cross_references`.
- Caminos criticos simulados: transfer rechazada por sistema/clave/actor/owner-igual/stale no muta nada; transfer exitosa actualiza mapa + owner de sistema en clave "0" + `contested` + turno, crea fact unico, proyecta `p_owner[1]`, loguea; fallo de sync restaura todo y elimina el fact.

Pendiente de runtime: rebuild (F5), partida migrada, transfer real y save/load (seccion 9).

---

## 8. Riesgos y limitaciones conocidas

- **Saves con claves 1-based (pre-correccion 11.1):** si existiera un save con `Political.ownership` generado antes de este cambio, sus claves estarian corridas un planeta. No se normaliza silenciosamente: transfer y adapter validan rango contra la estrella, y un desacuerdo grave falla loud.
- **Estrellas desactivadas:** `with (obj_star)` no ve instancias desactivadas (el juego desactiva estrellas lejos del jugador en algunos flujos). El sync se ejecuta en carga y tras transfer, cuando el sector esta activo.
- **Nombres de estrella duplicados:** `location_ensure_system_id` lanza en colision, igual que la migracion de M1-A. Las 30 partidas reales inspeccionadas en M1-A no tienen duplicados.
- **Controller/occupant sin proyeccion legacy:** `planet_controller_actor_id` y `planet_occupant_actor_id` se registran pero `p_owner` solo refleja owner; son concepto de M4+.
- **El adapter ensura `system_id` en todas las estrellas vivas:** primera vez que corre sobre un save viejo, asigna IDs derivados del nombre; son deterministas y coinciden con la migracion.

---

## 9. Pruebas sugeridas (runtime)

```gml
// Requiere un estado politico inicializado (carga de partida migrada o political_state_reset()).

// 1. Ownership get-or-create
var _entry = territory_ownership_get("system_test");
show_debug_message(_entry.system_id);                        // system_test
show_debug_message(string(struct_get_names(_entry.planet_owner_actor_id))); // vacio

// 2. Transfer basica (en partida migrada, sobre un planeta enemigo o no player)
var _r = territory_transfer("system_vespae", "0", "player_chapter", "capture");
show_debug_message(string(_r.success));                      // 1
show_debug_message(_r.operation_id);                         // transfer_<turn>_system_vespae_0
show_debug_message(territory_owner_get("system_vespae", "0")); // player_chapter
show_debug_message(string(territory_system_owner_get("system_vespae"))); // player_chapter (derivado del capital)

// 3. Proyeccion legacy (con la estrella viva)
compat_adapter_sync_ownership();
with (obj_star) {
    if (system_id == "system_vespae") {
        show_debug_message(string(p_owner[1] == eFACTION.PLAYER)); // 1
    }
}

// 4. No-op
var _r2 = territory_transfer("system_vespae", "0", "player_chapter", "capture");
show_debug_message(string(_r2.success) + " " + _r2.reason);   // 0 owner_already_holds_territory

// 5. Actor inexistente
var _r3 = territory_transfer("system_vespae", "0", "nonexistent", "capture");
show_debug_message(string(_r3.success) + " " + _r3.reason);   // 0 invalid_new_owner

// 6. Clave invalida
var _r4 = territory_transfer("system_vespae", "99", "player_chapter", "capture");
show_debug_message(string(_r4.success) + " " + _r4.reason);   // 0 invalid_planet_key

// 7. Audit trail
var _facts = political_state_get().facts;
show_debug_message(_facts[array_length(_facts) - 1].fact_id); // fact_transfer_...
show_debug_message(string(compat_adapter_get_ownership(eFACTION.PLAYER))); // >= 1

// 8. Save + load: ownership persiste y p_owner queda sincronizado tras la carga.
```

---

## 10. Revision posterior y correcciones aplicadas

Tras una auditoria del entregable contra el prompt se detectaron y corrigieron dos defectos propios:

1. **`is_real()` sobre IDs de instancia** en `location_ensure_system_id` y `location_resolve_system_id`. En runtimes modernos de GameMaker un ID de instancia puede no ser `real` (tipo `ref`), de modo que esas validaciones podian rechazar estrellas validas. Se sustituyeron por `instance_exists()`, el chequeo canonico. `location_resolve_system_id` ahora ramifica por `is_string` y despues por `instance_exists`, sin depender del tipo numerico.
2. **Orden alfabetico de `scr_compat_ownership` en `ChapterMaster.yyp`.** La entrada quedo inicialmente antes de `scr_company_load`, pero `company_* < compat_*`. Se movio a entre `scr_company_view` y `scr_complex_colour_kit`. El archivo sigue balanceado (3306/3306 llaves) y la entrada aparece una sola vez.

Estado tras las correcciones: contrato funcional del prompt cumplido; las unicas diferencias literales restantes son los tests 1 y 2 del prompt (mal planteados para este proyecto, ver seccion 6 y seccion 9) y el rango de ejemplo "0-3". La verificacion en runtime sigue pendiente de F5.

---

## 11. Siguiente paso

1. Abrir `ChapterMaster.yyp`, Clean y Rebuild; confirmar que no hay errores de script.
2. Cargar una partida migrada: confirmar `POLITICAL ownership projected to legacy p_owner` en el log y que `p_owner` no cambio (migracion -> ownership -> proyeccion es un no-op).
3. Correr las pruebas de la seccion 9 y guardar/cargar tras una transfer.
4. Continuar con **M1-D** (`scr_compat_adapter`, `scr_compat_disposition`, `scr_compat_faction_status`, `scr_compat_fleets`).

---

## 12. Correcciones post revision M1-C/M1-G

- `territory_transfer()` reutiliza `fact_registry_create()` para el fact de auditoria y
  `fact_registry_destroy()` en el rollback, eliminando la mutacion directa de `facts` y el
  helper defectuoso bajo copy-on-write.
- `compat_adapter_project_system()` limpia a `eFACTION.NONE` los planetas sin clave en el
  registro, de modo que la proyeccion es simetrica.
- `location_resolve_system_id()` devuelve intacto cualquier string con prefijo `system_`,
  evitando reinterpretar IDs durables como nombres de estrella.
- `compat_adapter_init()` ahora solo proyecta ownership; los arrays legacy de diplomacia no
  se sobreescriben en carga (detalle en `INFORME_M1D.md`, seccion 9).

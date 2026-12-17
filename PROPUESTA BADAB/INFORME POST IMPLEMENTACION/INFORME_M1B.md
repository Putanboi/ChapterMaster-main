# INFORME POST IMPLEMENTACION - M1-B

**Fecha:** 2026-12-15
**Alcance:** M1-B (Actor Registry: CRUD, tombstones, validacion, persistencia y consultas)
**Plan de referencia:** `PROPUESTA BADAB/PLAN_IMPLEMENTACION_M1.md` (seccion M1-B) y prompt de entrega M1-B
**Depende de:** M1-A (schema, save/load y migracion 0 -> 1), ya registrado en el proyecto
**Estado:** Implementado y verificado de forma estatica. Verificacion en runtime pendiente de un rebuild y una prueba de carga por parte del usuario.

---

## 1. Resumen

M1-B agrega el registro de actores sobre la capa politica de M1-A, sin tocar gameplay:

- Los actores viven en `global.political_state.actors`. No hay store paralelo: el registry lee y escribe la misma coleccion que M1-A ya persiste en `GameSave.Political.actors`.
- CRUD con IDs unicos y estables (`actor_registry_*`), sin borrado real.
- Borrado logico (tombstone): `status = "destroyed"` + `destroyed_turn`, el registro queda en el array para que relations, facts y ownership sigan apuntando a un actor valido.
- Validacion estricta de la forma del actor, sin `economy` (reservado para M2).
- Persistencia determinista: actores ordenados por `actor_id`, duplicados rechazados.
- Consultas por ID, tipo, `faction_ref` y filtro compuesto, con validacion de claves.

Nada del juego llama todavia a esta API (verificado: cero llamadas fuera de los cuatro assets). El comportamiento legacy queda inalterado; la integracion es M1-G.

---

## 2. Arquitectura final

El plan proponia `scripts/m1_actor/` con cuatro `.gml`. GameMaker no admite un asset con varios scripts, asi que la implementacion quedo en cuatro **assets reales**, colgados de la misma carpeta `save_load` que M1-A:

| Asset | Responsabilidad |
|---|---|
| `scripts/scr_actor_definition/scr_actor_definition.gml` | Tipos de actor, normalizacion, defaults M1, validacion estructural |
| `scripts/scr_actor_registry/scr_actor_registry.gml` | `create` / `update` / `destroy` (+ alias `delete`), IDs unicos, tombstones |
| `scripts/scr_actor_persistence/scr_actor_persistence.gml` | `serialize` / `deserialize` del array de actores |
| `scripts/scr_actor_queries/scr_actor_queries.gml` | `get`, `exists`, `find`, `get_by_type`, `get_by_faction` |

Cada uno tiene su `.yy` con `parent: folders/Scripts/save_load.yy` y esta registrado en `ChapterMaster.yyp` (lineas 801-804, en orden alfabetico). Por M1-B el `.yyp` solo gano esas cuatro lineas.

Reparto de funciones: 30 en total, sin definiciones duplicadas en todo el proyecto.

---

## 3. Modelo de datos del actor

```gml
{
    actor_id: "npc_chapter_raven_guard",   // string lowercase ASCII, unico, nunca se reusa
    actor_type: "npc_chapter",             // ver lista en seccion 5
    faction_ref: eFACTION.IMPERIUM,        // solo compatibilidad legacy
    display_name: "Raven Guard",
    status: "active",                      // active | inactive | destroyed | succeeded
    home_system_id: "system_deliverance",  // puede ser "" si no hay sede
    capabilities: { military: 100, political: 75 },
    relations: [],                         // IDs de relacion
    memory_fact_ids: [],                   // IDs de hecho conocidos
    goals: [],                             // vacio en M1
    tags: ["loyalist"],
}
```

Campos opcionales: todos menos `actor_id`, `actor_type`, `faction_ref` y `display_name`. Los opcionales ausentes toman defaults M1 (`status: active`, `home_system_id: ""`, `capabilities: {}`, arrays vacios). `destroyed_turn` solo aparece en tombstones.

Sin `economy`. El builder (`actor_definition_create`) nunca lo emite.

---

## 4. API publica

### 4.1 Registry

| Funcion | Retorno | Semantica |
|---|---|---|
| `actor_registry_create(_data)` | `String` (actor_id) | Valida, normaliza y agrega. Genera ID si se omite. ID duplicado lanza error. |
| `actor_registry_update(_actor_id, _data)` | `Bool` | Update parcial, revalida el registro completo. `false` si el actor no existe. |
| `actor_registry_destroy(_actor_id)` | `Bool` | Tombstone. `false` si no existe o ya estaba destruido. |
| `actor_registry_delete(_actor_id)` | `Bool` | Alias exacto de `destroy` (el plan usa los dos nombres). |

### 4.2 Consultas

| Funcion | Retorno | Semantica |
|---|---|---|
| `actor_registry_get(_actor_id)` | `Struct` o `undefined` | Incluye tombstones. |
| `actor_registry_exists(_actor_id)` | `Bool` | Incluye tombstones. |
| `actor_registry_find(_filter)` | `Array<String>` | IDs ordenados. Todas las condiciones del filtro deben cumplirse. |
| `actor_registry_get_by_type(_actor_type)` | `Array<String>` | Atajo de `find({actor_type: ...})`. |
| `actor_registry_get_by_faction(_faction_ref)` | `Array<String>` | Atajo de `find({faction_ref: ...})`. |

Claves de filtro soportadas: `actor_id`, `actor_type`, `faction_ref`, `status`, `home_system_id`, `display_name`, `tags`. `tags` exige que esten todos los tags listados. Clave desconocida o valor de tipo incorrecto lanzan error (un typo no devuelve una lista vacia en silencio).

### 4.3 Persistencia

| Funcion | Retorno | Semantica |
|---|---|---|
| `actor_persistence_serialize()` | `Array<Struct>` | Copia validada, plain data, ordenada por `actor_id`. |
| `actor_persistence_deserialize(_actors_array)` | `Bool` | Valida, rechaza duplicados, ordena y reemplaza `political_state.actors`. |

### 4.4 Definicion

| Funcion | Retorno | Semantica |
|---|---|---|
| `actor_definition_validate(_data)` | `Bool` | `true` o lanza con path exacto (`[Actor] Political.actors[3].capabilities.military: expected a real`). |
| `actor_definition_create(_data, _context)` | `Struct` | Valida, aplica defaults y devuelve copia profunda. |
| `actor_definition_types()` | `Array<String>` | Tipos aceptados. |
| `actor_definition_type_is_valid(_actor_type)` | `Bool` | Chequeo puntual. |
| `actor_definition_generate_id(_actor_type, _display_name)` | `String` | ID base `<tipo>_<slug>`. |

---

## 5. Validacion

Reglas de `actor_definition_validate` (espejo de `political_state_validate_actors` de M1-A, para que un actor del registry siempre sobreviva a `political_save_write`):

| Campo | Regla |
|---|---|
| Struct | Debe ser struct; campos desconocidos lanzan error. |
| `actor_id` | String no vacio, solo `a-z`, `0-9` y `_`. |
| `actor_type` | Debe estar en la whitelist. |
| `faction_ref` | Numerico y en `0 .. eFACTION._COUNT - 1`. Se usa `is_numeric` por el enum int64 (leccion de M1-A, incidente 6.2). |
| `display_name` | String no vacio. |
| `status` | `active`, `inactive`, `destroyed` o `succeeded` (via `political_actor_statuses()`). |
| `home_system_id` | String (vacio permitido). |
| `capabilities` | Struct cuyos valores son `real`. |
| `relations`, `memory_fact_ids`, `goals`, `tags` | Arrays de strings. |
| `destroyed_turn` | `real` cuando esta presente. |
| `economy` | Ausente o struct vacio. Cualquier contenido lanza error (`reserved for M2`). |

Tipos de actor aceptados: `player_chapter`, `npc_chapter`, `imperial_authority`, `governor`, `fleet`, `institution`, `warband`, `compatibility_macro`.

`compatibility_macro` no estaba en el prompt, pero es obligatorio: la migracion 0 -> 1 de M1-A crea esos actores. Sin el en la whitelist, el primer save/load de una partida migrada habria fallado.

---

## 6. Tombstones

```gml
actor_registry_destroy("npc_chapter_x");
// status = "destroyed", destroyed_turn = political_runtime_turn()
// el struct sigue en political_state.actors
```

Reglas aplicadas:

- No se borra nunca del array: no existe ningun `array_delete` sobre actores.
- `destroy` es idempotente: una segunda llamada devuelve `false` y no reescribe `destroyed_turn`.
- Un tombstone es terminal: `actor_registry_update` lanza error sobre actores destruidos.
- Poner `status: "destroyed"` por `update` esta prohibido (`must be tombstoned with actor_registry_destroy()`), para que ningun tombstone quede sin turno.

Consecuencia esperada: `political_validate_cross_references` sigue aceptando relations, facts y ownership que referencien al actor destruido.

---

## 7. Identidad de actores

- `actor_id` es la identidad real; `faction_ref` es solo lectura legacy.
- Si `create` recibe `actor_id`, se respeta y se valida. Si ese ID ya existe (aunque sea un tombstone) lanza `Duplicate actor_id ... IDs are never reused`.
- Si se omite, se genera `<actor_type>_<slug(display_name)>` (slug ASCII lowercase, separadores colapsados). En colision se agrega sufijo numerico: `npc_chapter_test_warband_2`, `_3`, etc.
- IDs reservados (por ejemplo `POLITICAL_PLAYER_ACTOR_ID = "player_chapter"`) se siguen pasando explicitos; el generador no los adivina.
- Un actor nunca se renombra: `update` lanza si `_data.actor_id != _actor_id`.
- El charset restringido es deliberado: `actor_id` se usa dentro de claves de par (`from|to`) y de lookups de guardado.

---

## 8. Persistencia y determinismo

- `political_save_write()` de M1-A embebe `global.political_state.actors` directamente, asi que los actores creados por el registry ya se guardan sin cambios adicionales.
- `actor_persistence_serialize()` devuelve la forma canonica del array (`Political.actors`): validada, copia profunda (no aliasa el estado vivo) y ordenada por `actor_id`.
- `actor_persistence_deserialize()` valida entrada por entrada con path (`Political.actors[i]`), rechaza `actor_id` duplicados y ordena antes de asignar.
- `actor_definition_create` devuelve copia profunda: los structs en GML son referencias, y el registry no debe compartir `capabilities` ni arrays con el payload del llamador.

---

## 9. Consultas

- Todas las consultas incluyen tombstones. Es intencional: relations, facts y ownership siguen resolviendo. Para actores vivos: `actor_registry_find({status: "active"})`.
- `find` devuelve IDs (no structs) ordenados, para que el consumidor no mute el estado por accidente.
- `get` devuelve el struct vivo: mutarlo es equivalente a mutar el registry. Es la unica via de escritura directa y queda documentado.
- `find({})` devuelve todos los IDs registrados.

---

## 10. Puntos de integracion

M1-B no agrega llamadas al juego. Depende de los puntos que M1-A ya tiene:

| Archivo | Punto | Funcion |
|---|---|---|
| `objects/obj_controller/Create_0.gml:1108` | Partida nueva | `political_state_reset(turn)` (crea el estado vacio que el registry usa) |
| `objects/obj_saveload/Create_0.gml:8` | Inicializacion | `GameSave.Political = political_save_write(0)` |
| `scripts/scr_save/scr_save.gml:82` | Guardado | `political_save_write(obj_controller.turn)` |
| `scripts/scr_load/scr_load.gml:115` | Carga | `political_load_from_game_save(...)` |
| `scripts/scr_load/scr_load.gml:164` | Post carga | `political_load_validate_post_load()` |

`actor_persistence_deserialize()` **no** esta enganchado en `scr_load`: la carga sigue adoptando la seccion tal cual la trata M1-A. Engancharlo (y con ello el rechazo de duplicados en load) corresponde a M1-G.

---

## 11. Decisiones y desviaciones

| Tema | Decision | Motivo |
|---|---|---|
| Ubicacion | Cuatro assets en `scripts/scr_actor_*/`, no `scripts/m1_actor/` | GameMaker exige un script por carpeta con `.gml` + `.yy` |
| Store | `global.political_state.actors` | Una sola fuente de verdad; el save de M1-A ya la persiste |
| `compatibility_macro` | Agregado a la whitelist | La migracion de M1-A lo crea; sin el, save/load de partidas migradas falla |
| `economy` | Se rechaza con contenido, se tolera vacio | La migracion escribe `economy: {}`; romperlo ahi rompia los saves migrados |
| `actor_registry_delete` | Alias de `destroy` | El plan nombra la operacion de las dos formas; misma semantica |
| `update` sobre tombstone | Lanza error | Los tombstones son terminales; evita resurrecciones silenciosas |
| `update` con `status: destroyed` | Lanza error | Obliga a `destroy()` para que `destroyed_turn` siempre exista |
| Actor inexistente en `update`/`destroy` | `false` | Contrato `Bool` de la API pedida; los datos invalidos siguen lanzando |
| Validacion | Lanza con path en vez de devolver `false` | Consistente con `political_state_validate` de M1-A |
| Filtros | Clave/valor invalidos lanzan | Un typo no debe devolver lista vacia |
| `actor_type` | Whitelist estricta | El prompt pide validar tipo; ademas permite detectar datos corruptos |
| Copia en `create` | Copia profunda del payload | Los structs GML son referencias; el registry debe poseer sus registros |

---

## 12. Verificacion realizada

Estatica (sin compilador local disponible):

- 30 funciones `actor_*` definidas, sin duplicados en todo el proyecto (scripts y objects).
- Las 10 funciones del contrato pedido existen con la firma esperada: `actor_registry_create/get/update/destroy/find/get_by_type/get_by_faction`, `actor_persistence_serialize/deserialize`, `actor_definition_validate`.
- Los cuatro `.yy` son identicos al de `scr_political_schema.yy` salvo el nombre (mismo `parent`, mismas claves). ASCII, LF, sin BOM.
- `ChapterMaster.yyp`: 1337 entradas de recurso, todas con ruta existente en disco; sin nombres de recurso duplicados; llaves balanceadas 3298/3298. Las 4 entradas nuevas (lineas 801-804) respetan el orden alfabetico entre `Problem` y `scr_add_corruption`.
- Llaves y parentesis balanceados en los cuatro `.gml`; ASCII puro, LF, sin tabs.
- Coherencia con M1-A: las reglas de validacion replican `political_state_validate_actors` (incluido `is_numeric` para `faction_ref`); `political_actor_statuses()`, `political_runtime_turn()`, `political_state_get()` y `political_state_clone_plain()` son funciones existentes, sin nombres inventados.
- Cero llamadas a `actor_*` fuera de los cuatro assets, confirmando que no hay cambios de comportamiento.

Simulacion mental de los caminos criticos (sin runtime):

- `create` sin `actor_id` -> slug + chequeo de colision -> validacion -> append.
- `create` con `actor_id` repetido -> lanza antes de tocar el estado.
- `destroy` -> tombstone con turno -> `get` sigue devolviendo el struct -> `find({status: "active"})` ya no lo incluye.
- `serialize` -> ordenado -> `deserialize` en orden inverso -> mismo array ordenado, sin duplicados.
- Actor migrado (`economy: {}`, `actor_type: "compatibility_macro"`) -> aceptado por `validate` y normalizado sin `economy`.

Pendiente de runtime:

- Rebuild y prueba de carga guardando/cargando con actores creados.
- Confirmar en el debugger que `global.political_state.actors` crece con `create` y que el actor destruido persiste tras save/load.
- Confirmar que un ID duplicado lanza la excepcion esperada y que la partida no queda corrupta (el estado se valida antes de mutar).

---

## 13. Incidente: entrega inicial sin `.yy`

**Sintoma:** los cuatro `.gml` se entregaron inicialmente en `scripts/m1_actor/`, sin `.yy` y sin entrada en `ChapterMaster.yyp`. En ese estado GameMaker no los compila: las funciones `actor_*` no existen en el build. Es exactamente el fallo que M1-A documenta en su seccion 6.1.

**Correccion aplicada:** se movio cada script a su propia carpeta `scripts/scr_actor_*/`, se crearon los cuatro `.yy` con el formato de M1-A y se registraron en el `.yyp`.

**Leccion (repetida de M1-A):** un `.gml` no es codigo compilable hasta que es un asset con `.yy` y entrada en el `.yyp`. Los chequeos de texto no detectan esa ausencia; el sintoma aparece en runtime como `Variable ... not set before reading it`.

**Nota de proceso:** `AGENTS.md` pide no crear `.yy` a mano (GameMaker los genera al importar). En este caso se crearon a pedido explicito, copiando el formato de un `.yy` ya funcional del proyecto, que es la unica forma segura de hacerlo sin el IDE.

---

## 14. Riesgos y limitaciones conocidas

- **Sin compilador local:** toda la validacion fue estatica. La prueba real requiere F5.
- **Whitelist de `actor_type`:** cualquier tipo nuevo (por ejemplo actores de M2) debe agregarse a `actor_definition_types()` o la validacion lo rechaza, incluidos saves que lo contengan.
- **`deserialize` no enganchado:** la carga no pasa por el registry, asi que los duplicados de `actor_id` en un save se detectan recien en `political_state_validate_actors` (M1-A). La validacion especifica de M1-B se aplica cuando se llame a `deserialize` (M1-G).
- **`economy: {}` en actores migrados:** se conserva en el save mientras el registry no reescriba el actor; `actor_definition_create` lo descarta al normalizar. No afecta a M1, pero conviene limpiarlo cuando M2 defina economia.
- **Tombstones terminales:** no hay resurreccion. Si una fase futura la necesita, habra que definir el turno y la transicion explicitamente.
- **`get` devuelve el struct vivo:** es escritura implicita si el consumidor lo muta. La API de escritura es `update`/`destroy`; el adapter de M1-D debe tratarlo como read-only.
- **Filtros sin paginacion:** `find` recorre el array completo. Con cientos de actores es irrelevante; con miles, habria que indexar.
- **Estado de merge de git:** `objects/obj_controller/{Create_0,Step_0,Alarm_5}.gml` siguen en `UU` sin marcadores de conflicto. Ajeno a M1-B; no se revirtio nada.

---

## 15. Pruebas sugeridas (runtime)

```gml
// 1. Create + defaults
var _id = actor_registry_create({
    actor_type: ACTOR_TYPE_NPC_CHAPTER,
    faction_ref: eFACTION.IMPERIUM,
    display_name: "Test Warband",
    capabilities: { military: 40, political: 10 },
    tags: ["test"],
});
show_debug_message(_id);                                        // npc_chapter_test_warband
show_debug_message(actor_registry_get(_id).status);              // active
show_debug_message(string(array_length(actor_registry_find({status: "active"}))));

// 2. Tombstone
actor_registry_destroy(_id);
show_debug_message(actor_registry_get(_id).status);              // destroyed
show_debug_message(string(actor_registry_get(_id).destroyed_turn));
show_debug_message(string(array_length(actor_registry_find({status: "active"}))));
show_debug_message(string(array_length(actor_registry_find({})))); // sigue contando el tombstone

// 3. Unicidad
try {
    actor_registry_create({ actor_id: _id, actor_type: ACTOR_TYPE_NPC_CHAPTER,
                            faction_ref: eFACTION.IMPERIUM, display_name: "Duplicado" });
} catch (_err) {
    show_debug_message("OK: actor_id duplicado rechazado");
}

// 4. Sin economy
try {
    actor_registry_create({ actor_type: ACTOR_TYPE_NPC_CHAPTER, faction_ref: eFACTION.IMPERIUM,
                            display_name: "Con economia", economy: { credits: 10 } });
} catch (_err) {
    show_debug_message("OK: economy rechazado en actor M1");
}

// 5. Persistencia
var _snapshot = actor_persistence_serialize();
show_debug_message(string(array_length(_snapshot)));             // N actores, ordenados por actor_id
actor_persistence_deserialize(_snapshot);
show_debug_message(string(array_length(political_state_get().actors))); // N
```

Roundtrip real: crear 2 o 3 actores, guardar, cargar, y confirmar que siguen ahi y que el tombstone conserva `destroyed_turn`. En el JSON del save, `Political.actors` debe salir ordenado por `actor_id`.

---

## 16. Siguiente paso

1. Abrir `ChapterMaster.yyp`, Clean y Rebuild; confirmar que no hay errores de script en el Output.
2. Correr el bloque de pruebas de la seccion 15 en un punto de debug (o un objeto temporal).
3. Guardar y cargar con actores creados; revisar `Political.actors` en el JSON.
4. Continuar con **M1-C** (`scr_location_ids.gml`, `scr_territory_ownership.gml`, `scr_territory_transfer.gml`, `scr_compat_ownership.gml`), que consume `system_owner_actor_id` / `planet_owner_actor_id` y depende de que todo actor referenciado exista en el registry.

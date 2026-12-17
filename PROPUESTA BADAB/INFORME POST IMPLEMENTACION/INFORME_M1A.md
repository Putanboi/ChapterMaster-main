# INFORME POST IMPLEMENTACION - M1-A

**Fecha:** 2026-12-15
**Alcance:** M1-A (schema politico, versionado, persistencia y migracion 0 -> 1)
**Plan de referencia:** `PROPUESTA BADAB/PLAN_IMPLEMENTACION_M1.md`
**Estado:** Implementado y verificado de forma estatica. Verificacion en runtime pendiente de un rebuild y una prueba de carga por parte del usuario.

---

## 1. Resumen

M1-A agrega la capa politica base sin alterar el comportamiento legacy visible:

- `global.political_state` es la autoridad en runtime.
- `GameSave.Political` es la instantanea persistida (plain data).
- Version canonica: `schema_version: 1`. Se acepta `political_schema_version` como alias legacy y se normaliza al guardar/cargar.
- Las partidas antiguas (sin seccion `Political`) se migran de 0 -> 1 clasificando su contenido y sin conceder ni quitar recursos.
- Las versiones futuras se rechazan con un error explicito.

No se toco ningun sistema de gameplay (diplomacia, economia, flotas, territorio). M1-A solo registra y proyecta el estado legacy.

---

## 2. Arquitectura final

A diferencia del plan original (que proponia `scripts/m1_political/`), la implementacion quedo en cuatro **assets de script reales de GameMaker**, colgados de la carpeta `save_load`:

| Asset | Responsabilidad |
|---|---|
| `scripts/scr_political_schema/scr_political_schema.gml` | Macros, versionado, validacion estructural, contrato plain-data, clone e indices |
| `scripts/scr_political_save/scr_political_save.gml` | Snapshot, orden canonico y `political_save_write()` |
| `scripts/scr_political_load/scr_political_load.gml` | Adopcion/migracion al cargar, validacion cruzada y validacion post-carga |
| `scripts/scr_political_migration/scr_political_migration.gml` | Migracion 0 -> 1 (clasificacion, actores, relaciones, ownership) |

Cada uno tiene su `.yy` con `parent: folders/Scripts/save_load.yy`, y los cuatro estan registrados en `ChapterMaster.yyp` (unica modificacion del `.yyp`: 4 lineas de recursos).

---

## 3. Modelo de datos

Estado runtime y snapshot comparten la misma forma:

```gml
{
    schema_version: 1,
    saved_at_turn: <real>,
    migration_history: [ { from_version, to_version, classification, source, turn, notes } ],
    actors: [ { actor_id, actor_type, faction_ref, display_name, home_system_id,
                status, capabilities, economy, relations, memory_fact_ids, goals, tags } ],
    relations: [ { from_actor_id, to_actor_id, dimensions, confidence,
                   stance, treaty_ids, grievance_ids, last_interaction_turn } ],
    facts: [],
    knowledge: [],
    ownership: {
        "<system_id>": { system_id, system_owner_actor_id,
                         planet_owner_actor_id, planet_controller_actor_id,
                         planet_occupant_actor_id, recognized_by,
                         contested, last_transfer_turn }
    },
}
```

Reglas aplicadas:

- `actor_id` es la identidad real; `faction_ref` solo es compatibilidad legacy.
- Relaciones dirigidas en arrays de structs (no claves `"from|to"`).
- Siete dimensiones de relacion con `confidence` por dimension.
- Sin hechos, conflictos, obligaciones ni conocimiento inventados por la migracion: `facts` y `knowledge` van vacios.
- El guardado ordena actores, relaciones, hechos, conocimiento, historial y claves de ownership para que la serializacion sea determinista.
- El snapshot se clona (nunca se persiste la referencia viva) y se valida antes y despues de ordenar.

---

## 4. Migracion 0 -> 1

Clasificaciones: `MIGRABLE`, `TRANSFORMADO`, `NO_SOPORTADO` y `EMPTY` (ausente o vacio).

Mapeos implementados:

| Origen legacy | Destino |
|---|---|
| Actor jugador | `player_chapter` con `faction_ref = eFACTION.PLAYER` |
| `Controller.disposition[f]` (f != 1) | Relacion dirigida `player_chapter -> compat_<faccion>` (solo si `disposition != 0`) |
| `disposition` | `opinion = clamp(v, -100, 100)`; `affinity = max(v, 0)`; `hostility = max(-v, 0)`; `confidence` 100 en esas dimensiones y 0 en el resto; `stance` derivada por umbrales |
| Dueno del sistema | `p_owner` del planeta 1; sin datos, cadena vacia |
| Dueno por planeta | `planet_owner_actor_id`/`planet_controller_actor_id`/`planet_occupant_actor_id` con clave del numero de planeta en string |
| `system_id` | Se usa el del guardado; si falta, `system_<slug(name)>` |
| Turnos | `saved_at_turn` y `last_transfer_turn` desde el guardado/0; no se inventan fechas |

Actores de compatibilidad con IDs estables: `compat_imperium`, `compat_mechanicus`, `compat_inquisition`, `compat_ecclesiarchy`, `compat_eldar`, `compat_orks`, `compat_tau`, `compat_tyranids`, `compat_chaos`, `compat_heretics`, `compat_genestealer`, `compat_necrons`.

La migracion no escribe en `obj_star` ni en `p_owner`: solo proyecta lectura.

---

## 5. Puntos de integracion

| Archivo | Punto | Funcion |
|---|---|---|
| `objects/obj_saveload/Create_0.gml:9` | Inicializacion | `GameSave.Political = political_save_write(0)` |
| `scripts/scr_save/scr_save.gml:82` | Guardado, parte 3 | `political_save_write(obj_controller.turn)` |
| `scripts/scr_load/scr_load.gml:115` | Carga, parte 3 (tras Controller) | `political_load_from_game_save(obj_saveload.GameSave)` |
| `scripts/scr_load/scr_load.gml:164` | Carga, parte 5 (post `post_load`) | `political_load_validate_post_load()` |
| `objects/obj_controller/Create_0.gml` | Partida nueva | `political_state_reset(turn)` |

Nota: `scr_load` reemplaza `obj_saveload.GameSave` entero en la parte 1 cuando no existe la clave `"Save"`, por lo que el placeholder creado en el Create de `obj_saveload` no contamina el guardado cargado.

---

## 6. Incidentes post-implementacion

### 6.1 Crash al entrar en "Load Game" (build sin scripts)

**Sintoma:** al pulsar Load Game el juego cerraba sin llegar a cargar.

**Evidencia en logs** (`%LOCALAPPDATA%/ChapterMaster/Logs/`):

- `15-12-2026-001043_error.log`: `Variable obj_saveload.political_state_create_empty(...) not set before reading it.`
- `15-12-2026-003722_error.log`: `Variable obj_saveload.political_save_write(...) not set before reading it.`
- `15-12-2026-005647_error.log`: `argument is not a method, unable to call` en `obj_saveload_Create_0:9`.

**Causa raiz:** los `.gml` vivian en `scripts/m1_political/` sin `.yy` y sin entrada en `ChapterMaster.yyp`. GameMaker solo compila recursos registrados, asi que las funciones `political_*` no existian en el build y la llamada del Create de `obj_saveload` fallaba siempre.

**Correccion:** mover los modulos a `scripts/scr_political_*/`, crear sus `.yy` con el formato de `scr_autosave.yy`, registrarlos en el `.yyp` y pasar el estado inicial por la API publica (`political_save_write(0)`) en vez de una funcion de construccion interna.

**Leccion:** en este proyecto, un `.gml` no es codigo compilable hasta que es un asset con `.yy` y entrada en el `.yyp`. Los chequeos estaticos de texto (llaves, llamadas, nombres) no detectan esa ausencia.

### 6.2 Falso "fallo de compatibilidad" al migrar partidas antiguas (enum int64)

**Sintoma:** con el build ya corregido, una partida nueva funcionaba; cargar cualquier partida antigua lanzaba:

```
Unable to find a handler for exception [Political] Political state (migrated).actors[11]: faction_ref must be a real
- political_state_validate_actors:364
- political_state_validate_root:294
- political_state_validate:237
- political_migrate_0_to_1:625
- political_load_from_game_save:45
- scr_load:115
- obj_saveload_Alarm_0:80
```

**Causa raiz:** en GML los valores de `enum` se almacenan como `int64`, y `is_real()` devuelve `false` para `int64` (documentado en el manual de GameMaker). El actor del jugador se creaba con `faction_ref: eFACTION.PLAYER`, y el validador exigia `is_real(...)`. La migracion construia los datos correctamente; era la validacion la que rechazaba sus propios valores.

No era incompatibilidad con partidas antiguas: la partida vieja se migraba bien y el codigo nuevo la rechazaba por un detalle de tipos. Una partida nueva pasaba porque su estado politico arranca vacio (sin actores) y ese validador nunca se ejecutaba.

**Correccion:**

- `political_state_validate_actors`: `faction_ref` se valida con `is_numeric(...)` (acepta el enum int64 en memoria y el `real` que devuelve JSON tras guardar/cargar). Se agrego un comentario explicando el por que.
- `political_state_assert_plain_data` y `political_state_clone_plain`: aceptan cualquier numerico con `is_numeric(...)` en lugar de solo `is_real`/`is_bool`. Sin esto, el primer guardado de una partida migrada habria fallado al clonar el snapshot por el mismo int64.
- La migracion vuelve a usar `eFACTION.PLAYER` directamente (se descarto un intento intermedio con `real(...)`, que esta documentado para conversion de strings).

**Leccion:** los enums de GML son `int64`. Cualquier validacion de tipos sobre un campo que pueda venir de un enum debe usar `is_numeric` (o `is_int64`), nunca solo `is_real`. Y el mismo criterio aplica al contrato de serializacion, porque el round-trip por JSON convierte esos valores a `real`.

---

## 7. Verificacion realizada

Estatica (sin compilador local disponible):

- Las 75 funciones `political_*` tienen definicion y todas las llamadas resuelven. Sin definiciones duplicadas.
- Los cuatro `.yy` siguen el formato de `scr_autosave.yy`; la carpeta `save_load` existe en el `.yyp`; llaves y corchetes del `.yyp` balanceados; solo 4 entradas nuevas.
- Llaves balanceadas en los cuatro scripts politicos y en los archivos tocados.
- ASCII puro, LF, sin tabs ni espacios finales en los archivos nuevos.
- Coherencia con el codigo real: `obj_star.serialize()` (sin `p_*`, `planets` como conteo y `planet_data` 1-indexado con `p_owner`), `eFACTION._COUNT = 14`, 14 entradas en `global.faction_names`, `global.chapter_name` disponible desde la parte 1 de `scr_load`.

Sobre datos reales:

- Se inspeccionaron las 30 partidas de `%LOCALAPPDATA%/ChapterMaster/Save Files/`: ninguna tiene nombres de sistema duplicados, `planet_data` incompleto ni `p_owner` invalido; todas migran sin errores.
- Simulacion completa de la migracion (`save0`, `save1`, `save24`, `save29`): 12 actores, 11 relaciones y 101 sistemas por partida, sin IDs duplicados y con todas las referencias cruzadas validas.
- Las partidas reales no traen `system_id`, por lo que el ID de sistema se deriva del nombre; no se encontraron colisiones.

Pendiente de runtime:

- Confirmar con un rebuild que Load Game abre y que la partida antigua se carga con el estado politico migrado.
- Confirmar el log `Political state validated: N actors, M relations, K systems` en la parte 5 de la carga.

---

## 8. Riesgos y limitaciones conocidas

- **Sin compilador local:** toda la validacion fue estatica o por simulacion. La verificacion real requiere el IDE de GameMaker.
- **Duplicados de nombre de sistema:** si una partida tuviera dos estrellas con el mismo nombre y sin `system_id`, la migracion lanza `Duplicate legacy system ID` en vez de inventar IDs. No ocurre en las 30 partidas revisadas.
- **Cobertura de la migracion:** solo proyecta `disposition` y ownership. No deriva hechos, conflictos, obligaciones, conocimiento ni economia (reservados a fases posteriores).
- **Decisiones descartadas de momento:** nada se escribe en `p_owner` ni en `obj_star`; el adapter de compatibilidad completo queda para M1-B.
- **Harness M0:** `scripts/m0_harness/scr_m0_runner.gml` no esta registrado en el `.yyp` (codigo preexistente, ajeno a M1-A). El hook de debug de `obj_controller/Step_0.gml` (tecla `L`) fallara si se pulsa. No afecta a Load Game.
- **Estado de merge de git:** `objects/obj_controller/{Alarm_5,Create_0,Step_0}.gml` siguen en estado `UU` por un merge previo del usuario. El arbol de trabajo no tiene marcadores de conflicto y no se revirtio nada de ese trabajo.

---

## 9. Siguiente paso

1. Cerrar GameMaker sin guardar (para que no reescriba el `.yyp`).
2. Reabrir `ChapterMaster.yyp`, hacer Clean y Rebuild.
3. Probar Load Game sobre el autosave y sobre una partida antigua.
4. Si falla, capturar el bloque del log nuevo entre `#####...` y `Runner.exe exited` para localizar si el problema esta en la migracion o en la validacion post-carga.

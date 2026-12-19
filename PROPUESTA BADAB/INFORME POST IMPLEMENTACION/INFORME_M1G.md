# INFORME POST IMPLEMENTACION - M1-G

**Fecha:** 2026-12-17
**Alcance:** M1-G (Definitions G1-G3, integracion G4-G7 y New Game Seed)
**Dependencias:** M1-A, M1-B, M1-C, M1-D, M1-E y M1-F
**Estado:** Implementado y verificado de forma estatica con `tools/m1_harness/validate_m1_static.py`. Ejecucion runtime pendiente de Clean + Rebuild en GameMaker.

---

## 1. Resumen

M1-G cierra los entregables de definiciones y la integracion con el juego:

- G1-G3: formato de definicion NPC Chapter, ejemplos de referencia (Player, NPC Chapter,
  Autoridad Imperial) y validador pre-gameplay.
- G4-G5: hooks de `obj_controller` (init, save, load y turn-end) y persistencia de
  `GameSave.Political` en `scr_save()` / `scr_load()`.
- G6: ownership territorial proyectado a `p_owner` en el seed y en carga.
- G7: `actor_id` opcional en flotas, cubierto en M1-F y asignado en el seed.
- New Game Seed: `new_game_seed_init()` crea el estado politico inicial usando el sistema
  hogar real del world gen y el baseline legacy de diplomacia.

Resultado del seed con las opciones por defecto:

| Coleccion | Cantidad |
|---|---:|
| Actors | 13 (1 jugador + 12 facciones `2..13`) |
| Relations dirigidas | 24 (12 player -> faccion + 12 faccion -> player) |
| Sistemas con ownership | 1 (sistema hogar real) |
| Planetas con owner registrado | Todos los planetas del sistema hogar con faccion legacy conocida |
| Facts | 1 |
| Knowledge | 1 |

El seed corre en `obj_controller/Alarm_2`, cinco frames despues del world gen. En ese
momento ya existen flotas y estrellas nombradas, y `Alarm_1` ya capturo la estrella hogar
del jugador en `player_home_star`.

---

## 2. Entregables

### 2.1 Codigo

| Archivo | Cambio |
|---|---|
| `scripts/scr_new_game_seed/scr_new_game_seed.gml` | `new_game_seed_init()`, resolucion del hogar real y siembra de ownership |
| `scripts/scr_actor_definition_format/scr_actor_definition_format.gml` | G1: formato y builder de definicion NPC Chapter |
| `scripts/scr_actor_definition_examples/scr_actor_definition_examples.gml` | G2: ejemplos Player, NPC Chapter y Autoridad Imperial |
| `scripts/scr_definition_validator/scr_definition_validator.gml` | G3: validacion pre-gameplay individual, por lote y de ejemplos |
| `scripts/scr_compat_adapter/scr_compat_adapter.gml` | `compat_adapter_init()` solo asegura estado y proyecta ownership (Opcion B) |
| `scripts/scr_compat_disposition/scr_compat_disposition.gml` | Mapeo parcial sin resetear dimensiones no legacy; sin proyeccion de faction_status |
| `scripts/scr_compat_faction_status/scr_compat_faction_status.gml` | `compat_faction_status_to_legal_status()` y derivacion que reproduce el baseline legacy |
| `scripts/scr_compat_ownership/scr_compat_ownership.gml` | Proyeccion simetrica: limpia `p_owner` de planetas sin clave registrada |
| `scripts/scr_political_migration/scr_political_migration.gml` | Migra `faction_status` legacy a `legal_status` |
| `scripts/scr_political_schema/scr_political_schema.gml` | Valida `legal_status` opcional en relations |
| `scripts/scr_relations/scr_relations.gml` | `relation_create()` acepta `legal_status`; `relation_update()` no escribe campos ausentes |
| `scripts/scr_fact_registry/scr_fact_registry.gml` | Valida campos requeridos y protege la generacion de ID |
| `scripts/scr_political_hooks/scr_political_hooks.gml` | G4: `political_turn_end_hook()` reconstruye stance sin tocar arrays legacy |
| `scripts/scr_territory_transfer/scr_territory_transfer.gml` | Usa `fact_registry_create()` y `fact_registry_destroy()` (sin bug CoW) |
| `scripts/scr_location_ids/scr_location_ids.gml` | `location_resolve_system_id()` respeta IDs `system_*` ya resueltos |
| `objects/obj_controller/Create_0.gml` | Declara `player_home_star` y lo excluye de serializacion; sin `political_save_write` prematuro |
| `objects/obj_controller/Alarm_1.gml` | Captura `player_home_star` y programa el seed para partida nueva |
| `objects/obj_controller/Alarm_2.gml` | Ejecuta el seed con el sistema hogar real y respeta `global.settings.autosave` |
| `objects/obj_controller/Alarm_5.gml` | Ejecuta `political_turn_end_hook()` al final del turno; el hook M0 queda intacto |
| `objects/obj_saveload/Create_0.gml` | Eliminado `political_save_write(0)` de Create |
| `objects/obj_p_fleet/Create_0.gml`, `objects/obj_en_fleet/Create_0.gml` | M1-F: `actor_id = ""`, `strategic_order = "none"` |

Los tres scripts G1-G3 tienen `.yy` con padre `save_load` y una entrada en
`ChapterMaster.yyp`.

### 2.2 Documentacion y verificacion

| Archivo | Contenido |
|---|---|
| `PROPUESTA BADAB/INFORME POST IMPLEMENTACION/INFORME_M1G.md` | Este informe |
| `PROPUESTA BADAB/INFORME POST IMPLEMENTACION/INFORME_M1F.md` | Informe de flotas M1-F |
| `PROPUESTA BADAB/M1_MIGRATION_GUIDE.md` | Guia de migracion legacy -> v1 |
| `tools/m1_harness/validate_m1_static.py` | Contrato estatico de assets, funciones e invariantes |
| `tools/m1_harness/runtime_smoke_checks.md` | Pruebas runtime preparadas |
| `tools/m1_harness/README.md` | Uso y alcance del harness |

Se eliminaron los scripts temporales de raiz `fix_alarm5.py`, `fix_conflicts.py` y
`fix_step0_v2.py`. La regla contradictoria de `.yy` se unifico eliminando la prohibicion
del `AGENTS.md` raiz; `docs/AGENTS.md` conserva la instruccion de crear `.yy` al anadir
scripts.

---

## 3. G1-G3: definiciones pre-gameplay

- `actor_definition_format_fields()` documenta los campos usados por el perfil NPC Chapter.
- `actor_definition_format_npc_chapter()` construye y normaliza un payload NPC Chapter
  (`actor_id = npc_chapter_<slug>`, `faction_ref` por defecto Imperium, capabilities y tags
  por defecto, sin mutar `global.political_state`).
- `actor_definition_example_player()`, `actor_definition_example_npc_chapter()` y
  `actor_definition_example_imperial_authority()` devuelven definiciones normalizadas de
  referencia.
- `definition_validate()` reutiliza `actor_definition_validate()`.
- `definition_validate_many()` valida un lote y rechaza IDs duplicados.
- `definition_validate_examples()` valida las tres definiciones de referencia.

---

## 4. New Game Seed

### 4.1 API publica

```gml
new_game_seed_init(_chapter_name, _faction_ref = eFACTION.PLAYER, _options = undefined);
```

| Parametro | Uso |
|---|---|
| `_chapter_name` | `display_name` del actor `player_chapter` |
| `_faction_ref` | `faction_ref` del jugador; por defecto `eFACTION.PLAYER` |
| `_options.home_system` | Sustituye el sistema hogar resuelto del world gen |

Un `_options` no struct falla loud. `home_system` debe ser un string no vacio y se resuelve
con `location_resolve_system_id()`.

Si se omite, `_new_game_seed_resolve_home_system()` usa, por orden:

1. `obj_controller.player_home_star` capturado en `Alarm_1`.
2. `obj_ini.home_name` si no es `"random"` ni vacio.
3. La primera `obj_star` con `owner == eFACTION.PLAYER`.

### 4.2 Integracion con alarms y autosave

- `Alarm_1` guarda `player_home_star = _player_star` tras `find_player_spawn_star()`.
- Al final del world gen, `Alarm_1` programa `alarm[2] = 5` solo si `global.load == -1`.
- `Alarm_2` resuelve el ID durable con `location_resolve_system_id(player_home_star)`,
  llama a `new_game_seed_init(global.chapter_name, eFACTION.PLAYER, {home_system: _home_system})`
  y despues ejecuta `scr_autosave()` unicamente si `global.settings.autosave` es verdadero.

El seed ya no fuerza un guardado inicial. El autosave conserva el gate legacy y el seed se
ejecuta siempre en partida nueva, aunque el autosave este desactivado.

### 4.3 Seed aplicado

- Jugador: ID estable `player_chapter`, capabilities `military: 50`, `political: 50`, tags
  `player` y `loyalist`.
- Facciones: actors `compatibility_macro` para `eFACTION` `2..13` con IDs de
  `political_faction_actor_id()` y `display_name` de `global.faction_names[faction]`.
- Opiniones `player -> faccion`: se lee `obj_controller.disposition[faction]` limitado a
  -100..100. `affinity = max(opinion, 0)` y `hostility = max(-opinion, 0)`; la confianza de
  esas tres dimensiones es 100 y el resto queda en 0.
- `legal_status` de `player -> faccion`: se mapea `obj_controller.faction_status[faction]`
  con `compat_faction_status_to_legal_status()` (`Allied -> recognized`,
  `Neutral -> neutral`, `War -> hostile`, `Antagonism` u otro -> `unrecognized`).
- Relacion inversa `faccion -> player`: opinion 100 y resto de dimensiones en 0.
- Ownership: `_new_game_seed_seed_home_ownership()` recorre `p_owner[1..planets]` de la
  estrella hogar, registra `player_chapter` donde el owner legacy es PLAYER y el actor
  compat de la faccion donde corresponde. Si no hay planeta PLAYER, asigna el planeta 0 al
  jugador. El owner de sistema queda en `player_chapter`.
- `compat_adapter_init()` proyecta ownership al final; como el registro replica los owners
  legacy, `p_owner` del sistema hogar conserva su valor efectivo.
- Fact: `scope = "global"`, `subject_id = <home_system>`, `content.type = "founding"`,
  `chapter = "player_chapter"`, `founder = "Temperus Maximus"`; el ID generado es
  `global:<home_system>:founding`.
- Knowledge: `player_chapter` conoce el fact con confidence 100 e interpretacion `friendly`.
- Flotas: todas las `obj_p_fleet` reciben `actor_id = "player_chapter"` y
  `strategic_order = "none"`.
- Al final se valida con `political_state_validate(..., "New Game Seed")` y se registra el
  log `New Game Seed validated: 13 actors, 24 relations`.

---

## 5. Correcciones respecto a la revision M1-C/M1-G

1. **Adapter (M1-D, Opcion B):** `compat_adapter_init()` ya no ejecuta `sync_all()`; no
   sobreescribe `disposition[]` ni `faction_status[]` legacy en partida nueva ni en carga.
   `compat_adapter_sync_all()` queda como API opt-in.
2. **Disposition:** el mapeo legacy solo actualiza `opinion`, `affinity`, `hostility` y sus
   confidences; no resetea las demas dimensiones.
3. **Faction status:** se agrega el mapeo legacy -> `legal_status`; se elimino la proyeccion
   de status desde `compat_disposition_set()`; el seed y la migracion conservan la
   clasificacion legal legacy. La derivacion prioriza `legal_status` (`recognized` ->
   `Allied`, `hostile` -> `War`) y solo usa el stance para `neutral`/`unrecognized`, por lo
   que el getter reproduce el baseline legacy (`Allied`, `Neutral`, `Antagonism`, `War`).
4. **Hogar real:** eliminado `system_terra`; el seed usa la estrella hogar real capturada
   en `Alarm_1` y pasada por `Alarm_2`.
5. **Facciones completas:** el seed crea las 12 facciones `2..13` (13 actors, 24 relations),
   no solo `2..10`.
6. **Autosave:** el seed no guarda por si mismo; `Alarm_2` llama a `scr_autosave()` solo si
   `global.settings.autosave` es verdadero.
7. **Territory transfer:** el fact de auditoria se crea con `fact_registry_create()` y se
   elimina con `fact_registry_destroy()` en rollback; se elimino el helper CoW defectuoso.
8. **Fact registry:** `fact_registry_create()` valida campos requeridos antes de construir
   el fact y `fact_registry_generate_id()` ya no falla por acceso temprano a `content`.
9. **Ownership simetrico:** la proyeccion limpia `p_owner` de planetas sin clave en el
   registro en lugar de dejar valores obsoletos.
10. **Legal status en schema/relaciones:** `relation_create()` lo acepta validado,
    `relation_update()` no lo escribe si estaba ausente y el schema lo valida si existe.
11. **Persistencia:** `obj_saveload/Create_0.gml` ya no llama a `political_save_write(0)`;
    `Political` se inicializa en `scr_save()`.
12. **Limpieza:** borrados los `fix_*.py`; regla `.yy` unificada; entregables G1-G3,
    `M1_MIGRATION_GUIDE.md`, harness M1 e `INFORME_M1F.md` creados.
13. **Turn-end (G4):** `Alarm_5` llama a `political_turn_end_hook()`, que reconstruye el
    stance derivado de las relations sin proyectar ni importar arrays legacy. El hook M0
    queda fuera de esta correccion, como se acordo.

---

## 6. Verificacion ejecutada

### 6.1 Contrato estatico

```powershell
python tools/m1_harness/validate_m1_static.py
```

El harness comprueba:

- Existencia de `.gml`, `.yy` y entrada unica en `ChapterMaster.yyp` para los scripts M1.
- Funciones publicas requeridas de G1-G3, seed, transferencia, adapter y fact registry.
- Invariantes: sin `system_terra`, ownership del hogar, seed sin `sync_all` destructivo,
  transferencia con fact registry, schema con `legal_status`, sin `political_save_write` en
  `obj_saveload/Create_0.gml`, hogar real en `Alarm_1`/`Alarm_2`, gate de autosave, hook
  politico en `Alarm_5`, derivacion de status con baseline legacy, regla `.yy` unificada y
  campos M1-F en flotas.
- Higiene de archivos M1: ASCII puro, LF, sin tabs y newline final.

### 6.2 Limite del entorno

No hay `GameMaker`, `Igor`, `GameMakerStudio` ni `gm-cli` en PATH. Tampoco esta disponible
`.codex-tools/gobocat/` en este entorno, por lo que no se ejecuto GoboCat en esta
correccion. No se afirma que el rebuild ni las pruebas runtime hayan corrido en GameMaker.

---

## 7. Pruebas runtime preparadas

Tras New Game, esperar al log `New Game Seed validated: 13 actors, 24 relations` y
comprobar:

```gml
var _state = political_state_get();
show_debug_message("Actors: " + string(array_length(_state.actors) == 13));
show_debug_message("Relations: " + string(array_length(_state.relations) == 24));
show_debug_message("Ownership systems: " + string(array_length(struct_get_names(_state.ownership)) == 1));

var _player = actor_registry_get("player_chapter");
show_debug_message("Player home: " + _player.home_system_id);
var _home_star = location_find_star_by_system_id(_player.home_system_id);
show_debug_message("Home star found: " + string(_home_star != noone));
show_debug_message("System owner: " + territory_system_owner_get(_player.home_system_id)); // player_chapter

show_debug_message("Legacy Imperium status: " + obj_controller.faction_status[eFACTION.IMPERIUM]); // Allied
show_debug_message("Legacy Imperium disposition: " + string(obj_controller.disposition[eFACTION.IMPERIUM]));

var _fact_id = _state.facts[0].fact_id;
show_debug_message("Fact ID: " + _fact_id); // global:<home_system>:founding
show_debug_message("Knowledge confidence: " + string(knowledge_get("player_chapter", _fact_id).confidence)); // 100

with (obj_p_fleet) {
    show_debug_message("Fleet actor: " + compat_fleets_get_actor(id)); // player_chapter
    show_debug_message("Fleet order: " + compat_fleets_get_order(id)); // none
}

political_state_validate(_state, "M1-G runtime test");
```

Autosave y persistencia:

1. Con `global.settings.autosave` activado, confirmar que se crea el autosave inicial.
   Con el ajuste desactivado, confirmar que el seed corre y no se guarda nada.
2. Guardar y cargar mediante Load Game; repetir las comprobaciones anteriores.
3. Confirmar que `disposition[]` y `faction_status[]` legacy conservan los valores de la
   partida tras la carga (Opcion B).
4. Cargar un save legacy sin `GameSave.Political` y verificar migracion con `legal_status`
   y ownership 0-based; confirmar que el save original no se modifica.
5. Ejecutar las pruebas de G1-G3 y transferencia de `tools/m1_harness/runtime_smoke_checks.md`.

---

## 8. Checklist final

| Entregable | Estado |
|---|---|
| G1 `scr_actor_definition_format` | Completado |
| G2 `scr_actor_definition_examples` | Completado |
| G3 `scr_definition_validator` | Completado |
| Entradas `.yy` y `ChapterMaster.yyp` de G1-G3 | Completado |
| Seed con 13 actors y 24 relations | Implementado |
| Sistema hogar real y ownership inicial | Implementado |
| Fact y knowledge iniciales | Implementado |
| Fleet actor y strategic order (M1-F) | Implementado |
| Autosave condicionado a `global.settings.autosave` | Implementado |
| Hook politico turn-end en `Alarm_5` (sin tocar M0) | Implementado |
| `compat_adapter_init()` sin sobreescribir arrays legacy | Implementado |
| `INFORME_M1F.md` | Completado |
| `M1_MIGRATION_GUIDE.md` | Completado |
| `tools/m1_harness/` | Completado |
| Contrato estatico | PASS |
| GoboCat | No disponible en este entorno |
| Tests runtime | Preparados; pendientes de GameMaker |

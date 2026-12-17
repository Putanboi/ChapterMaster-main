# INFORME POST IMPLEMENTACION - M1-G

**Fecha:** 2026-12-16
**Alcance:** New Game Seed e integracion con la generacion de partida nueva
**Dependencias:** M1-A, M1-B, M1-C, M1-D, M1-E y M1-F
**Estado:** Implementado. Contrato estatico y GoboCat verificados. Ejecucion runtime pendiente de GameMaker.

---

## 1. Resumen

`new_game_seed_init()` reemplaza el estado politico anterior por un seed nuevo, crea el actor del jugador y nueve macro-facciones de compatibilidad, siembra relations dirigidas, ownership, un fact founding y knowledge del jugador. Tambien asigna `player_chapter` y la orden `none` a todas las `obj_p_fleet` existentes.

El resultado con las opciones por defecto es:

| Coleccion | Cantidad |
|---|---:|
| Actors | 10 |
| Relations dirigidas | 18 |
| Sistemas con ownership | 1 |
| Planetas con owner registrado | 1 |
| Facts | 1 |
| Knowledge | 1 |

El seed se ejecuta en `obj_controller/Alarm_2`, cinco frames despues de terminar la generacion del sector. En ese momento ya existen las flotas y las estrellas creadas durante world gen han recibido nombre, incluido el craftworld. Esto evita sincronizar instancias incompletas y permite que el primer guardado contenga el juego completo.

---

## 2. Entregables

| Archivo | Cambio |
|---|---|
| `scripts/scr_new_game_seed/scr_new_game_seed.gml` | Funcion publica `new_game_seed_init()` |
| `scripts/scr_new_game_seed/scr_new_game_seed.yy` | Asset GMScript con padre `save_load` |
| `ChapterMaster.yyp` | Una entrada para `scr_new_game_seed` |
| `objects/obj_controller/Alarm_1.gml` | Programa el seed tras world gen para toda partida nueva |
| `objects/obj_controller/Alarm_2.gml` | Ejecuta `new_game_seed_init(global.chapter_name)` |
| `PROPUESTA BADAB/INFORME POST IMPLEMENTACION/INFORME_M1G.md` | Este informe |

`Alarm_1.gml` tambien recibio cuatro correcciones mecanicas de GoboCat en lineas ya existentes: punto y coma, espacio de llave, parentesis redundante y whitespace final. No cambian logica.

---

## 3. API publica

```gml
new_game_seed_init(_chapter_name, _faction_ref = eFACTION.PLAYER, _options = undefined);
```

| Parametro | Uso |
|---|---|
| `_chapter_name` | `display_name` del actor `player_chapter` |
| `_faction_ref` | `faction_ref` del jugador; por defecto `eFACTION.PLAYER` |
| `_options.home_system` | Sustituye el sistema hogar por defecto, `system_terra` |
| `_options.difficulty` | Admitido por la firma; sigue perteneciendo al setup legacy |
| `_options.sector_name` | Admitido por la firma; sigue perteneciendo a `obj_ini` |
| `_options.chapter_type` | Admitido por la firma; sigue perteneciendo al setup legacy |

M1-G solo duplica en Political el dato `home_system`. No copia dificultad, sector o tipo de capitulo a un segundo almacen porque no forman parte del schema politico de M1.

La funcion devuelve `true` despues de validar el estado y ejecutar el guardado inicial. Un payload `_options` no struct falla loud. Los campos de actor, faction, home system, relation, fact y knowledge siguen validados por sus APIs propietarias.

---

## 4. Seed aplicado

### 4.1 Player y compatibilidad

El jugador usa el ID estable `POLITICAL_PLAYER_ACTOR_ID`, capabilities `military: 50` y `political: 50`, y tags `player` y `loyalist`.

Las macro-facciones y opinions player-to-faction son:

| Faction | Compat actor | Opinion |
|---|---|---:|
| Imperium | `compat_imperium` | 10 |
| Mechanicus | `compat_mechanicus` | 0 |
| Inquisition | `compat_inquisition` | -10 |
| Ecclesiarchy | `compat_ecclesiarchy` | 5 |
| Eldar | `compat_eldar` | -20 |
| Ork | `compat_orks` | -80 |
| Tau | `compat_tau` | -10 |
| Tyranids | `compat_tyranids` | -100 |
| Chaos | `compat_chaos` | -100 |

Cada par recibe dos directions:

- `player_chapter -> compat_*`: opinion de la tabla y las otras seis dimensiones en 0.
- `compat_* -> player_chapter`: opinion 100 y las otras seis dimensiones en 0.

Por tanto hay 18 relations, no nueve relations bidireccionales. La relation sigue siendo un registro dirigido conforme a M1-E.

### 4.2 Ownership, fact y knowledge

- Se registra `player_chapter` como owner del planeta canonico `0` del sistema hogar.
- El owner del sistema se deriva de ese planeta capital mediante `territory_system_owner_get()`.
- Se crea un fact `global` con `content.type = "founding"`, `chapter = "player_chapter"` y `founder = "Temperus Maximus"`.
- Con el hogar por defecto, el fact ID es `global:system_terra:founding`.
- El jugador recibe knowledge de ese fact con confidence 100 e interpretacion `friendly`.
- `source_turn` del fact es 0 y el estado nuevo comienza con `saved_at_turn = 0`.

### 4.3 Fleets, sync y guardado

Todas las `obj_p_fleet` presentes reciben:

```text
actor_id = "player_chapter"
strategic_order = "none"
```

Despues se ejecuta `compat_adapter_sync_all()` y `political_state_validate(..., "New Game Seed")`.

El guardado usa `scr_autosave()`, que crea y destruye `obj_saveload` segun corresponda y ejecuta `scr_save(0, 0, true)`. Como `autosaving` es true, `scr_save` serializa todas las partes, incluida `political_save_write(obj_controller.turn)` en la parte de Controller. En partida nueva el turno es 0.

El guardado inicial es parte obligatoria de este contrato M1-G, por lo que se realiza incluso si el autosave posterior esta desactivado en settings.

---

## 5. Correcciones respecto al pseudocodigo del contrato

1. **IDs estables explicitos:** `actor_registry_create()` generaria `player_chapter_<chapter>` si no recibiera `actor_id`. El seed pasa `POLITICAL_PLAYER_ACTOR_ID` para garantizar `player_chapter`.
2. **IDs de facciones reales:** se usa `political_faction_actor_id()` en vez de concatenar el enum numerico. Esto conserva, entre otros, `compat_orks` y no inventa `compat_7`.
3. **Firma real de relations:** `relation_create()` recibe siete dimensiones posicionales y crea una sola direction. El seed hace una llamada por direction en vez de pasar structs en los argumentos `opinion` y `trust`.
4. **Fact ID directo:** `fact_registry_create()` devuelve el `fact_id`; knowledge usa ese retorno y no necesita una busqueda posterior.
5. **Autosave seguro:** `political_save_write()` requiere una `obj_saveload` viva. `scr_autosave()` es la API existente que gestiona su ciclo de vida y persiste Political junto con el resto del juego, evitando un guardado incompleto durante `Create_0`.
6. **Carga del test:** `scr_load(5, 0)` no recarga Political; la parte 5 carga enemy fleets y EventLog. El roundtrip debe probarse mediante el flujo completo Load Game, no usando solo esa parte.

---

## 6. Verificacion ejecutada

### 6.1 Contrato estatico

Comprobaciones ejecutadas sobre el workspace:

- Un `.gml`, un `.yy` y exactamente una entrada en `ChapterMaster.yyp`.
- Nombre y padre `save_load` correctos en el `.yy`.
- `.yy` y `.yyp` parseados tras normalizar sus trailing commas propios de GameMaker.
- Nueve facciones semilla y dos llamadas de relation por faccion.
- Uso de IDs estables, ownership canonico, fact ID directo, sync, validacion y autosave.
- Hook de world gen en `Alarm_1` y ejecucion en `Alarm_2` presentes.
- Funciones dependientes localizadas en los scripts M1 existentes.
- ASCII puro, LF y salto de linea final en los archivos tocados.
- Sin marcadores de conflicto en los archivos tocados.

Resultado: `STATIC CONTRACT: PASS`.

### 6.2 GoboCat

GoboCat se descargo de forma aislada en `.codex-tools/gobocat/` dentro del workspace y se ejecuto en modo `--check` sobre:

- `scripts/scr_new_game_seed/scr_new_game_seed.gml`
- `objects/obj_controller/Alarm_1.gml`
- `objects/obj_controller/Alarm_2.gml`

Resultado: `GOBO_CHECK: PASS (3 files)`.

### 6.3 Limite del entorno

No habia `Igor`, `GameMaker`, `GameMakerStudio` ni `gm-cli` disponible en PATH. No se ejecuto un rebuild ni se afirma que los tests runtime hayan corrido en GameMaker.

---

## 7. Pruebas runtime preparadas

Tras New Game, esperar al log `New Game Seed validated: 10 actors, 18 relations` y ejecutar en la consola debug:

```gml
var _state = political_state_get();
show_debug_message("Actors: " + string(array_length(_state.actors) == 10));
show_debug_message("Relations: " + string(array_length(_state.relations) == 18));
show_debug_message("Ownership systems: " + string(array_length(struct_get_names(_state.ownership)) == 1));

var _player = actor_registry_get("player_chapter");
show_debug_message(_player.display_name + " | " + _player.actor_type);
show_debug_message("Player home: " + _player.home_system_id); // system_terra

show_debug_message("Player -> Imperium: " + string(actor_registry_get_relation_opinion("player_chapter", "compat_imperium"))); // 10
show_debug_message("Imperium -> Player: " + string(actor_registry_get_relation_opinion("compat_imperium", "player_chapter"))); // 100
show_debug_message("Legacy disposition: " + string(obj_controller.disposition[eFACTION.IMPERIUM])); // 10

show_debug_message("Owner Terra planet 0: " + territory_owner_get("system_terra", "0")); // player_chapter
show_debug_message("Owner Terra system: " + territory_system_owner_get("system_terra")); // player_chapter

show_debug_message("Facts: " + string(array_length(_state.facts) == 1));
show_debug_message("Knowledge: " + string(array_length(_state.knowledge) == 1));
var _fact_id = _state.facts[0].fact_id;
show_debug_message("Fact ID: " + _fact_id); // global:system_terra:founding
show_debug_message("Knowledge confidence: " + string(knowledge_get("player_chapter", _fact_id).confidence)); // 100

with (obj_p_fleet) {
    show_debug_message("Fleet actor: " + compat_fleets_get_actor(id)); // player_chapter
    show_debug_message("Fleet order: " + compat_fleets_get_order(id)); // none
}

political_state_validate(_state, "M1-G runtime test");
```

Para probar persistencia:

1. Confirmar que el autosave inicial termina sin excepciones.
2. Volver al menu y cargar ese autosave mediante Load Game.
3. Repetir las comprobaciones de actors, relations, ownership, fact, knowledge y fleet actor.
4. Confirmar en logs `POLITICAL state loaded`, `POLITICAL legacy projections synchronized` y la validacion post-load.

Para probar `_options.home_system`, ejecutar el seed en una sesion desechable con un hogar distinto y comprobar que player actor, ownership, fact subject y fact ID usan ese mismo sistema. Esta llamada vuelve a resetear Political y genera otro autosave; no debe ejecutarse sobre una partida que se quiera conservar.

---

## 8. Checklist final

| Entregable | Estado |
|---|---|
| `scr_new_game_seed.gml` | Completado |
| `scr_new_game_seed.yy` con padre `save_load` | Completado |
| Entrada unica en `ChapterMaster.yyp` | Completado |
| Seed de 10 actors y 18 relations | Implementado |
| Ownership, fact y knowledge iniciales | Implementado |
| Fleet actor y strategic order | Implementado |
| Sync, validacion y guardado inicial | Implementado |
| Integracion post world gen | Completada |
| Contrato estatico | PASS |
| GoboCat `--check` | PASS |
| Tests runtime | Preparados; pendientes de ejecutar con GameMaker |

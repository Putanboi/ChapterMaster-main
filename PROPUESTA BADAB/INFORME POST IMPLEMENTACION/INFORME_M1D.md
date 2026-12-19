# INFORME POST IMPLEMENTACION - M1-D

**Fecha:** 2026-12-15
**Alcance:** M1-D (adapter central, disposition, faction status y actor identity en flotas)
**Plan de referencia:** `PROPUESTA BADAB/PLAN_IMPLEMENTACION_M1.md` (seccion M1-D) y prompt de entrega M1-D
**Depende de:** M1-A (schema y persistencia), M1-B (actor registry) y M1-C (ownership)
**Estado:** Implementado y verificado de forma estatica. Verificacion en runtime pendiente de rebuild (F5).

---

## 1. Resumen

M1-D agrega la fachada de compatibilidad entre el estado politico nuevo y los datos legacy:

- `compat_adapter_*` concentra las lecturas y escrituras publicas del adapter.
- `disposition[]` se proyecta desde `relations[player_chapter -> compat_faction].dimensions.opinion`.
- Las escrituras de disposition actualizan primero la relacion y despues la proyeccion legacy.
- `faction_status[]` se deriva de `relation.stance` y `legal_status`; no existe un setter publico de status.
- Las flotas tienen `actor_id` opcional y `strategic_order` almacenado, sin ejecutar ordenes hasta M4+.
- `compat_adapter_sync_all()` sincroniza disposition, faction status y ownership solo como API opt-in; la inicializacion normal no pisa los arrays legacy de diplomacia.

---

## 2. Entregables

Cuatro assets reales bajo `save_load`, cada uno con su `.gml`, su `.yy` y su entrada en `ChapterMaster.yyp`:

| Asset | Responsabilidad |
|---|---|
| `scripts/scr_compat_adapter/scr_compat_adapter.gml` | Fachada central, validacion de faccion y sincronizacion global |
| `scripts/scr_compat_disposition/scr_compat_disposition.gml` | Relation opinion <-> disposition legacy mediante una unica via de escritura |
| `scripts/scr_compat_faction_status/scr_compat_faction_status.gml` | Status derivado y proyeccion read-only para consumidores legacy |
| `scripts/scr_compat_fleets/scr_compat_fleets.gml` | Actor ID opcional y almacenamiento de strategic orders |

Los cuatro `.yy` se crearon copiando el formato de `scr_political_schema.yy`, con el nombre correspondiente y el padre `folders/Scripts/save_load.yy`. Se generaron manualmente porque GameMaker no los creo al incorporar los scripts.

Tambien se ampliaron las consultas de `scripts/scr_actor_queries/scr_actor_queries.gml` con:

- `actor_registry_get_relation(_from_actor_id, _to_actor_id)`.
- `actor_registry_get_relation_opinion(_from_actor_id, _to_actor_id)`.

Estas dos consultas eran necesarias para el contrato del adapter y sus pruebas; M1-E podra ampliar el CRUD completo de relations.

---

## 3. API publica

### 3.1 Adapter central

| Funcion | Retorno | Semantica |
|---|---|---|
| `compat_adapter_init()` | Bool | Asegura el estado politico y proyecta ownership, sin pisar diplomacia legacy |
| `compat_adapter_sync_all()` | Bool | Proyeccion opt-in de disposition, faction status y ownership |
| `compat_adapter_get_disposition(_faction)` | Real | Lee opinion desde relations, con fallback legacy |
| `compat_adapter_set_disposition(_faction, _value)` | Bool | Escribe relation y proyecciones legacy |
| `compat_adapter_get_faction_status(_faction)` | String | Deriva status desde stance y legal_status |
| `compat_adapter_get_fleet_actor(_fleet_obj)` | String | Actor ID o cadena vacia |
| `compat_adapter_set_fleet_actor(_fleet_obj, _actor_id)` | Bool | Asigna un actor existente y activo |

`compat_adapter_sync_ownership()` y `compat_adapter_sync_all_ownership()` ya existian en M1-C. No se duplicaron ni se crearon aliases recursivos; la fachada global los reutiliza.

### 3.2 Disposition

| Funcion | Retorno | Semantica |
|---|---|---|
| `compat_disposition_get(_faction)` | Real | Opinion politica o valor legacy si no existe relation |
| `compat_disposition_set(_faction, _value)` | Bool | Clamp a -100..100, escritura politica y proyeccion |
| `compat_disposition_sync_all()` | Bool | Proyecta todas las relations player -> compat disponibles |
| `_compat_disposition_map_legacy_to_relation(_faction, _value)` | Struct | Actualiza dimensiones, confidence, stance y turno |

Mapeo aplicado:

```gml
opinion = clamp(value, -100, 100);
affinity = max(opinion, 0);
hostility = max(-opinion, 0);
confidence.opinion = 100;
confidence.affinity = 100;
confidence.hostility = 100;
```

Las dimensiones sin fuente legacy (`trust`, `fear`, `respect` y `tension`) conservan su valor y confidence actuales durante este mapeo; solo nacen en cero si la relation se crea en esa llamada. `stance` se recalcula con `political_relation_calculate_stance()`.

Si los actores player y compat existen pero todavia no tienen relation, la escritura crea una con la forma valida de M1-A. Si falta alguno de los actores, la escritura falla loud en lugar de fingir una sincronizacion.

### 3.3 Faction status

| Stance | Legal status | Resultado |
|---|---|---|
| `hostile` | cualquiera | `War` |
| `friendly`, `neutral`, `strained` | `hostile` | `War` |
| `friendly`, `neutral`, `strained` | `recognized` | `Allied` |
| `strained` | `neutral` o `unrecognized` | `Antagonism` |
| `friendly`, `neutral` | `neutral` o `unrecognized` | `Neutral` |

`legal_status` es un campo opcional de la relation. Si esta ausente se considera `unrecognized`. El estado plano de M1-A permite conservarlo en save/load sin instancias ni metodos.

No existe `compat_faction_status_set()`. `compat_faction_status_project()` solo recalcula y escribe la proyeccion legacy; no acepta un status arbitrario como entrada.

### 3.4 Fleets

| Funcion | Retorno | Semantica |
|---|---|---|
| `compat_fleets_get_actor(_fleet_obj)` | String | Lee `fleet.actor_id` |
| `compat_fleets_set_actor(_fleet_obj, _actor_id)` | Bool | Rechaza actores ausentes o no activos |
| `compat_fleets_get_order(_fleet_obj)` | String | Lee la orden almacenada |
| `compat_fleets_set_order(_fleet_obj, _order)` | Bool | Valida y almacena la orden, sin ejecutarla |

Ordenes aceptadas: `none`, `raid`, `defend`, `escort`, `reinforce`, `withdraw`, `return` y `front_assign`.

La sincronizacion entre flotas y un futuro ownership registry no se implemento: pertenece a M4+ y el ownership actual es territorial.

---

## 4. Integracion

| Archivo | Cambio |
|---|---|
| `objects/obj_controller/Create_0.gml` | `compat_adapter_init()` despues de `political_state_reset(turn)` en partida nueva |
| `scripts/scr_load/scr_load.gml` | `compat_adapter_init()` despues de `political_load_from_game_save()` |
| `objects/obj_p_fleet/Create_0.gml` | Inicializa `actor_id = ""` y `strategic_order = "none"` |
| `objects/obj_en_fleet/Create_0.gml` | Inicializa `actor_id = ""` y `strategic_order = "none"` |
| `ChapterMaster.yyp` | Cuatro entradas nuevas en orden alfabetico bajo los demas `scr_compat_*` |

Los campos nuevos de flota entran en `serialize()` mediante `copy_serializable_fields()`. En saves antiguos, `Create` deja los defaults y `deserialize()` no los sobrescribe.

`territory_transfer()` sigue llamando unicamente al sync de ownership de M1-C. No se modifico la autoridad ni la direccion de ownership.

---

## 5. Decisiones y limites

1. **Sin write legacy -> nuevo:** una asignacion directa a `disposition[]` no se importa a relations. El camino admitido es `compat_adapter_set_disposition()`.
2. **Fallback de lectura:** si no existe relation, disposition y faction status conservan el valor legacy. El seed actual siembra todas las facciones; el fallback sigue cubriendo estados parciales y saves antiguos.
3. **Sin setter de faction status:** el array se actualiza solo como proyeccion derivada opt-in.
4. **Sin strategic AI en M1-D:** las ordenes se validan y persisten, pero no producen movimiento ni decisiones.
5. **Sin ownership de flotas:** no se invento una coleccion nueva ni se reutilizo incorrectamente el ownership territorial.
6. **Partida nueva:** `Create_0` inicializa un estado vacio seguro y `Alarm_2` ejecuta despues el seed completo con actores, relations y ownership del hogar real.
7. **Faction status derivado:** `legal_status` conserva el baseline (`recognized` -> `Allied`, `hostile` -> `War`); para `neutral` y `unrecognized`, el stance decide entre `Neutral`, `Antagonism` y `War`.

---

## 6. Verificacion estatica

Comprobaciones ejecutadas sobre el workspace:

- 19 funciones requeridas presentes exactamente una vez.
- Cuatro scripts nuevos en ASCII puro, LF, sin tabs y con salto de linea final.
- Cuatro entradas nuevas en `ChapterMaster.yyp`, una por asset.
- `ChapterMaster.yyp` parseado tras normalizar sus trailing commas propios del formato GameMaker.
- `git diff --check` sin errores en los archivos tracked modificados.
- Los cuatro `.yy` usan el mismo formato que `scr_political_schema.yy` y el padre `save_load`.
- No se redeclararon las funciones ownership de M1-C ni se introdujeron aliases recursivos.

No habia `Igor`, `GameMaker` ni otro compilador disponible en PATH. Por tanto, este informe no afirma que el rebuild o las pruebas runtime se hayan ejecutado.

---

## 7. Pruebas runtime pendientes

Ejecutar en una partida migrada con `player_chapter` y `compat_imperium` activos:

```gml
// 1. Disposition roundtrip
compat_adapter_set_disposition(eFACTION.IMPERIUM, 50);
show_debug_message(string(compat_adapter_get_disposition(eFACTION.IMPERIUM))); // 50
show_debug_message(string(actor_registry_get_relation_opinion("player_chapter", "compat_imperium"))); // 50
show_debug_message(string(obj_controller.disposition[eFACTION.IMPERIUM])); // 50

// 2. Faction status derivado
var _relation = actor_registry_get_relation("player_chapter", "compat_imperium");
_relation.legal_status = "recognized";
show_debug_message(compat_adapter_get_faction_status(eFACTION.IMPERIUM)); // Allied
_relation.legal_status = "unrecognized";
show_debug_message(compat_adapter_get_faction_status(eFACTION.IMPERIUM)); // Neutral

// 3. Fleet actor y strategic order
var _fleet = instance_create(0, 0, obj_p_fleet);
show_debug_message(string(compat_adapter_set_fleet_actor(_fleet, "player_chapter"))); // 1
show_debug_message(compat_adapter_get_fleet_actor(_fleet)); // player_chapter
compat_fleets_set_order(_fleet, "defend");
show_debug_message(compat_fleets_get_order(_fleet)); // defend
instance_destroy(_fleet);

// 4. Sync global
show_debug_message(string(compat_adapter_sync_all())); // 1
political_state_validate(political_state_get(), "M1-D runtime test");
```

Tambien falta comprobar en runtime:

- Save/load de disposition, `legal_status`, `actor_id` y `strategic_order`.
- Fleet con actor inexistente, inactivo o destroyed: setter devuelve false y no cambia `actor_id`.
- Orden desconocida: falla loud.
- Faction status para `neutral`, `strained` y `hostile` segun la tabla.
- Sync posterior a carga sin cambiar los owners proyectados por M1-C.

---

## 8. Siguiente paso

1. Abrir `ChapterMaster.yyp`, Clean y Rebuild; confirmar que los cuatro assets aparecen bajo `save_load`.
2. Cargar una partida migrada y ejecutar las pruebas de la seccion 7.
3. Guardar y cargar para verificar la persistencia de los campos nuevos.
4. Continuar con M1-E para relations/facts/knowledge y M1-G para el seed completo de partida nueva.

---

## 9. Revision post implementacion (Opcion B)

Tras la revision M1-C/M1-G se corrigio la convivencia con el gameplay legacy:

- `compat_adapter_init()` ya no llama a `compat_adapter_sync_all()`; solo asegura el estado
  y proyecta ownership. Guardar y cargar ya no revierte `disposition[]` ni
  `faction_status[]` legacy.
- `compat_disposition_set()` dejo de proyectar `faction_status[]`; el status queda como
  lectura derivada con fallback legacy.
- `_compat_disposition_map_legacy_to_relation()` solo actualiza `opinion`, `affinity`,
  `hostility` y sus confidences; conserva las demas dimensiones.
- `compat_faction_status_to_legal_status()` mapea el texto legacy a `legal_status` para el
  seed y la migracion.
- `_compat_faction_status_derive()` prioriza `legal_status`: `hostile` -> `War`;
  `recognized` -> `Allied`; `neutral` o `unrecognized` se derivan del stance
  (`strained` -> `Antagonism`, resto -> `Neutral`, `hostile` -> `War`). Con el baseline
  legacy, el getter reproduce `Allied`, `Neutral`, `Antagonism` y `War` en partida nueva y
  en saves migrados.
- `compat_adapter_sync_all()` queda como API explicita opt-in; las pruebas runtime de la
  seccion 7 que la usan deben ejecutarse solo en sesiones controladas.
- La proyeccion de ownership limpia `p_owner` de planetas ausentes del registro para evitar
  valores obsoletos.

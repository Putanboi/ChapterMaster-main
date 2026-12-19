# INFORME POST IMPLEMENTACION - M1-E

**Fecha:** 2026-12-16
**Alcance:** M1-E (relations, facts, knowledge y stance derivado)
**Plan de referencia:** `PROPUESTA BADAB/PLAN_IMPLEMENTACION_M1.md` y contrato M1-E suministrado
**Dependencias:** M1-A, M1-B, M1-C y M1-D
**Estado:** Implementado. Contrato estatico y GoboCat verificados. Ejecucion runtime pendiente de GameMaker.

---

## 1. Resumen

M1-E proporciona CRUD y consultas sobre las colecciones plain data de `global.political_state`:

- `facts` es un array de facts compartidos con IDs unicos y scoped IDs generados automaticamente.
- `knowledge` es un array aislado por `observer_id + fact_id`, con confidence de 0 a 100.
- `relations` es un array de relations dirigidas con siete dimensiones y confidence independiente por dimension.
- `stance` se deriva siempre de las dimensiones; no se acepta como escritura publica.
- M1-A conserva la persistencia de los tres arrays sin cambios de schema.
- M1-D reutiliza `relation_create()` cuando necesita crear la relation de disposition.

No se crearon mapas persistentes ni claves `from|to`. Las busquedas recorren los arrays y devuelven los structs vivos o sus IDs estables.

---

## 2. Entregables

| Asset | Responsabilidad |
|---|---|
| `scripts/scr_fact_registry/scr_fact_registry.gml` | CRUD, queries, scoped IDs y proteccion de referencias de facts |
| `scripts/scr_knowledge/scr_knowledge.gml` | CRUD de knowledge aislado por observador |
| `scripts/scr_relations/scr_relations.gml` | CRUD de relations dirigidas, dimensiones, confidence y legal status |
| `scripts/scr_stance/scr_stance.gml` | Proyeccion rebuildable mediante `political_relation_calculate_stance()` |

Los cuatro `.yy` existen con el formato de `scr_political_schema.yy` y el padre `folders/Scripts/save_load.yy`. Los cuatro recursos aparecen exactamente una vez en `ChapterMaster.yyp`.

`political_relation_calculate_stance()` aparece una sola vez en el proyecto, dentro de `scr_stance.gml`. Las queries `actor_registry_get_relation()` y `actor_registry_get_relation_opinion()` se conservan en `scr_actor_queries.gml` y son reutilizadas por el CRUD.

---

## 3. API publica

### 3.1 Fact registry

| Funcion | Retorno | Semantica |
|---|---|---|
| `fact_registry_create(_data)` | String | Crea un fact y devuelve su `fact_id` |
| `fact_registry_get(_fact_id)` | Struct o undefined | Devuelve el fact vivo |
| `fact_registry_find(_filter)` | Array de String | Filtra por `scope`, `subject_id` y/o `confirmed` |
| `fact_registry_update(_fact_id, _data)` | Bool | Actualizacion parcial; el ID es estable |
| `fact_registry_destroy(_fact_id)` | Bool | Elimina solo si knowledge y actor memories no lo referencian |

Campos de creacion: `scope`, `subject_id`, `content`, `source_actor`, y los opcionales `fact_id`, `source_turn` y `confirmed`.

Si se omite `fact_id`, se genera con esta forma:

```text
scope:subject_id:content.type
```

Si `content.type` no existe, se omiten sus dos ultimos separadores logicos y el ID queda en `scope:subject_id`. Las colisiones reciben el sufijo `:2`, `:3`, etc. Un `fact_id` explicito se conserva y se rechaza si ya existe.

`source_turn` usa `political_runtime_turn()` por defecto. `confirmed` usa `false` por defecto. `political_fact_scopes()` valida los siete scopes: `global`, `actor`, `relation`, `location`, `conflict`, `front` y `campaign`.

### 3.2 Knowledge

| Funcion | Retorno | Semantica |
|---|---|---|
| `knowledge_set(_observer_id, _fact_id, _confidence, _interpretation)` | Bool | Crea o actualiza el par unico observer/fact |
| `knowledge_get(_observer_id, _fact_id)` | Struct o undefined | Lee exclusivamente ese par |
| `knowledge_get_all(_observer_id)` | Array de Struct | Devuelve solo entradas del observador |
| `knowledge_remove(_observer_id, _fact_id)` | Bool | Elimina una entrada sin afectar a otros observadores |

`confidence` debe ser un real entre 0 y 100. `knowledge_set()` devuelve `false` si el observer actor o el fact no existen, evitando referencias rotas al guardar. `last_updated` se renueva con el turno runtime.

### 3.3 Relations

```gml
relation_create(
    from_actor_id,
    to_actor_id,
    opinion,
    trust,
    fear,
    respect,
    affinity,
    hostility,
    tension,
    confidence = undefined
);
```

| Funcion | Retorno | Semantica |
|---|---|---|
| `relation_create(...)` | Struct | Crea una direction y devuelve la relation viva |
| `relation_get(_from_actor_id, _to_actor_id)` | Struct o undefined | Consulta una direction |
| `relation_update(_from_actor_id, _to_actor_id, _data)` | Bool | Actualizacion parcial y rebuild de stance |
| `relation_destroy(_from_actor_id, _to_actor_id)` | Bool | Elimina solo la direction indicada |
| `relation_set_legal_status(...)` | Bool | Actualiza legal status mediante `relation_update()` |

Las siete dimensiones se almacenan siempre en el orden canonico del schema: `opinion`, `trust`, `fear`, `respect`, `affinity`, `hostility`, `tension`.

- Los actores source y target deben existir.
- Una direction duplicada falla loud; create no actua como upsert.
- Dimensions aceptan valores de -100 a 100.
- Confidence acepta valores de 0 a 100 por dimension. Si se omite el struct, todas quedan en 0 (desconocido).
- `relation_update()` fusiona dimensions y confidence con los valores actuales.
- `treaty_ids` y `grievance_ids` son arrays de strings.
- `stance` no es un campo admitido por create o update: siempre se recalcula.

No existe un `relation_id` persistente ni un retorno `from|to`; la identidad logica es el par dirigido de actor IDs dentro del array.

### 3.4 Stance

```gml
score = opinion + trust + respect - fear - hostility - tension;
```

| Score | Stance |
|---|---|
| `score > 50` | `friendly` |
| `score > 10` | `neutral` |
| `score > -30` | `strained` |
| Resto | `hostile` |

`affinity` se conserva como dimension independiente pero no participa en la formula especificada. Toda llamada a `relation_update()` recalcula stance, incluso si solo cambia otro campo, por lo que tambien repara una proyeccion obsoleta.

---

## 4. Integracion

| Archivo | Cambio final |
|---|---|
| `ChapterMaster.yyp` | Cuatro recursos M1-E bajo `save_load` |
| `scripts/scr_political_schema/scr_political_schema.gml` | Conserva schema, defaults y validacion; no duplica el calculo de stance |
| `scripts/scr_actor_queries/scr_actor_queries.gml` | Conserva las dos queries de relation reutilizadas por M1-E |
| `scripts/scr_compat_disposition/scr_compat_disposition.gml` | `_compat_disposition_relation_ensure()` crea relations mediante `relation_create()` |
| `scripts/scr_compat_faction_status/scr_compat_faction_status.gml` | Sin cambios; consume stance y legal status |
| Save/load M1-A | Sin cambios; ya persiste facts, knowledge y relations |

---

## 5. Verificacion ejecutada

### 5.1 Contrato estatico

Comprobaciones ejecutadas sobre el workspace:

- Cuatro `.gml` y cuatro `.yy` presentes.
- Nombre y padre `save_load` correctos en cada `.yy`.
- Cuatro rutas M1-E presentes exactamente una vez en `ChapterMaster.yyp`.
- `ChapterMaster.yyp` y los `.yy` parseados tras normalizar sus trailing commas propios del formato GameMaker.
- Scripts nuevos en ASCII puro, LF, sin tabs y con salto de linea final.
- Una sola declaracion global de `political_relation_calculate_stance()`.
- Firma posicional de siete dimensiones y confidence opcional presente.
- Ningun retorno `from|to` y ninguna escritura publica de stance en `relation_update()`.

Resultado: `STATIC CONTRACT: PASS`.

### 5.2 GoboCat

GoboCat se descargo de forma aislada en `.codex-tools/gobocat/` dentro del workspace. Se ejecuto sobre los cuatro scripts M1-E y sobre `scr_political_schema.gml` y `scr_compat_disposition.gml`.

Resultado final: `GOBO CHECK: PASS (6 files)` tras formatear `scr_relations.gml` con la herramienta.

### 5.3 Limite del entorno

No habia `Igor`, `GameMaker`, `GameMakerStudio` ni `gm-cli` disponible en PATH. Por tanto, no se ejecuto un rebuild ni se afirma que los tests runtime hayan corrido en GameMaker.

---

## 6. Pruebas runtime del contrato

Ejecutar en una sesion desechable con `global.political_state`, `obj_controller`, `player_chapter` y `compat_imperium` disponibles. La relation del ejemplo no debe existir antes de la prueba.

```gml
// 1. Fact CRUD
var _fid = fact_registry_create({scope: "global", subject_id: "system_deliverance", content: {type: "meeting"}, source_actor: "player_chapter"});
show_debug_message(fact_registry_get(_fid).fact_id); // global:system_deliverance:meeting

// 2. Knowledge aislado
knowledge_set("player_chapter", _fid, 80, "hostile");
show_debug_message(string(knowledge_get("player_chapter", _fid).confidence)); // 80
show_debug_message(string(knowledge_get("compat_imperium", _fid))); // undefined

// 3. Relation
var _relation = relation_create("player_chapter", "compat_imperium", 50, -10, 30, 60, 5, 0, 40);
show_debug_message(string(actor_registry_get_relation_opinion("player_chapter", "compat_imperium"))); // 50
show_debug_message(_relation.stance); // neutral

// 4. Proyeccion de status con los valores suministrados
var _rel = actor_registry_get_relation("player_chapter", "compat_imperium");
_rel.legal_status = "recognized";
show_debug_message(compat_adapter_get_faction_status(eFACTION.IMPERIUM)); // Neutral

// 5. Friendly y Allied, sin cambiar los umbrales
relation_update("player_chapter", "compat_imperium", {dimensions: {fear: 0, tension: 0}});
show_debug_message(_rel.stance); // friendly
show_debug_message(compat_adapter_get_faction_status(eFACTION.IMPERIUM)); // Allied

political_state_validate(political_state_get(), "M1-E runtime test");
```

### Correccion del ejemplo original

Los valores `50, -10, 30, 60, 5, 0, 40` producen:

```text
50 + (-10) + 60 - 30 - 0 - 40 = 30
```

Por el contrato, score 30 es `neutral` y legal status `recognized` proyecta `Neutral`, no `Allied`. El comentario `Allied` del prompt era incompatible con la formula y los umbrales. No se altero la formula para forzar ese resultado. El paso 5 obtiene score 100 y comprueba `Allied` correctamente.

### Pruebas CRUD adicionales

```gml
// Knowledge actualiza sin duplicar y mantiene aislamiento
var _count = array_length(political_state_get().knowledge);
knowledge_set("player_chapter", _fid, 90, "neutral");
show_debug_message(string(array_length(political_state_get().knowledge) == _count)); // 1
knowledge_set("compat_imperium", _fid, 25, "friendly");
show_debug_message(string(knowledge_get("player_chapter", _fid).confidence)); // 90
show_debug_message(string(knowledge_get("compat_imperium", _fid).confidence)); // 25

// El borrado queda bloqueado hasta retirar todas las referencias
show_debug_message(string(fact_registry_destroy(_fid))); // 0
knowledge_remove("player_chapter", _fid);
show_debug_message(string(fact_registry_destroy(_fid))); // 0
knowledge_remove("compat_imperium", _fid);
show_debug_message(string(fact_registry_destroy(_fid))); // 1

// Relation dirigida, actualizacion parcial y stance derivado
relation_update("player_chapter", "compat_imperium", {dimensions: {opinion: -80}});
show_debug_message(_rel.stance); // hostile
show_debug_message(string(_rel.dimensions.trust)); // -10
show_debug_message(string(relation_set_legal_status("player_chapter", "compat_imperium", "hostile"))); // 1
show_debug_message(_rel.legal_status); // hostile
show_debug_message(string(relation_destroy("player_chapter", "compat_imperium"))); // 1
show_debug_message(string(relation_destroy("player_chapter", "compat_imperium"))); // 0
```

Tambien deben comprobarse en GameMaker:

- Save/load roundtrip de facts, knowledge, relations y `legal_status`.
- `fact_registry_find()` con filtros simples y combinados.
- Confidence y dimensiones fuera de rango: error loud sin mutacion parcial.
- Dos directions independientes y rechazo de una direction duplicada.
- Los cuatro umbrales de stance, incluidos los valores exactos 50, 10 y -30.

---

## 7. Checklist final

| Entregable | Estado |
|---|---|
| `scr_fact_registry.gml` y `.yy` | Completado |
| `scr_knowledge.gml` y `.yy` | Completado |
| `scr_relations.gml` y `.yy` | Completado |
| `scr_stance.gml` y `.yy` | Completado |
| Registro bajo `save_load` en `ChapterMaster.yyp` | Completado |
| Queries en `scr_actor_queries.gml` | Verificadas y reutilizadas |
| Integracion con M1-D | Completada |
| Contrato estatico | PASS |
| GoboCat `--check` | PASS |
| `INFORME_M1E.md` | Completado |
| Tests runtime | Preparados; pendientes de ejecutar con GameMaker |

---

## 8. Correcciones post revision M1-C/M1-G

- `relation_create()` acepta un `legal_status` opcional validado contra
  `relation_legal_statuses()`; el default sigue siendo `"unrecognized"`.
- `relation_update()` solo escribe `legal_status` si ya existia en la relation o si se
  suministra explicitamente, y valida el valor recibido.
- `political_state_validate_relations()` valida `legal_status` cuando el campo esta
  presente.
- `fact_registry_create()` valida los campos requeridos antes de construir el fact y
  `fact_registry_generate_id()` ya no accede a `content` sin comprobar su existencia.
- `territory_transfer()` usa `fact_registry_create()` / `fact_registry_destroy()` en lugar
  de mutar el array directamente.

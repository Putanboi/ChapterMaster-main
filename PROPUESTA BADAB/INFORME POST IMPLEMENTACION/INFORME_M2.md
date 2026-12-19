# INFORME POST IMPLEMENTACION - M2

**Fecha:** 2026-12-18
**Alcance:** M2: NPC Chapters, autonomia, politica interna, liderazgo, ordenes de flota, persistencia y queries
**Dependencias:** M1-A a M1-G
**Estado:** Implementado, compilado con Igor (VM) y verificado de forma estatica. La suite M1 conserva 253 checks en verde. El smoke runtime M2 queda pendiente de ejecucion en consola de GameMaker.

> **Nota de nomenclatura:** el bloque aqui implementado corresponde al dominio de NPC Chapters
> que el `ROADMAP` clasifica como M4. El M2 original del `ROADMAP` (diplomacia) sigue pendiente.
> Los nombres de scripts, rutas y documentos se mantienen como `M2`/`m2_*` para no romper
> referencias existentes.

---

## 1. Resumen

M2 convierte un NPC Chapter en un actor politico persistente con perfil agregado, metas,
agravios, lealtad, liderazgo, politica interna y autonomia derivada. La identidad estable sigue
siendo el `actor_id` de M1. `faction_ref` se conserva solo como proyeccion legacy.

Se implementaron 15 scripts GML, sus 15 recursos `.yy` y su registro en `ChapterMaster.yyp`.
Todos los recursos usan el padre `save_load` y aparecen una sola vez, en orden alfabetico.
Se agrego ademas un script de prueba aislado (`scripts/m2_npc_smoke/scr_npc_smoke`) con su
recurso `.yy` y registro en `ChapterMaster.yyp`, sin dependencias de gameplay.

No se implemento economia ni ejecucion de flotas. Las ordenes se almacenan y pueden proyectarse
a los campos M1 `actor_id` y `strategic_order`; movimiento y combate quedan diferidos a M4+.

---

## 2. Entregables

| Directorio | Scripts | Contenido |
|---|---|---|
| `scripts/m2_npc_chapter/` | `scr_npc_chapter_definition`, `scr_npc_chapter_registry` | Perfil agregado, normalizacion, validacion, CRUD y tombstones |
| `scripts/m2_npc_autonomy/` | `scr_npc_goals`, `scr_npc_grievances`, `scr_npc_autonomy`, `scr_npc_internal_politics`, `scr_npc_offscreen`, `scr_npc_leader`, `scr_npc_loyalty` | Agencia, autonomia derivada, facciones internas, sucesion, lealtad y turnos off-screen |
| `scripts/m2_npc_fleet_integration/` | `scr_npc_fleet_orders`, `scr_npc_fleet_ai` | Ordenes persistentes y seleccion determinista sin ejecucion |
| `scripts/m2_npc_persistence/` | `scr_npc_chapter_persistence`, `scr_npc_autonomy_persistence` | Snapshots deep-clone, orden determinista, carga y referencias cruzadas |
| `scripts/m2_npc_queries/` | `scr_npc_chapter_queries`, `scr_npc_queries` | Consultas por ID, filtros, resumenes y rankings |
| `scripts/m2_npc_smoke/` | `scr_npc_smoke` | Smoke runtime aislado sobre `global.political_state` respaldado y restaurado |

Integracion con M1:

- `scr_political_schema`: valida colecciones M2 cuando estan presentes.
- `scr_political_save`: incorpora el orden canonico M2 al snapshot existente.
- `scr_political_load`: reconoce datos M2 y valida sus referencias cruzadas.
- `scr_political_hooks`: ejecuta `npc_offscreen_turn()` al final del turno solo si M2 existe.

Las partidas M1 sin colecciones M2 siguen siendo validas. No fue necesario elevar
`POLITICAL_SCHEMA_VERSION`: la extension es opcional y se inicializa de forma perezosa mediante
`npc_chapter_state_ensure()`.

---

## 3. Estado y contratos

### 3.1 Colecciones

`global.political_state` admite estas colecciones:

| Campo | Forma |
|---|---|
| `npc_chapters` | Struct de perfiles indexado por `actor_id` |
| `npc_goals` | Array de structs con `goal_id` |
| `npc_grievances` | Array de structs con `grievance_id` |
| `npc_fleet_orders` | Array de structs con `order_id` |
| `npc_offscreen_log` | Array de structs con `action_id` |

No se usan claves compuestas `from|to` para metas, agravios o facciones. Las relaciones M1
conservan su propio contrato dirigido.

### 3.2 Identidad y destruccion

`npc_chapter_registry_create()` crea primero una definicion valida y despues registra:

1. Un actor M1 de tipo `npc_chapter` (`ACTOR_TYPE_NPC_CHAPTER`) mediante `actor_registry_create()`,
   con `faction_ref` por defecto `eFACTION.IMPERIUM` y `tags` por defecto `["npc"]`, y proyecta
   `display_name`, `home_system_id` y `capabilities` al actor M1.
2. Un perfil M2 en `npc_chapters[actor_id]`.
3. El estado de autonomia calculado desde los factores autoritativos.

La creacion de NPC Chapters es explicita: `new_game_seed_init()` no siembra NPC Chapters y las
partidas nuevas siguen arrancando solo con los actores M1 base. El smoke M2 crea sus propios
actores y capitulos sobre un estado vacio temporal, sin tocar el seed.

`npc_chapter_registry_destroy()` no elimina registros. Marca el actor y el perfil como
`destroyed`, escribe `destroyed_turn` y mantiene disponibles las referencias historicas.
Una carga con un actor destruido y un perfil vivo se rechaza.

### 3.3 Politica interna

Los porcentajes `loyalists`, `reformists`, `separatists` y `uncommitted` se normalizan a 100.
`dominant_faction` y `dominant_support` se derivan, no se aceptan como entrada autoritativa.
Los empates se resuelven por el orden canonico declarado en `npc_internal_politics_groups()`.

API principal:

```gml
npc_internal_politics_update(_actor_id, _data);
npc_internal_politics_shift(_actor_id, _group, _delta);
npc_internal_politics_get(_actor_id);
```

### 3.4 Autonomia derivada

`npc_autonomy_calculate()` recalcula siete factores:

1. `grievance_pressure`
2. `obligation_strain`
3. `institutional_loyalty`
4. `recognition`
5. `internal_support`
6. `military_confidence`
7. `economic_self_sufficiency`

El ultimo factor usa capacidades agregadas ya declaradas, como logistica o produccion. No crea
inventario, recursos, ingresos ni ninguna coleccion `economy`.

Las salidas derivadas son `effective_autonomy`, `secession_risk`, `reform_risk`,
`obedience_cost` e `independence_capacity`. Los valores directos de esas salidas en un payload
de creacion se ignoran. Solo la marca publica `declared` se conserva y puede cambiar mediante
`npc_autonomy_declare()`.

### 3.5 Metas y agravios

Metas:

```gml
_goal_id = npc_goal_create(_actor_id, {goal_type: "defend_home", priority: 70});
npc_goal_progress(_goal_id, 25);
npc_goal_complete(_goal_id, "home_secured");
```

Agravios:

```gml
_grievance_id = npc_grievance_create(_actor_id, {
    against_actor_id: "player_chapter",
    cause: "refused_reinforcements",
    severity: 80,
    legitimacy: 75,
    public: true
});
npc_grievance_check_escalations(_actor_id);
```

La escalada usa severidad, legitimidad, confianza y edad. Los umbrales 40, 65 y 85 producen
`reform_pressure`, `secession_pressure` y `autonomy_crisis`. Cada transicion queda registrada en
el array `escalations` del agravio y modifica apoyo interno mediante una politica visible. Ningun
agravio escribe directamente una probabilidad oculta de secesion.

### 3.6 Liderazgo y lealtad

- Cada perfil tiene `leader`, `leader_history` y `succession_rule`.
- `npc_leader_challenge()` resuelve una transicion por legitimidad y registra al lider depuesto.
- Un desafio fallido conserva un `rival_claimant_id` y reduce legitimidad sin reemplazar al lider.
- `npc_loyalty_add_cause()` registra causas nombradas, sus efectos y su ambito.
- `npc_loyalty_decay_causes()` avanza duraciones sin borrar el resto del historial del Chapter.

Los structs siguen siendo plain data: no contienen metodos, instancias ni `undefined`.

---

## 4. Flotas

Se reutilizan exactamente las ordenes M1 de `_compat_fleets_orders()`:

`none`, `raid`, `defend`, `escort`, `reinforce`, `withdraw`, `return`, `front_assign`.

API principal:

```gml
_order_id = npc_fleet_order_create(_actor_id, "defend", "fleet_key", "system_id");
npc_fleet_order_update(_order_id, {priority: 80});
npc_fleet_order_cancel(_order_id, "superseded");
npc_fleet_order_project_legacy(_order_id, _fleet_obj);
```

`fleet_key` es una referencia durable de texto, no una instancia serializada. La proyeccion legacy
usa `compat_fleets_set_actor()` y `compat_fleets_set_order()` sin mover la flota.

`npc_fleet_ai_choose_order()` selecciona una orden desde la meta activa y la postura del Chapter.
`npc_fleet_ai_turn()` solo recalcula flotas ya identificadas por ordenes anteriores; no escanea
instancias ni inventa identidades persistentes.

Todos los registros mantienen `execution_status = "deferred"` y `executed_turn = -1` en M2.

---

## 5. Persistencia y determinismo

`npc_chapter_persistence_serialize()`:

- valida referencias M1/M2 antes de guardar;
- deep-clona todos los valores con `political_state_clone_plain()`;
- ordena los arrays por `goal_id`, `grievance_id`, `order_id` y `action_id`;
- reconstruye `npc_chapters` con `actor_id` ascendente;
- ordena arrays de referencias e historiales dentro de cada perfil;
- rechaza cualquier valor que no sea plain data.

`npc_chapter_persistence_deserialize()` restaura una copia independiente, ordena y vuelve a validar.
La persistencia de actors permanece en M1. Por tanto, una restauracion M2 exige que los actors M1
correspondientes ya existan en el estado destino.

`npc_autonomy_persistence_serialize()` y `npc_autonomy_persistence_deserialize()` permiten tratar
las cuatro colecciones de agencia por separado. El guardado normal del juego sigue usando
`political_save_prepare()` y `political_load_from_game_save()`, ahora conscientes de M2.

---

## 6. Queries

- `npc_chapter_query_list()` devuelve IDs ordenados, incluidos tombstones por defecto.
- `npc_chapter_query_find()` filtra por estado, doctrina, postura, status legal, hogar, faccion
  dominante y umbrales de autonomia o cohesion.
- `npc_chapter_query_summary()` devuelve una proyeccion pequena para UI o diagnostics.
- `npc_query_chapter_state()` reune perfil, metas, agravios, ordenes y acciones off-screen.
- `npc_query_autonomy_ranking()` ordena por autonomia descendente y desempata por `actor_id`.
- `npc_query_counts()` expone conteos agregados.

Las consultas devuelven clones planos (`political_state_clone_plain()`), no referencias al estado
vivo. Las lecturas internas usan `npc_chapter_collection_read()` para no inyectar colecciones M2
en estados M1-only. Los snapshots de persistencia son los contratos apropiados cuando se necesita
una copia serializable independiente.

---

## 7. Verificacion

Resultados obtenidos en este entorno:

| Check | Resultado |
|---|---|
| `python tools/m1_harness/validate_m1_static.py` | PASS, 253 checks |
| Scripts GML M2 | 15 presentes, mas `scr_npc_smoke` |
| Recursos `.yy` M2 y smoke | 16 presentes, nombre y padre `save_load` correctos |
| Entradas `ChapterMaster.yyp` | 16, sin duplicados y con rutas existentes |
| Entry points M2 y smoke | 43 presentes (41 M2 + 2 del smoke) |
| Funciones globales duplicadas | Ninguna entre los scripts M2, el smoke y el resto del proyecto |
| Llamadas `npc_*`, `political_*`, `actor_*` y `compat_*` | Resueltas contra funciones existentes |
| JSDoc | `@param` y `@returns` presentes en las 175 funciones M2 y smoke |
| Higiene | ASCII, LF, sin tabs y newline final en los archivos M2 y smoke |
| Delimitadores y redeclaracion de argumentos | Sin errores estaticos detectados |
| `Igor.exe windows Compile` (VM) | PASS; paquete GMA compilado sin errores el 2026-12-18 |
| `m2_npc_smoke_run()` en runtime | Pendiente de ejecucion en consola de GameMaker |

Correcciones aplicadas en esta revision:

- `scr_npc_chapter_definition`: `npc_chapter_collection_read()` evita inyectar colecciones M2 en
  estados M1-only durante lecturas, serializacion y queries.
- `scr_npc_chapter_registry`: `create`, `update` y `destroy` validan sobre candidato clonado y
  hacen commit atomico; las operaciones mutadoras exigen estado mutable y `destroy` deja tombstones
  en perfil y actor.
- `scr_npc_autonomy`: la autonomia se deriva con `npc_autonomy_derive()` puro sobre candidato y se
  confirma solo si el perfil completo es valido.
- `scr_npc_goals`, `scr_npc_internal_politics`, `scr_npc_grievances`, `scr_npc_loyalty`,
  `scr_npc_leader` y `scr_npc_offscreen`: estado normalizado sobre candidato, sin mutar en sitio
  antes de validar; el desplazamiento de politica interna por escalada se aplica al candidato
  (`reformists` nivel 1, `separatists` nivel 2+).
- `scr_npc_fleet_orders` y `scr_npc_fleet_ai`: creacion y actualizacion contractuales, cancelacion
  de ordenes activas previas al emitir una nueva (`superseded_by_ai`) y filtros acotados a campos
  conocidos.
- `scr_npc_chapter_persistence` y `scr_npc_autonomy_persistence`: serializacion desde payload
  clonado y deserializacion con validacion de candidato y referencias cruzadas antes de asignar.
- `scr_npc_queries`: consultas de solo lectura sin `state_ensure` mutante y con clones planos.
- `scr_political_schema`: `political_state_has_npc_data()` detecta las cinco colecciones M2 y la
  validacion M2 solo corre cuando hay datos NPC.
- `objects/obj_controller`: limpieza de residuos M0 en `Step_0.gml`, `Alarm_5.gml` y `Create_0.gml`.

El primer runtime de seleccion de Chapter llego al seed y detecto una integracion incorrecta:
`political_state_validate_root()` llamaba a `npc_chapter_persistence_has_data()` incluso cuando el
estado era exclusivamente M1. Se corrigio con `political_state_has_npc_data()`, una comprobacion
local de M1, y con guards equivalentes en save, load y turn-end. Las rutas M1-only ya no resuelven
funciones M2. La regresion estatica especifica y los 253 checks M1 vuelven a pasar.

Falta ejecutar el smoke M2 en tiempo de ejecucion para confirmar creacion, cambio de faccion
dominante, escalada, sucesion, destruccion, turno off-screen y round-trip JSON de guardado. La
compilacion VM ya fue verificada; la invocacion exacta de `m2_npc_smoke_run()` esta documentada
en `tools/m1_harness/runtime_smoke_checks.md`.

---

## 8. Limites deliberados

- Sin economia M2 ni campo `power`.
- Sin ejecucion de movimiento o combate de flotas.
- Sin simulacion company-level: la politica interna es agregada.
- Sin aleatoriedad en el turno off-screen; el orden y las decisiones son deterministas.
- Sin borrado fisico de actors o perfiles destruidos.
- Sin reescritura de la IA legacy de flotas, que conserva la autoridad de ejecucion.

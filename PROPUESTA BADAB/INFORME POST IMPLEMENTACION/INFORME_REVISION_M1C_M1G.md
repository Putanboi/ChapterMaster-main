# INFORME DE REVISION - M1-C a M1-G

**Fecha:** 2026-12-17
**Alcance:** Revision de codigo, integraciones, informes y estado del repositorio para M1-C, M1-D, M1-E, M1-F y M1-G.
**Estado:** Revision estatica. No se modifico codigo.

---

## 1. Resumen

La base de M1-C, M1-E y M1-F es solida en su contrato aislado. Los problemas
concentrados de mayor riesgo estan en la integracion de M1-D con el juego legacy
y en M1-G (seed de partida nueva). Ademas hay pendientes de proceso: conflictos
de merge sin cerrar, scripts temporales en la raiz y entregables del plan que
no existen.

Hallazgos por severidad:

| Severidad | Hallazgo |
|---|---|
| Alta | Adapter M1-D sin llamadores legacy y sync en carga que revierte diplomacia |
| Alta | `faction_status` derivado en partida nueva difiere del baseline legacy |
| Alta | `home_system` por defecto (`system_terra`) apunta a un sistema inexistente |
| Alta | Fact de auditoria de `territory_transfer` no persiste por copy-on-write |
| Alta | Hook M0 activo en `Step_0` durante gameplay normal |
| Media | Conflictos de merge sin cerrar en el indice de git y scripts `fix_*.py` |
| Media | Entregables M1-G (G1-G3), guia de migracion y harness M1 ausentes |
| Media | Sin informe M1-F |
| Baja | Inconsistencias de API, validacion y limpieza en varios modulos |

---

## 2. Bloqueantes y alta severidad

### 2.1 M1-D: adapter muerto y reversion de datos legacy al cargar

**Evidencia:**

- Ningun archivo legacy llama a `compat_adapter_get_disposition`,
  `compat_adapter_set_disposition` ni `compat_adapter_get_faction_status`.
- El gameplay sigue leyendo y escribiendo `obj_controller.disposition[]` y
  `obj_controller.faction_status[]` directamente:
  - `scripts/scr_audience/scr_audience.gml:9,12`
  - `scripts/scr_dialogue/scr_dialogue.gml:73`
  - `scripts/scr_demand/scr_demand.gml:465`
  - `scripts/scr_ancient_ruins/scr_ancient_ruins.gml:396-442`
  - `scripts/scr_cheatcode/scr_cheatcode.gml:292-322`
  - `scripts/scr_destroy_planet/scr_destroy_planet.gml:109`
- `scripts/scr_load/scr_load.gml:115-118` llama `political_load_from_game_save`,
  luego `compat_adapter_init()`.
- `compat_adapter_sync_all()` (`scripts/scr_compat_adapter/scr_compat_adapter.gml:24-29`)
  ejecuta `compat_disposition_sync_all()` y `compat_faction_status_sync_all()`,
  que sobreescriben los arrays legacy con las relations persistidas
  (`scripts/scr_compat_disposition/scr_compat_disposition.gml:76-85`,
  `scripts/scr_compat_faction_status/scr_compat_faction_status.gml:51-61`).

**Consecuencia:** los cambios de diplomacia hechos durante la partida nunca
llegan a las relations. Al guardar y cargar, el sync pisa `disposition[]` y
`faction_status[]` con los valores viejos de las relations, perdiendo el
progreso. El criterio "legacy UI funciona via adapter read" y el write-through
no se cumplen: el adapter solo corre en init/load.

**Recomendacion:** decidir la estrategia de convivencia:
- Opcion A: enganchar los call-sites legacy de lectura/escritura al adapter.
- Opcion B: mientras M1 este incompleto, no ejecutar `sync_all` sobre arrays
  legacy en carga/nueva partida y dejar el adapter como API opt-in.

### 2.2 M1-D/G: `faction_status` derivado rompe el baseline en partida nueva y en saves migrados

**Evidencia:**

- `scripts/scr_new_game_seed/scr_new_game_seed.gml:24-61` crea opinions:
  Imperium 10, Mechanicus 0, Inquisition -10, Ecclesiarchy 5.
- `political_relation_calculate_stance` (`scripts/scr_stance/scr_stance.gml:6-19`)
  con esas opinions (resto de dimensiones 0) devuelve `strained` o `neutral`.
- `_compat_faction_status_derive` (`scripts/scr_compat_faction_status/scr_compat_faction_status.gml:8-20`)
  sin `legal_status` asume `unrecognized`: `friendly` -> `Neutral`,
  `strained` -> `Antagonism`.
- El baseline legacy en `objects/obj_controller/Create_0.gml:840-882` es
  `"Allied"` para Imperium, Mechanicus, Inquisition y Ecclesiarchy.
- `compat_faction_status_sync_all()` sobreescribe `faction_status[]` en la
  primera sincronizacion (seed y carga).
- En saves migrados, `political_migration_create_relations`
  (`scripts/scr_political_migration/scr_political_migration.gml:475-515`) crea
  relations sin `legal_status`; un `Allied` legacy con opinion alta deriva a
  `Neutral`.

**Consecuencia:** regresion visible en checks legacy reales
(`faction_status[IMPERIUM] == "War"`, `scr_demand`, `Armamentarium`,
`EndTurnBattle`, etc.).

**Recomendacion:** no proyectar `faction_status` hasta definir mapeo legal
real; o poblar `legal_status = "recognized"` y revisar umbrales/opiniones del
seed para reproducir el baseline.

### 2.3 M1-G: `home_system` apunta a un sistema fantasma

**Evidencia:**

- `scripts/scr_new_game_seed/scr_new_game_seed.gml:10`:
  `var _home_system = "system_terra";`
- `objects/obj_controller/Alarm_2.gml:1`:
  `new_game_seed_init(global.chapter_name);` sin `_options.home_system`.
- El seed usa `_home_system` para `home_system_id`, ownership del planeta 0 y
  `subject_id`/fact ID `global:system_terra:founding`.

**Consecuencia:** en un sector generado aleatoriamente casi nunca existe una
estrella `system_terra`. El jugador queda como owner de un sistema inexistente,
su homeworld real no tiene owner politico, y el fact founding referencia un
sistema fantasma.

**Recomendacion:** derivar el sistema hogar real desde el world gen/`obj_ini`
y pasarlo en `_options.home_system`.

### 2.4 M1-C: fact de auditoria y rollback de `territory_transfer` con copy-on-write

**Evidencia:**

- `scripts/scr_territory_transfer/scr_territory_transfer.gml:120`:
  `array_push(political_state_get().facts, {...});` muta una referencia temporal
  sin asignar de vuelta al estado.
- `territory_transfer_remove_fact` (`:205-213`) hace `array_delete` sobre una
  copia local `_facts` y no escribe de vuelta en `_state.facts`.
- El proyecto tiene `options/main/options_main.yy`:
  `"option_copy_on_write_enabled": true`.
- El resto de M1 usa el patron correcto:
  `var _facts = _state.facts; ...; _state.facts = _facts;`
  (`scripts/scr_fact_registry/scr_fact_registry.gml:37-39,228-230`,
  `scripts/scr_knowledge/scr_knowledge.gml:81-84`).

**Consecuencia:** con CoW el push probablemente se pierde (no hay audit trail y
`territory_transfer_fact_exists` no detecta colisiones de `operation_id` del
mismo turno), y el rollback no elimina el fact. Verificar en runtime, pero la
inconsistencia respecto al resto del codigo es clara.

**Recomendacion:** usar `fact_registry_create()` y `fact_registry_destroy()` o
aplicar el patron de asignacion de vuelta.

### 2.5 M0: hook de test activo en gameplay normal

**Evidencia:**

- `objects/obj_controller/Step_0.gml` (aprox. lineas 489-493) ejecuta
  `scr_m0_runner("save_principio", 3)` al pulsar la tecla `L`, sin comprobar
  `m0_mode`, sin gate de debug y sin la combinacion anterior Shift+<.
- `scripts/m0_harness/scr_m0_runner.gml` se modifico para copiar fixtures a
  `working_directory + "/m0_fixtures"`.

**Consecuencia:** pulsar `L` en una partida normal inicia el harness M0 (carga
fixture, simula turnos, guarda/carga). Riesgo de corromper la sesion.

**Recomendacion:** quitar el trigger de `Step_0` o condicionarlo a una flag de
desarrollo desactivada por defecto.

---

## 3. Estado del repositorio y proceso

### 3.1 Conflictos de merge sin cerrar

`git status` muestra como `UU` (unmerged):
- `objects/obj_controller/Create_0.gml`
- `objects/obj_controller/Step_0.gml`
- `objects/obj_controller/Alarm_5.gml`

En working tree no quedan marcadores, pero hay que `git add` para marcar la
resolucion; un commit fallara mientras sigan unmerged.

### 3.2 Archivos temporales en la raiz

- `fix_conflicts.py`
- `fix_alarm5.py`
- `fix_step0_v2.py`

No pertenecen al proyecto; eliminar o mover fuera del repo.

### 3.3 Instrucciones contradictorias sobre `.yy`

- `AGENTS.md`: "Don't try to create new `.yy` files".
- `docs/AGENTS.md`: "Always try to create new `.yy` files" (modificado en este
  working tree).

Unificar el criterio en un solo archivo.

### 3.4 Entregables ausentes

- G1-G3 del plan: `scr_actor_definition_format.gml`,
  `scr_actor_definition_examples.gml`, `scr_definition_validator.gml` no existen
  ni figuran en `ChapterMaster.yyp`.
- `M1_MIGRATION_GUIDE.md` no existe.
- `tools/m1_harness/` no existe (solo `tools/m0_harness/`).
- No hay `INFORME_M1F.md`; M1-F solo esta cubierto tangencialmente en M1-G.
- `INFORME_M1G.md` redefine el alcance como "New Game Seed" y no declara la
  desviacion respecto a G1-G3 del plan.

---

## 4. Observaciones por bloque

### 4.1 M1-C (Location IDs + Ownership)

- `location_ensure_planet_index` escribe `p_planet_index` y
  `PlanetData.save()` lo persiste, pero no lo consume ningun sistema y no tiene
  llamadores.
- `compat_adapter_project_system` (`scripts/scr_compat_ownership/scr_compat_ownership.gml:48-66`)
  solo escribe las claves presentes en el mapa de owner; nunca limpia
  `p_owner` de planetas ausentes. Hoy no hay flujo de "unown", pero es una
  asimetria.
- Legacy sigue escribiendo `p_owner` directo:
  `objects/obj_star/Alarm_0.gml` (world gen),
  `scripts/scr_PlanetData/scr_PlanetData.gml:256`,
  `scripts/scr_destroy_planet/scr_destroy_planet.gml:142`.
  No hay importacion de esos cambios al ownership registry; la autoridad del
  registro solo cubre lo que siembra/transfiere el sistema nuevo. Si un sistema
  ya tiene entrada en el registro, el sync de carga pisaria un cambio legacy
  sobre `p_owner`.
- Riesgo ya documentado en el informe M1-C: nombres de estrella duplicados
  lanzan en `location_ensure_system_id` durante el sync de seed/load.

### 4.2 M1-D (Adapter)

- Facciones 11-13 (`HERETICS`, `GENESTEALER`, `NECRONS`) no reciben actor compat
  en el seed (solo se siembran 2-10). `compat_adapter_get_disposition` cae al
  fallback legacy, pero `compat_adapter_set_disposition` lanzaria por actor
  faltante.
- `_compat_disposition_map_legacy_to_relation`
  (`scripts/scr_compat_disposition/scr_compat_disposition.gml:28-44`) resetea a
  0 todas las dimensiones y confidence no legacy (`trust`, `fear`, `respect`,
  `tension`). Cualquier escritura legacy de disposition borraria esas
  dimensiones si otro sistema las usa en el futuro. Deberia actualizar solo
  `opinion`, `affinity`, `hostility` y sus confidences.
- `relation_update` (`scripts/scr_relations/scr_relations.gml:98-120`) escribe
  siempre `legal_status`; si el campo no existia, lo deja en `""`. El derivador
  trata ausente, `""` y `"unrecognized"` igual. Convendria distinguir o
  validar.
- `scr_compat_fleets` es minimo y correcto. Falta el informe M1-F y su
  verificacion.

### 4.3 M1-E (Relations, Facts, Knowledge)

- Contrato solido: validacion loud, arrays con assign-back, `stance`
  rebuildable, knowledge aislado por observador.
- Inconsistencia de API: `fact_registry_create` devuelve String (ID) y
  `relation_create` devuelve Struct.
- `fact_registry_generate_id` (`scripts/scr_fact_registry/scr_fact_registry.gml:71-87`)
  accede a `_data.content` antes de la validacion; si falta `content`, el error
  sera de acceso a struct undefined en vez del mensaje de validacion.
- `territory_transfer` duplica la creacion de facts en vez de usar
  `fact_registry_create`; ese duplicado es el origen del bug de CoW en 2.4.

### 4.4 M1-F (Fleets)

- `actor_id` y `strategic_order` se inicializan en `obj_p_fleet` y
  `obj_en_fleet` Create; el serializado es automatico.
- Sin observaciones funcionales aparte de la ausencia de informe.

### 4.5 M1-G (Definitions + Integracion)

- `objects/obj_saveload/Create_0.gml:8` llama `political_save_write(0)` en
  Create. Efectos laterales: crea estado politico vacio via `ensure` si no
  existe y escribe un snapshot con turn 0 que luego se sobreescribe. En load
  funciona porque `scr_load` reemplaza `GameSave` completo, pero es fragil;
  convendria inicializar `Political` solo en `scr_save`.
- `Alarm_1.gml` (aprox. lineas 353-356) quito el gate
  `global.settings.autosave == true` y `Alarm_2.gml` reemplazo `scr_autosave()`
  por `new_game_seed_init`, que llama `scr_autosave()` siempre. Esta documentado
  como intencional en M1-G, pero cambia el baseline legacy (autosave inicial
  forzado aunque el ajuste este desactivado) y deja el arranque sin red de
  seguridad si el seed falla.
- Orden de carga correcto: estrellas (parte 2) antes que controller/politica
  (parte 3), y `political_load_validate_post_load` al final de la parte 4.
- No hay hook politico en Step ni en Alarm_5 (turn-end) pese a que el plan G4
  lo listaba.

---

## 5. Prioridades sugeridas

1. Resolver la convivencia legacy del adapter M1-D (enganchar call-sites o
   desactivar `sync_all` sobre arrays legacy) para que guardar/cargar no pierda
   diplomacia.
2. Corregir `faction_status` derivado (legal status/umbrales) y evitar pisar
   disposiciones random/ini en partida nueva.
3. Derivar el sistema hogar real en el seed.
4. Corregir copy-on-write en `territory_transfer` y reutilizar
   `fact_registry_*`.
5. Quitar o gatear el hook M0 de `Step_0`; limpiar `fix_*.py`; cerrar los
   conflictos de git.
6. Completar o replanificar G1-G3, guia de migracion, harness M1 y informe
   M1-F; unificar la regla de `.yy` en los AGENTS.

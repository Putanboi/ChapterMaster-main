# Guia de migracion M1

**Fecha:** 2026-12-17
**Alcance:** Migracion de saves legacy al estado politico schema v1 y convivencia con el adapter M1-D.
**Referencias:** `scripts/scr_political_migration/scr_political_migration.gml`, `scripts/scr_political_load/scr_political_load.gml`, `scripts/scr_political_save/scr_political_save.gml`, `scripts/scr_compat_adapter/scr_compat_adapter.gml`.

---

## 1. Versionado y punto de entrada

- La seccion persistida es `GameSave.Political` (`POLITICAL_SECTION_KEY`).
- La version actual del schema es `POLITICAL_SCHEMA_VERSION = 1`.
- Un save legacy es un `GameSave` sin `Political` o con `Political` vacio. En ese caso
  `political_load_from_game_save()` llama a `political_migrate_0_to_1()`.
- Si `Political` existe con `schema_version == 1`, se adopta una copia plana validada y se
  comprueban las referencias cruzadas.
- Si `Political` declara una version futura o una version inferior con datos, falla loud.
  No se intenta adivinar ni normalizar saves ambiguos.
- La migracion lee el `GameSave` legacy pero no lo muta. El estado migrado se valida antes
  de reemplazar `global.political_state`.

---

## 2. Clasificaciones

`political_migration_classifications()` define cuatro resultados:

| Clasificacion | Significado | Resultado |
|---|---|---|
| `MIGRABLE` | Save legacy con controller reconocible. | Migracion directa. |
| `TRANSFORMADO` | Save legacy revisado con campos explicitos. | Migracion y nota en `migration_history`. |
| `NO_SOPORTADO` | Forma legacy sin ruta revisada. | `throw` antes de modificar estado. |
| `EMPTY` | Sin controller ni estrellas politicas. | Estado v1 vacio con nota. |

La clasificacion se resuelve en este orden:

1. Argumento explicito `_classification` si se pasa a la carga.
2. `GameSave.meta.classification` si existe.
3. Deteccion por forma: controller presente -> `MIGRABLE`; sin estrellas -> `EMPTY`;
   estrellas sin controller -> fail loud.

---

## 3. Flujo de carga

`scr_load()` carga las estrellas en la parte 2 y el controller en la parte 3. En la parte 3:

1. Se restaura `obj_controller`.
2. `political_load_from_game_save(obj_saveload.GameSave)` adopta o migra el estado.
3. `political_validate_cross_references()` valida actores, relations, facts, knowledge y
   ownership.
4. `compat_adapter_init()` asegura el estado y proyecta ownership a `p_owner`.
5. En la parte 4 se ejecuta `political_load_validate_post_load()` sobre el estado final.

`compat_adapter_init()` no sobreescribe `disposition[]` ni `faction_status[]` legacy. Esas
proyecciones solo se ejecutan si se llama explicitamente a `compat_adapter_sync_all()`.

---

## 4. Mapeo legacy -> v1

### 4.1 Actores

- `player_chapter` se crea con `actor_type = "player_chapter"`, `faction_ref = 1` y
  `display_name` tomado de `global.chapter_name` o del controller legacy.
- Se crea un actor `compatibility_macro` por cada faccion `2..13` que tenga disposicion
  distinta de cero o territorio en las estrellas legacy.
- Los IDs de compatibilidad salen de `political_faction_actor_id()` (por ejemplo
  `compat_imperium`, `compat_orks`), nunca de concatenar el numero de faccion.
- `economy` se guarda como struct vacio; los datos economicos quedan para M2.

### 4.2 Relations

Para cada faccion con actor de compatibilidad se crea una relation dirigida
`player_chapter -> compat_*`:

| Campo relation | Origen legacy |
|---|---|
| `dimensions.opinion` | `controller.disposition[faction]` limitado a -100..100 |
| `dimensions.affinity` | `max(opinion, 0)` |
| `dimensions.hostility` | `max(-opinion, 0)` |
| `confidence.opinion/affinity/hostility` | 100 si habia disposition |
| Resto de dimensiones y confidences | 0 |
| `legal_status` | Mapeo de `controller.faction_status[faction]` |
| `stance` | Derivado con `political_relation_calculate_stance()` |

Mapeo de `faction_status` legacy a `legal_status`:

| Legacy | `legal_status` |
|---|---|
| `Allied` | `recognized` |
| `Neutral` | `neutral` |
| `War` | `hostile` |
| `Antagonism` u otro | `unrecognized` |

No se inventan relations inversas, facts, knowledge, conflictos, decisiones ni
obligaciones. El detalle queda en `migration_history[].notes`.

### 4.3 Ownership

- Cada estrella legacy genera una entrada en `global.political_state.ownership`.
- La clave del sistema es `system_id` si ya existe; si no, `system_<slug>` derivado del
  nombre con el mismo slug de `political_legacy_slug()`.
- Los planetas legacy se numeran `1..planets`; las claves del registro son indices
  0-based canonicos (`"0"`, `"1"`, ...).
- El owner de cada planeta se mapea desde `p_owner` a un actor; `0` significa sin owner.
- `system_owner_actor_id` usa `p_owner[1]` o, si falta, el owner del planeta 1.
- `planet_controller_actor_id` y `planet_occupant_actor_id` se inicializan como copia del
  owner; `contested` es `false` y los turnos de transferencia son `0`.

Nombres de estrella duplicados o referencias sin `system_id`/nombre valido hacen fallar la
migracion de forma loud, sin modificar el save original.

---

## 5. Convivencia con el adapter (Opcion B)

Mientras el gameplay legacy siga leyendo y escribiendo directamente
`obj_controller.disposition[]` y `obj_controller.faction_status[]`:

- El estado politico nuevo no pisa esos arrays al crear partida ni al cargar.
- `compat_adapter_init()` solo asegura el estado y proyecta ownership.
- `compat_adapter_get_disposition()` lee la relation player -> faccion si existe; si no,
  cae al valor legacy.
- `compat_adapter_set_disposition()` actualiza la relation y escribe la proyeccion legacy
  de forma explicita.
- `compat_adapter_sync_all()` es opt-in: sobreescribe `disposition[]` y `faction_status[]`
  con la proyeccion de relations. No debe llamarse en carga normal mientras el gameplay
  legacy mantenga la autoridad de escritura.
- El estado derivado de `faction_status` prioriza `legal_status` (`recognized` -> `Allied`,
  `hostile` -> `War`) y usa `stance` para `neutral`/`unrecognized`; con el baseline legacy
  reproduce `Allied`, `Neutral`, `Antagonism` y `War`. El sync opt-in sigue siendo explicito
  para no pisar cambios legacy en curso.

La migracion conserva `legal_status` para que un futuro sync pueda reproducir mejor el
baseline, pero no proyecta `faction_status` automaticamente.

---

## 6. Partida nueva y rollback

- La partida nueva no usa la migracion legacy: `new_game_seed_init()` construye un estado
  v1 nuevo a partir del baseline legacy y del sistema hogar real del world gen. Ver
  `INFORME_M1G.md`.
- Un save nuevo incluye `GameSave.Political`; un build anterior lo ignora porque no lo lee.
- Un save legacy sigue siendo jugable sin la capa politica porque el gameplay legacy no
  depende de `Political`.
- Antes de guardar, `scr_save()` llama a `political_save_write(turn)` en la parte 3; no se
  escribe estado politico en `obj_saveload/Create_0.gml`.

---

## 7. Verificacion

Herramienta estatica:

```powershell
python tools/m1_harness/validate_m1_static.py
```

Comprobaciones runtime obligatorias tras Clean + Rebuild:

1. Cargar un save legacy sin `GameSave.Political` y confirmar que la migracion no modifica
   el save original y que las referencias cruzadas pasan.
2. Confirmar que `disposition[]` y `faction_status[]` legacy conservan exactamente los
   valores del save cargado (no se revierten a los de relations).
3. Confirmar que `ownership` usa claves 0-based y que `p_owner` queda proyectado.
4. Guardar y volver a cargar; confirmar la persistencia de `legal_status`, actores,
   relations, facts, knowledge y ownership.
5. Confirmar que `political_load_validate_post_load()` no lanza errores.

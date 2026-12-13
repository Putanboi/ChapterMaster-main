# Runner Spec — Qué debe hacer el harness (M0)

> Esto NO lo hace un agente todavía. Es la especificación para cuando tú lo escribas (o se lo des a un agente después de la auditoría).

---

## Entradas
- `fixtures/` — saves legacy clasificados (JSON según `fixtures_schema.json`)
- `contracts/fixtures_schema.json` — validador de entrada
- `contracts/snapshots_schema.json` — validador de salida

## Comandos que debe tener

### 1. `validate_fixture(fixture_path)`
- Carga JSON
- Valida contra `fixtures_schema.json`
- OK / Error con path exacto

### 2. `migrate_fixture(fixture_path, output_path)`
- Carga fixture legacy
- Aplica migración según clasificación del `meta.classification`:
  - `MIGRABLE` → crea estado político vacío v1 + mapea campos según audit_writers.md
  - `TRANSFORMADO` → igual + documenta diferencias intencionales
  - `NO_SOPORTADO` → falla loud, **no toca el archivo original**
- Guarda estado político en `output_path` (formato snapshot)
- Valida contra `snapshots_schema.json`

### 3. `run_deterministic_test(fixture_path, turns)`
- Carga fixture → migra → corre `turns` ticks del juego (solo sistemas legacy)
- Captura snapshot al final
- Guarda en `snapshots/<fixture>_turn_<N>.json`

### 4. `compare_snapshots(snap1, snap2)`
- Compara campo por campo (orden determinista)
- OK / Diferencias con path exacto

### 5. `test_random_sequence(fixture_path)`
- Carga fixture → toma `random_get_seed()`
- Corre 100 ticks legacy
- Captura secuencia de `random_get_seed()` cada tick
- Compara con baseline guardado

## Salidas esperadas
```
tools/m0_harness/
├── audit_raw/           # JSONs de auditoría (ya los tiran los agentes)
├── audit_writers.md     # Tabla consolidada (tú haces cat + jq)
├── fixtures/            # Saves legacy clasificados (tú a mano)
├── snapshots/           # Snapshots canonicos (runner los genera)
├── runner.gml           # El harness (tú lo escribes en GML)
├── test_migration.gml   # Llama migrate_fixture en todos los fixtures
├── test_determinism.gml # Llama run_deterministic_test + compare
└── test_random.gml      # Llama test_random_sequence
```

## Criterios de aceptación M0 (del roadmap)

| Test | Qué verifica |
|------|--------------|
| `test_migration` | Todos los fixtures clasificados cargan por ruta explícita o fallan loud sin modificar original |
| `test_determinism` | 2 corridas = mismo snapshot canonico |
| `test_random` | Secuencia RNG legacy idéntica antes/después del harness |
| `audit_writers.md` | 0 escrituras políticas sin clasificar |
| Baselines | Números medidos: tick, save, load, migration, UI, memoria |

## Nota importante
El runner **no** implementa sistemas políticos nuevos. Solo:
- Carga legacy
- Migra a schema v1 (estado político vacío + mapeo básico)
- Corre ticks legacy
- Captura snapshots
- Valida determinismo

Los sistemas nuevos (actores, diplomacia, etc.) empiezan en **M1**.
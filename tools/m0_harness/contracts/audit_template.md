# Audit Template — Columnas obligatorias

Cada hallazgo = una fila con **exactamente** estas 6 columnas:

| Columna | Tipo | Valores permitidos | Qué significa |
|---------|------|-------------------|---------------|
| `archivo` | string | Ruta relativa desde raíz repo | `scripts/scr_dialogue/scr_dialogue.gml` |
| `linea` | integer | Número de línea | `234` |
| `variable` | string | Nombre exacto tal cual aparece | `disposition[other]` |
| `tipo` | string | `write` \| `read` \| `write_read` | Qué hace el código ahí |
| `categoria` | string | `disposition` \| `faction_status` \| `ownership` \| `loyalty` \| `random_event` \| `audience_effect` | Bucket de clasificación |
| `clasificacion` | string | `MIGRATE` \| `PRESERVE` \| `EXEMPT` \| `REPLACE_LATER` | Decisión final |

---

## Reglas de clasificación

| Clasificación | Cuándo usar | Qué implica |
|---------------|-------------|-------------|
| `MIGRATE` | El dato pasa al nuevo sistema vía adapter | Se mapea a actor/relación/obligación |
| `PRESERVE` | Sigue siendo legacy-only, no se toca | El adapter lo proyecta si hace falta |
| `EXEMPT` | Caso especial documentado, no se migra | Se sella y no se vuelve a tocar |
| `REPLACE_LATER` | Se quitará en hito futuro (M2, M3, M5...) | Se marca con hito objetivo |

---

## Ejemplos de filas válidas

| archivo | linea | variable | tipo | categoria | clasificacion |
|---------|-------|----------|------|-----------|---------------|
| scripts/scr_dialogue/scr_dialogue.gml | 234 | disposition[other] | write | disposition | MIGRATE |
| scripts/scr_dialogue/scr_dialogue.gml | 412 | faction_status[other] | read | faction_status | PRESERVE |
| objects/obj_controller/Step_0.gml | 87 | loyalty | write | loyalty | MIGRATE |
| objects/obj_controller/Step_0.gml | 89 | loyalty_hidden | write | loyalty | MIGRATE |
| scripts/scr_income/scr_income.gml | 156 | income_tribute | read | random_event | REPLACE_LATER |
| scripts/PlanetProblem/PlanetProblem.gml | 45 | p_owner | write_read | ownership | MIGRATE |

---

## Formato de salida del agente

**JSON array** (un objeto por hallazgo):

```json
[
  {
    "archivo": "scripts/scr_dialogue/scr_dialogue.gml",
    "linea": 234,
    "variable": "disposition[other]",
    "tipo": "write",
    "categoria": "disposition",
    "clasificacion": "MIGRATE"
  },
  {
    "archivo": "scripts/scr_dialogue/scr_dialogue.gml",
    "linea": 412,
    "variable": "faction_status[other]",
    "tipo": "read",
    "categoria": "faction_status",
    "clasificacion": "PRESERVE"
  }
]
```

**Guardar en:** `tools/m0_harness/audit_raw/<nombre_archivo>.json`

Ej: `tools/m0_harness/audit_raw/dialogue.json`
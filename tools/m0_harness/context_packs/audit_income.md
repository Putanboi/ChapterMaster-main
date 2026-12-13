# Context Pack: Auditoría scr_income.gml

## Archivo fuente
`scripts/scr_income/scr_income.gml`

## Qué buscar (regex exactos, case-insensitive)
```
disposition\[
faction_status\[
p_owner\s*=
loyalty\s*=
loyalty_hidden\s*=
income_tribute
income_trade
income_fleet
income_training
income_forge
income_agri
income_home
income_base
scr_random_event
```

## Instrucciones
1. Abre el archivo.
2. Busca **cada ocurrencia** de los patrones arriba.
3. Por cada ocurrencia, crea una fila en el JSON de salida.
4. **Solo** ese archivo. No busques en otros.
5. **No** interpretes, no propongas soluciones. Solo clasifica.

## Clasificación rápida
| Si ves... | Clasificación probable |
|-----------|------------------------|
| Lee `disposition` o `faction_status` para calcular income | `PRESERVE` (legacy read) |
| Escribe/calcula `income_tribute` basado en estado político | `REPLACE_LATER` (hito M5) |
| Cálculo de income_* que podría ser política | `REPLACE_LATER` (hito M5) |
| Caso raro | `EXEMPT` + nota |

## Formato de salida
JSON array en `tools/m0_harness/audit_raw/income.json`

Ver `../contracts/audit_template.md` para columnas exactas y ejemplo.
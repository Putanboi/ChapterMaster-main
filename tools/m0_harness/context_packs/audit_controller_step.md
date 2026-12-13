# Context Pack: Auditoría obj_controller Step_0.gml

## Archivo fuente
`objects/obj_controller/Step_0.gml`

## Qué buscar (regex exactos, case-insensitive)
```
disposition\[
faction_status\[
p_owner\s*=
loyalty\s*=
loyalty_hidden\s*=
income_base
income_home
income_forge
income_agri
income_training
income_fleet
income_trade
income_tribute
scr_random_event
randomize
random_set_seed
random_get_seed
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
| Escribe `loyalty` / `loyalty_hidden` | `MIGRATE` |
| Lee `disposition`/`faction_status` para lógica de turno | `PRESERVE` |
| Llama a `scr_random_event` o maneja eventos aleatorios | `REPLACE_LATER` (hito M2/M3) |
| Calcula income_* | `REPLACE_LATER` (hito M5) |
| Maneja RNG global (`random_*`) | `EXEMPT` (documentar: nuevo sistema usa RNG propio) |
| Caso raro | `EXEMPT` + nota |

## Formato de salida
JSON array en `tools/m0_harness/audit_raw/controller_step.json`

Ver `../contracts/audit_template.md` para columnas exactas y ejemplo.
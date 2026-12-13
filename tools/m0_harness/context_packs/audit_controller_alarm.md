# Context Pack: Auditoría obj_controller Alarm_5.gml

## Archivo fuente
`objects/obj_controller/Alarm_5.gml`

## Qué buscar (regex exactos, case-insensitive)
```
disposition\[
faction_status\[
p_owner\s*=
loyalty\s*=
loyalty_hidden\s*=
scr_random_event
randomize
random_set_seed
random_get_seed
scr_end_turn
turn
```

## Instrucciones
1. Abre el archivo.
2. Busca **cada ocurrencia** de los patrones arriba.
4. **Solo** ese archivo. No busques en otros.
5. **No** interpretes, no propongas soluciones. Solo clasifica.

## Clasificación rápida
| Si ves... | Clasificación probable |
|-----------|------------------------|
| Escribe `loyalty` / `loyalty_hidden` | `MIGRATE` |
| Lee `disposition`/`faction_status` para lógica de fin de turno | `PRESERVE` |
| Llama a `scr_random_event` | `REPLACE_LATER` (hito M2) |
| Maneja secuencia de fin de turno (fleets, stars, income) | `REPLACE_LATER` (hito M1/M3) |
| Maneja RNG global | `EXEMPT` (documentar: nuevo sistema usa RNG propio) |
| Caso raro | `EXEMPT` + nota |

## Formato de salida
JSON array en `tools/m0_harness/audit_raw/controller_alarm.json`

Ver `../contracts/audit_template.md` para columnas exactas y ejemplo.
# Context Pack: Auditoría PlanetProblem.gml

## Archivo fuente
`scripts/PlanetProblem/PlanetProblem.gml`

## Qué buscar (regex exactos, case-insensitive)
```
p_owner\s*=
p_owner_actor\s*=
disposition\[
faction_status\[
loyalty\s*=
loyalty_hidden\s*=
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
| Escribe/lee `p_owner` en planetas | `MIGRATE` (→ `p_owner_actor`) |
| Lee `disposition`/`faction_status` para lógica de problema | `PRESERVE` |
| Crea efecto político al resolver (cambia loyalty, relación) | `REPLACE_LATER` (hito M3) |
| Caso raro | `EXEMPT` + nota |

## Formato de salida
JSON array en `tools/m0_harness/audit_raw/planetproblem.json`

Ver `../contracts/audit_template.md` para columnas exactas y ejemplo.
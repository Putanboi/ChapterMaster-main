# Context Pack: Auditoría scr_trade.gml

## Archivo fuente
`scripts/scr_trade/scr_trade.gml`

## Qué buscar (regex exactos, case-insensitive)
```
disposition\[
faction_status\[
p_owner\s*=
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
| Lee `disposition` para requisitos de trade | `PRESERVE` |
| Modifica `disposition` o `faction_status` por trade | `MIGRATE` |
| Efecto político inmediato (cambia relación, da grievance) | `REPLACE_LATER` (hito M2) |
| Caso raro | `EXEMPT` + nota |

## Formato de salida
JSON array en `tools/m0_harness/audit_raw/trade.json`

Ver `../contracts/audit_template.md` para columnas exactas y ejemplo.
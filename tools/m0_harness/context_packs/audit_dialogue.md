# Context Pack: Auditoría scr_dialogue.gml

## Archivo fuente
`scripts/scr_dialogue/scr_dialogue.gml`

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
| `disposition[other] = ...` o `disposition[other] += ...` | `MIGRATE` |
| `faction_status[other] == ...` o lectura simple | `PRESERVE` |
| Efecto inmediato al elegir opción de diálogo (cambia loyalty, da dinero, declara guerra) | `REPLACE_LATER` (hito M2) |
| Caso raro que no encaja | `EXEMPT` + nota en `variable` |

## Formato de salida
JSON array en `tools/m0_harness/audit_raw/dialogue.json`

Ver `../contracts/audit_template.md` para columnas exactas y ejemplo.
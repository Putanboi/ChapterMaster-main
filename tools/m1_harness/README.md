# M1 Harness

Harness de verificacion de la capa politica M1.

## Estado del entorno

No hay `GameMaker`, `Igor` ni `gm-cli` en PATH en este entorno. Por eso el
harness se divide en:

- `validate_m1_static.py`: contrato estatico de assets, funciones, invariantes e
  higiene de archivos (ASCII puro, LF, sin tabs, salto de linea final).
- `runtime_smoke_checks.md`: comprobaciones unitarias y de integracion que deben
  ejecutarse en GameMaker tras Clean + Rebuild.

## Uso

```powershell
python tools/m1_harness/validate_m1_static.py
```

Salida esperada:

```text
M1 STATIC CONTRACT: PASS (<n> checks)
```

## Alcance

El script comprueba, entre otros puntos:

- Que todos los scripts M1 tengan `.gml`, `.yy` y exactamente una entrada en
  `ChapterMaster.yyp`.
- Que los entregables G1-G3 (`scr_actor_definition_format`,
  `scr_actor_definition_examples`, `scr_definition_validator`) existan.
- Que `compat_adapter_init()` no sobreescriba los arrays legacy de diplomacia.
- Que el seed resuelva el sistema hogar real, siembre todas las facciones y no
  use `system_terra`.
- Que `territory_transfer()` use `fact_registry_create()` y
  `fact_registry_destroy()`.
- Que `obj_saveload` no escriba Political en Create.
- Que el autosave inicial respete `global.settings.autosave`.
- Que `Alarm_5` ejecute el hook politico de fin de turno sin modificar el hook M0.
- Que la derivacion de `faction_status` respete `legal_status` y el baseline legacy.
- Que la guia de migracion, el informe M1-F y este harness existan.

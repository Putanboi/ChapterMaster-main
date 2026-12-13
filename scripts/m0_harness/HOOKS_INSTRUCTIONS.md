# Cómo conectar el M0 Runner en tu proyecto

## 1. Añadir el script al proyecto
El archivo `scripts/m0_harness/scr_m0_runner.gml` ya está creado. 
En GameMaker: **Scripts → Import** → selecciona `scr_m0_runner.gml`.

## 2. Hook en obj_controller Step_0 (Evento Step)

Abre `objects/obj_controller/Step_0.gml` y añade **al final, antes del `catch`**:

```gml
    // ========== M0 RUNNER HOOKS ==========
    // Trigger con tecla "<" (coma + shift)
    if (keyboard_check_pressed(vk_shift) && keyboard_check_pressed(ord(","))) {
        scr_m0_runner("save_principio", 10);
    }
    
    // Capturar snapshot al inicio de cada frame si M0 activo
    if (obj_controller.m0_mode) {
        scr_m0_capture_snapshot();
    }
```

> **Nota**: `ord(",")` detecta la tecla coma. Con `keyboard_check_pressed(vk_shift)` detectas Shift+"," = "<".

## 3. Hook en obj_controller Alarm_5 (Evento Alarm 5)

Abre `objects/obj_controller/Alarm_5.gml` y añade **al final, antes del `catch`**:

```gml
    // ========== M0 RUNNER: fin de turno ==========
    if (obj_controller.m0_mode) {
        scr_m0_check_turn_end();
    }
```

## 4. Probar

1. **Compila y ejecuta** el juego (F5)
2. En el mapa estratégico, pulsa **Shift + <** (Shift + coma)
3. Deberías ver en la consola Output:
   ```
   [M0] RUNNER INICIADO: save_principio | 10 turnos | Seed: 3649886921
   ```
4. El juego avanzará 10 turnos automáticamente (puedes ver el contador en la variable `obj_controller.m0_turns_remaining` en el debugger)
5. Al terminar verás:
   ```
   [M0] SIMULACIÓN COMPLETA: save_principio
   [M0] SNAPSHOTS GUARDADOS EN: tools/m0_harness/snapshots/save_principio_snapshots.json
   [M0] RNG RESTAURADO. Prueba completada.
   ```

## 5. Verificar resultados

```bash
# Ver snapshots generados
ls tools/m0_harness/snapshots/

# Ver contenido (debe ser JSON válido)
cat tools/m0_harness/snapshots/save_principio_snapshots.json | head -50
```

## 6. Correr los 4 fixtures (batch)

Para correr todos de golpe, añade temporalmente en Step_0:

```gml
// M0 BATCH MODE (quitar después)
if (keyboard_check_pressed(vk_shift) && keyboard_check_pressed(ord("."))) {
    var _fixtures = ["save_principio", "save_recien_empezado", "save_guerra_activa", "save_endgame"];
    scr_m0_runner_batch(_fixtures, 10);
}
```

Y añade esta función al final de `scr_m0_runner.gml`:

```gml
function scr_m0_runner_batch(_fixtures, _turns) {
    obj_controller.m0_batch_queue = _fixtures;
    obj_controller.m0_batch_turns = _turns;
    obj_controller.m0_batch_index = 0;
    scr_m0_runner(obj_controller.m0_batch_queue[0], _turns);
}

// Añadir al final de scr_m0_finish_run():
if (obj_controller.m0_batch_queue && obj_controller.m0_batch_index < array_length(obj_controller.m0_batch_queue) - 1) {
    obj_controller.m0_batch_index++;
    scr_m0_runner(obj_controller.m0_batch_queue[obj_controller.m0_batch_index], obj_controller.m0_batch_turns);
}
```

## Troubleshooting

| Problema | Solución |
|----------|----------|
| "Fixture no encontrado" | Verifica que `tools/m0_harness/fixtures/save_principio.json` existe |
| "Fixture inválido" | Ejecuta `python tools/m0_harness/fixtures/validate_final.py` |
| El juego se congela | El runner avanza turnos reales; 10 turnos = ~10-30 seg. Usa `_turns = 3` para test rápido |
| No aparecen logs `[M0]` | Verifica que `show_debug_message` no está filtrado en Output |
| Error en `json_parse` | El fixture debe ser JSON válido (sin BOM, sin trailing commas) |

## Archivos generados esperados

```
tools/m0_harness/snapshots/
├── save_principio_snapshots.json
├── save_recien_empezado_snapshots.json
├── save_guerra_activa_snapshots.json
└── save_endgame_snapshots.json
```

Cada uno contiene:
```json
{
  "fixture": "save_principio",
  "start_turn": 20,
  "end_turn": 30,
  "rng_sequence": [3649886921, 123456789, ...],
  "snapshots": [
    {"turn": 20, "rng_state": 3649886921, "legacy": {...}, "political_state": {...}},
    {"turn": 21, "rng_state": 123456789, "legacy": {...}, "political_state": {...}},
    ...
  ]
}
```
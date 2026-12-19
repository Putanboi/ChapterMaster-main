# M1 Runtime Smoke Checks

Ejecutar tras Clean + Rebuild en GameMaker.

## 1. Definiciones pre-gameplay (G1-G3)

```gml
show_debug_message("Examples valid: " + string(definition_validate_examples()));
var _npc = actor_definition_example_npc_chapter();
show_debug_message("NPC id: " + _npc.actor_id); // npc_chapter_crimson_fists
```

## 2. Nueva partida

Tras New Game, esperar al log del seed y comprobar:

```gml
var _state = political_state_get();
var _player = actor_registry_get("player_chapter");
show_debug_message("Actors: " + string(array_length(_state.actors))); // 13
show_debug_message("Relations: " + string(array_length(_state.relations))); // 24
show_debug_message("Home system: " + _player.home_system_id);

var _home_star = location_find_star_by_system_id(_player.home_system_id);
show_debug_message("Home star found: " + string(_home_star != noone));
show_debug_message("System owner: " + territory_system_owner_get(_player.home_system_id)); // player_chapter

with (_home_star) {
    for (var _p = 1; _p <= planets; _p++) {
        show_debug_message($"p_owner[{_p}] = {string(p_owner[_p])}");
    }
}

show_debug_message("Legacy Imperium status: " + obj_controller.faction_status[eFACTION.IMPERIUM]); // Allied
show_debug_message("Legacy Imperium disposition: " + string(obj_controller.disposition[eFACTION.IMPERIUM]));

political_state_validate(_state, "M1 runtime new game");
```

Con `global.settings.autosave` activado, confirmar que se crea el autosave
inicial. Con el ajuste desactivado, confirmar que el seed corre pero no se
fuerza ningun guardado.

## 3. Transferencia atomica

```gml
var _entry = territory_ownership_get("system_test");
territory_owner_set("system_test", "0", "player_chapter");
var _result = territory_transfer("system_test", "0", "compat_imperium", "capture");
show_debug_message("Transfer success: " + string(_result.success)); // 1
show_debug_message("Audit fact: " + string(fact_registry_get("fact_" + _result.operation_id) != undefined)); // 1
```

Repetir una transferencia sobre una estrella viva y verificar que `p_owner`
proyecta el nuevo owner y que el fact persiste tras guardar y cargar.

## 4. Save/load y migracion

1. Guardar y cargar mediante Load Game.
2. Confirmar que `disposition[]` y `faction_status[]` legacy conservan los
   valores de la partida (no se revierten a los de relations).
3. Cargar un save legacy sin `GameSave.Political` y confirmar que la migracion
   asigna `legal_status` segun el `faction_status` legacy y que ownership usa
   claves 0-based.
4. Confirmar `political_load_validate_post_load` sin errores.

## 5. Sync opt-in

`compat_adapter_sync_all()` solo debe invocarse de forma explicita en pruebas
controladas: sobreescribe `disposition[]` y `faction_status[]` con la proyeccion
de relations.

## 6. Fin de turno y baseline diplomatico

```gml
show_debug_message(compat_adapter_get_faction_status(eFACTION.IMPERIUM)); // Allied
show_debug_message(compat_adapter_get_faction_status(eFACTION.TAU)); // Antagonism
show_debug_message(compat_adapter_get_faction_status(eFACTION.ORK)); // War
show_debug_message(string(political_turn_end_hook())); // 1
political_state_validate(political_state_get(), "M1 turn-end smoke check");
```

Confirmar que un End Turn normal ejecuta el hook sin errores y que no cambia
`disposition[]`, `faction_status[]` ni `p_owner` fuera de las transferencias
politicas explicitas.

## 7. Smoke M2 de NPC Chapters

La compilacion VM puede verificarse por CLI (ajustar rutas locales si cambian):

```powershell
& 'C:\ProgramData\GameMakerStudio2-Beta\Cache\runtimes\runtime-2026.200.0.1157\bin\igor\windows\x64\Igor.exe' `
  --project='C:\Users\Putan\Documents\ChapterMaster-main\ChapterMaster.yyp' `
  --runtime=VM `
  --config=Default `
  --uf='C:\Users\Putan\AppData\Roaming\GameMakerStudio2-Beta\josemunivecr_5152420' `
  --rp='C:\ProgramData\GameMakerStudio2-Beta\Cache\runtimes\runtime-2026.200.0.1157' `
  --temp='C:\Users\Putan\AppData\Local\Temp\opencode\cm_build' `
  --cache='C:\Users\Putan\AppData\Local\Temp\opencode\cm_cache' `
  windows Compile
```

En GameMaker: Clean + Rebuild, iniciar New Game y, con la consola/evaluator abierta, ejecutar
solo la expresion (el evaluator no acepta sentencias `var`):

```gml
m2_npc_smoke_run()
```

Resultado esperado: `"M2 NPC SMOKE: PASS"`. El smoke respalda y restaura
`global.political_state`, incluso si falla. Cubre estado M1-only sin inyeccion de
colecciones, creacion/actualizacion/destruccion de Chapters, politica interna, autonomia derivada,
metas, agravios y escalada, sucesion, lealtad, ordenes de flota, turnos off-screen, persistencia
determinista y round-trip JSON completo con save/load.

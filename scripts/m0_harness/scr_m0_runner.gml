/// @function scr_m0_runner(_fixture_name, _turns)
/// @description M0 Test Runner - Carga fixture legacy, migra a schema v1, corre N turnos, captura snapshot
/// @param {string} _fixture_name  Nombre del fixture sin extensión (ej: "save_principio")
/// @param {real} _turns            Número de turnos a simular (default: 10)
/// @return {bool}  true si inició correctamente

function scr_m0_runner(_fixture_name, _turns = 10) {
    // ========== 1. VALIDAR ENTRADA ==========
    if (!is_string(_fixture_name) || _fixture_name == "") {
        show_debug_message("[M0] ERROR: fixture_name debe ser string no vacío");
        return false;
    }
    
    _turns = max(1, floor(_turns));
    
    // ========== 1. COPIAR FIXTURE AL SANDBOX ==========
    var _src_path = program_directory + "/tools/m0_harness/fixtures/" + _fixture_name + ".json";
    var _dst_path = working_directory + "/m0_fixtures/" + _fixture_name + ".json";
    
    // Crear directorio destino si no existe
    if (!directory_exists(working_directory + "/m0_fixtures")) {
        directory_create(working_directory + "/m0_fixtures");
    }
    
    // Copiar fixture al sandbox si no existe o es más viejo
    if (!file_exists(_dst_path) || file_get_modified_time(_src_path) > file_get_modified_time(_dst_path)) {
        if (!file_copy(_src_path, _dst_path, true)) {
            show_debug_message("[M0] ERROR: No se pudo copiar fixture al sandbox");
            return false;
        }
    }
    
    var _path = working_directory + "/m0_fixtures/" + _fixture_name + ".json";
    
    if (!file_exists(_path)) {
        show_debug_message("[M0] ERROR: Fixture no encontrado en sandbox: " + _path);
        return false;
    }
    
    var _content = file_text_read_all(_path);
    var _json = json_parse(_content);
    
    if (!_json || !_json.meta || !_json.meta.classification) {
        show_debug_message("[M0] ERROR: Fixture inválido (sin meta/classification)");
        return false;
    }
    
    // ========== 2. MIGRAR A SCHEMA V1 ==========
    var _political_state = _m0_migrate_fixture(_json);
    
    // ========== 3. CONFIGURAR RUNNER EN obj_controller ==========
    obj_controller.m0_active = true;
    obj_controller.m0_fixture_name = _fixture_name;
    obj_controller.m0_target_turn = turn + _turns;
    obj_controller.m0_political_state = _political_state;
    obj_controller.m0_snapshots = [];           // array de snapshots por turno
    obj_controller.m0_rng_baseline = [];        // secuencia RNG legacy
    obj_controller.m0_rng_index = 0;
    
    // Guardar seed original y resetear RNG al del fixture
    obj_controller.m0_original_seed = random_get_seed();
    random_set_seed(_json.random_state.seed);
    
    // Marcar modo M0 activo
    obj_controller.m0_mode = true;
    obj_controller.m0_current_fixture = _fixture_name;
    obj_controller.m0_turns_remaining = _turns;
    obj_controller.m0_start_turn = turn;
    
    show_debug_message("[M0] RUNNER INICIADO: " + _fixture_name + " | " + string(_turns) + " turnos | Seed: " + string(_json.random_state.seed));
    return true;
}

/// @function _m0_migrate_fixture(_json)
function _m0_migrate_fixture(_json) {
    var _class = _json.meta.classification;
    var _state = {
        schema_version: 1,
        fixture_name: _json.meta.save_name,
        turn: _json.controller.turn,
        actors: [],
        relations: [],
        facts: [],
        ownership: [],
        rng_state: _json.random_state.seed,
        migration_notes: []
    };
    
    switch (_class) {
        case "MIGRABLE":
            // Migración estándar: crear actores de compatibilidad + mapear ownership
            _state.actors = _m0_create_compat_actors(_json);
            _state.ownership = _m0_map_ownership(_json);
            _state.migration_notes = ["Migración estándar MIGRABLE"];
            break;
            
        case "TRANSFORMADO":
            _state.actors = _m0_create_compat_actors(_json);
            _state.ownership = _m0_map_ownership(_json);
            _state.migration_notes = ["Migración con diferencias documentadas: mid-game con guerra activa"];
            break;
            
        case "NO_SOPORTADO":
            _state.migration_notes = ["NO_SOPORTADO: late-game complejo, migración vacía intencional"];
            break;
    }
    
    return _state;
}

/// @function _m0_create_compat_actors(_json)
function _m0_create_compat_actors(_json) {
    var _actors = [];
    
    // Actor jugador (siempre)
    _actors[0] = {
        actor_id: "player_chapter",
        actor_type: "player_chapter",
        faction_ref: eFACTION.IMPERIUM,
        display_name: _json.controller.chapter_name,
        home_system_id: "system_" + string(_json.controller.chapter_name).to_lower(),
        status: "active",
        capabilities: {},
        economy: {},
        relations: {},
        memory_fact_ids: [],
        goals: []
    };
    
    // Actores de compatibilidad por macro-facción con disposition != 0
    var _factions = [
        { id: 1, ref: eFACTION.CHAOS, name: "Chaos" },
        { id: 2, ref: eFACTION.IMPERIUM, name: "Imperium" },
        { id: 3, ref: eFACTION.MECHANICUS, name: "Adeptus Mechanicus" },
        { id: 4, ref: eFACTION.INQUISITION, name: "Inquisition" },
        { id: 5, ref: eFACTION.ECCLESIARCHY, name: "Ecclesiarchy" },
        { id: 6, ref: eFACTION.ELDAR, name: "Eldar" },
        { id: 7, ref: eFACTION.ORK, name: "Orks" },
        { id: 8, ref: eFACTION.TAU, name: "Tau" },
        { id: 9, ref: eFACTION.TYRANIDS, name: "Tyranids" },
        { id: 10, ref: eFACTION.NECRONS, name: "Necrons" }
    ];
    
    var _disp = _json.controller.disposition;
    var _index = 1;
    for (var i = 0; i < array_length(_factions); i++) {
        var _f = _factions[i];
        var _disp_val = 0;
        if (is_array(_disp) && _f.id < array_length(_disp)) {
            _disp_val = _disp[_f.id];
        }
        
        // Solo crear si tiene disposition no-neutral o es facción principal
        if (_disp_val != 0 || _f.id <= 5) {
            _actors[_index] = {
                actor_id: "compat_" + string(_f.name).to_lower(),
                actor_type: "compatibility_macro",
                faction_ref: _f.ref,
                display_name: _f.name,
                status: "active",
                legacy_disposition: _disp_val,
                capabilities: {},
                economy: {},
                relations: {},
                memory_fact_ids: [],
                goals: []
            };
            _index++;
        }
    }
    
    return _actors;
}

/// @function _m0_map_ownership(_json)
function _m0_map_ownership(_json) {
    var _ownership = [];
    
    // Mapear stars/planets del fixture
    if (_json.stars && is_array(_json.stars)) {
        for (var i = 0; i < array_length(_json.stars); i++) {
            var _star = _json.stars[i];
            var _entry = {
                system_id: _star.system_id,
                system_name: _star.name,
                owner_actor_id: _star.p_owner_actor,
                controller_actor_id: _star.p_owner_actor,
                occupant_actor_id: _star.p_owner_actor,
                recognized_by: [],
                planets: []
            };
            
            if (_star.planets && is_array(_star.planets)) {
                for (var j = 0; j < array_length(_star.planets); j++) {
                    var _p = _star.planets[j];
                    _entry.planets[j] = {
                        planet_name: _p.name,
                        owner_actor_id: _p.p_owner_actor,
                        controller_actor_id: _p.p_owner_actor,
                        occupant_actor_id: _p.p_owner_actor
                    };
                }
            }
            _ownership[array_length(_ownership)] = _entry;
        }
    }
    
    return _ownership;
}

/// @function scr_m0_capture_snapshot()
/// Llamar al final de cada turno (en obj_controller Step o Alarm_5)
function scr_m0_capture_snapshot() {
    if (!obj_controller.m0_mode) return;
    
    var _snap = {
        turn: turn,
        rng_state: random_get_seed(),
        political_state: obj_controller.m0_political_state,
        // Campos legacy clave para comparar
        legacy: {
            turn: turn,
            loyalty: loyalty,
            loyalty_hidden: loyalty_hidden,
            disposition: disposition,
            faction_status: faction_status,
            income_base: income_base,
            income_home: income_home,
            income_forge: income_forge,
            income_agri: income_agri,
            income_training: income_training,
            income_fleet: income_fleet,
            income_trade: income_trade,
            income_tribute: income_tribute,
            requisition: requisition,
            gene_seed: gene_seed,
            gene_iou: gene_iou,
            chaos_rating: chaos_rating,
            penitent: penitent,
            penitent_current: penitent_current,
            blood_debt: blood_debt
        }
    };
    
    obj_controller.m0_snapshots[array_length(obj_controller.m0_snapshots)] = _snap;
    
    // Capturar RNG legacy sequence
    obj_controller.m0_rng_baseline[obj_controller.m0_rng_index] = random_get_seed();
    obj_controller.m0_rng_index++;
}

/// @function scr_m0_check_turn_end()
/// Llamar al final de Alarm_5 (después de procesar el turno)
function scr_m0_check_turn_end() {
    if (!obj_controller.m0_mode) return;
    
    obj_controller.m0_turns_remaining--;
    
    // Capturar snapshot este turno
    scr_m0_capture_snapshot();
    
    // Verificar si terminó la simulación
    if (obj_controller.m0_turns_remaining <= 0) {
        scr_m0_finish_run();
    }
}

/// @function scr_m0_finish_run()
function scr_m0_finish_run() {
    show_debug_message("[M0] SIMULACIÓN COMPLETA: " + obj_controller.m0_current_fixture);
    
    // 1. Guardar snapshots
    var _out_path = "tools/m0_harness/snapshots/" + obj_controller.m0_fixture_name + "_snapshots.json";
    var _out = {
        fixture: obj_controller.m0_current_fixture,
        start_turn: obj_controller.m0_start_turn,
        end_turn: turn,
        total_turns: obj_controller.m0_start_turn - turn + array_length(obj_controller.m0_snapshots),
        rng_sequence: obj_controller.m0_rng_baseline,
        snapshots: obj_controller.m0_snapshots
    };
    
    var _dir = "tools/m0_harness/snapshots";
    if (!directory_exists(_dir)) directory_create(_dir);
    
    var _json_out = json_stringify(obj_controller.m0_snapshots, true);
    var _file = file_text_open_write(_out_path);
    file_text_write_string(_file, _json_out);
    file_text_close(_file);
    
    // 2. Restaurar RNG original
    random_set_seed(obj_controller.m0_original_seed);
    
    // 3. Limpiar estado M0
    obj_controller.m0_mode = false;
    obj_controller.m0_active = false;
    
    show_debug_message("[M0] SNAPSHOTS GUARDADOS EN: " + _out_path);
    show_debug_message("[M0] RNG RESTAURADO. Prueba completada.");
}

/// ========== HOOK EN obj_controller ==========
/// En obj_controller Step_0 (al final, antes del catch):
/// if (keyboard_check_pressed(ord("L"))) { scr_m0_runner("save_principio", 3); }
///
/// ========== HOOK EN obj_controller Alarm_5 (al final, antes del catch):
/// if (obj_controller.m0_mode) { scr_m0_check_turn_end(); }
///
/// ========== HOOK EN obj_controller Step_0 (al inicio, para capturar snapshot):
/// if (obj_controller.m0_mode) { scr_m0_capture_snapshot(); }
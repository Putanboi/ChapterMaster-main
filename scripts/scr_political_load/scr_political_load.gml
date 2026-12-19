/// M1-A: political state loading, adoption, and post-load cross-reference validation.

/// @desc Returns true when a political section is absent or an empty placeholder.
/// @param {Any|Undefined} _section The Political section.
/// @returns {Bool}
function political_load_is_absent(_section) {
    if (is_undefined(_section)) {
        return true;
    }
    if (!is_struct(_section)) {
        return false;
    }
    return array_length(struct_get_names(_section)) == 0;
}

/// @desc Returns true when a political section carries any schema collection.
/// @param {Struct} _section The Political section.
/// @returns {Bool}
function political_load_section_has_data(_section) {
    var _fields = ["actors", "relations", "facts", "knowledge", "ownership", "npc_chapters", "npc_goals", "npc_grievances", "npc_fleet_orders", "npc_offscreen_log"];
    for (var i = 0; i < array_length(_fields); i++) {
        if (struct_exists(_section, _fields[i])) {
            return true;
        }
    }
    return false;
}

/// @desc Adopts a version-compatible political section or migrates a legacy save.
/// @param {Struct} _game_save The parsed GameSave struct.
/// @param {String|Undefined} _classification Optional reviewed classification hint.
/// @returns {Struct} The adopted runtime state.
function political_load_from_game_save(_game_save, _classification = undefined) {
    if (!is_struct(_game_save)) {
        throw $"[Political] Load expected a GameSave struct, got {typeof(_game_save)}";
    }

    var _section = undefined;
    if (struct_exists(_game_save, POLITICAL_SECTION_KEY)) {
        _section = _game_save[$ POLITICAL_SECTION_KEY];
    }

    var _state = undefined;
    if (political_load_is_absent(_section)) {
        _state = political_migrate_0_to_1(_game_save, _classification);
    } else {
        if (!is_struct(_section)) {
            throw $"[Political] Political section must be a struct, got {typeof(_section)}";
        }
        var _version = political_state_get_version(_section);
        if (_version > POLITICAL_SCHEMA_VERSION) {
            throw $"[Political] Save uses future schema version {_version}; this build supports {string(POLITICAL_SCHEMA_VERSION)}";
        }
        if (_version < 0) {
            throw $"[Political] Save uses invalid schema version {_version}";
        }
        if (_version == POLITICAL_SCHEMA_VERSION) {
            _state = political_state_clone_plain(_section, POLITICAL_SECTION_KEY);
            if (!struct_exists(_state, POLITICAL_SCHEMA_VERSION_KEY)) {
                _state[$ POLITICAL_SCHEMA_VERSION_KEY] = _version;
            }
            if (struct_exists(_state, POLITICAL_LEGACY_VERSION_KEY)) {
                variable_struct_remove(_state, POLITICAL_LEGACY_VERSION_KEY);
            }
        } else if (political_load_section_has_data(_section)) {
            throw "[Political] Political section has no supported schema version but contains data";
        } else {
            _state = political_migrate_0_to_1(_game_save, _classification);
        }
    }

    political_validate_cross_references(_state);
    political_state_sort(_state);
    global.political_state = _state;
    return _state;
}

/// @desc Returns true when an actor ID exists in the state.
/// @param {Struct} _actor_ids The actor ID lookup set.
/// @param {String} _actor_id The actor ID to test.
/// @param {String} _path Error context prefix.
/// @returns {Bool}
function political_validate_actor_reference(_actor_ids, _actor_id, _path) {
    if (!struct_exists(_actor_ids, _actor_id)) {
        throw $"[Political] {_path}: unknown actor '{_actor_id}'";
    }
    return true;
}

/// @desc Validates every cross-reference between actors, relations, facts, knowledge, and ownership.
/// @param {Struct} _state The political state.
/// @returns {Bool}
function political_validate_cross_references(_state) {
    political_state_validate(_state, "Political state (cross-reference)");

    var _actor_ids = {};
    for (var i = 0; i < array_length(_state.actors); i++) {
        _actor_ids[$ _state.actors[i].actor_id] = true;
    }

    for (var r = 0; r < array_length(_state.relations); r++) {
        var _relation = _state.relations[r];
        var _relation_path = $"Political state.relations[{r}]";
        political_validate_actor_reference(_actor_ids, _relation.from_actor_id, $"{_relation_path}.from_actor_id");
        political_validate_actor_reference(_actor_ids, _relation.to_actor_id, $"{_relation_path}.to_actor_id");
    }

    var _fact_ids = {};
    for (var f = 0; f < array_length(_state.facts); f++) {
        _fact_ids[$ _state.facts[f].fact_id] = true;
    }

    for (var a = 0; a < array_length(_state.actors); a++) {
        var _memory_ids = _state.actors[a].memory_fact_ids;
        for (var m = 0; m < array_length(_memory_ids); m++) {
            if (!struct_exists(_fact_ids, _memory_ids[m])) {
                throw $"[Political] Political state.actors[{a}].memory_fact_ids[{m}]: unknown fact '{_memory_ids[m]}'";
            }
        }
    }

    for (var k = 0; k < array_length(_state.knowledge); k++) {
        var _knowledge = _state.knowledge[k];
        var _knowledge_path = $"Political state.knowledge[{k}]";
        political_validate_actor_reference(_actor_ids, _knowledge.observer_id, $"{_knowledge_path}.observer_id");
        if (!struct_exists(_fact_ids, _knowledge.fact_id)) {
            throw $"[Political] {_knowledge_path}.fact_id: unknown fact '{_knowledge.fact_id}'";
        }
    }

    var _system_ids = struct_get_names(_state.ownership);
    for (var s = 0; s < array_length(_system_ids); s++) {
        var _system_id = _system_ids[s];
        var _ownership = _state.ownership[$ _system_id];
        var _ownership_path = $"Political state.ownership.{_system_id}";
        if (_ownership.system_owner_actor_id != "") {
            political_validate_actor_reference(_actor_ids, _ownership.system_owner_actor_id, $"{_ownership_path}.system_owner_actor_id");
        }
        political_validate_owner_map_references(_actor_ids, _ownership.planet_owner_actor_id, $"{_ownership_path}.planet_owner_actor_id");
        political_validate_owner_map_references(_actor_ids, _ownership.planet_controller_actor_id, $"{_ownership_path}.planet_controller_actor_id");
        political_validate_owner_map_references(_actor_ids, _ownership.planet_occupant_actor_id, $"{_ownership_path}.planet_occupant_actor_id");
        for (var n = 0; n < array_length(_ownership.recognized_by); n++) {
            political_validate_actor_reference(_actor_ids, _ownership.recognized_by[n], $"{_ownership_path}.recognized_by[{n}]");
        }
    }
    if (political_state_has_npc_data(_state)) {
        npc_state_validate_cross_references(_state);
    }
    return true;
}

/// @desc Validates actor references inside a planet-to-actor map.
/// @param {Struct} _actor_ids The actor ID lookup set.
/// @param {Struct} _owner_map The planet-to-actor map.
/// @param {String} _path Error context prefix.
/// @returns {Bool}
function political_validate_owner_map_references(_actor_ids, _owner_map, _path) {
    var _planet_keys = struct_get_names(_owner_map);
    for (var i = 0; i < array_length(_planet_keys); i++) {
        var _planet_key = _planet_keys[i];
        var _actor_id = _owner_map[$ _planet_key];
        if (_actor_id == "") {
            continue;
        }
        political_validate_actor_reference(_actor_ids, _actor_id, $"{_path}.{_planet_key}");
    }
    return true;
}

/// @desc Validates the loaded political state after all subsystems have loaded.
/// @returns {Bool}
function political_load_validate_post_load() {
    var _state = political_state_get();
    political_validate_cross_references(_state);
    var _system_count = array_length(struct_get_names(_state.ownership));
    LOGGER.info($"Political state validated: {array_length(_state.actors)} actors, {array_length(_state.relations)} relations, {_system_count} systems");
    return true;
}

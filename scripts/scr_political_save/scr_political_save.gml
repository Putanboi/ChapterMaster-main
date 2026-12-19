/// M1-A: political state serialization into GameSave.Political.
/// Saving always writes a validated plain-data snapshot in deterministic order.

/// @desc Compares two strings in ascending ordinal order.
/// @param {String} _a Left value.
/// @param {String} _b Right value.
/// @returns {Real}
function political_save_compare_strings(_a, _b) {
    if (_a < _b) {
        return -1;
    }
    if (_a > _b) {
        return 1;
    }
    return 0;
}

/// @desc Compares two numbers in ascending order.
/// @param {Real} _a Left value.
/// @param {Real} _b Right value.
/// @returns {Real}
function political_sort_numbers_ascending(_a, _b) {
    return _a - _b;
}

/// @desc Compares actor records by stable actor ID.
/// @param {Struct} _a Left actor.
/// @param {Struct} _b Right actor.
/// @returns {Real}
function political_save_compare_actors(_a, _b) {
    return political_save_compare_strings(_a.actor_id, _b.actor_id);
}

/// @desc Compares relation records by directed pair.
/// @param {Struct} _a Left relation.
/// @param {Struct} _b Right relation.
/// @returns {Real}
function political_save_compare_relations(_a, _b) {
    var _from = political_save_compare_strings(_a.from_actor_id, _b.from_actor_id);
    if (_from != 0) {
        return _from;
    }
    return political_save_compare_strings(_a.to_actor_id, _b.to_actor_id);
}

/// @desc Compares fact records by stable fact ID.
/// @param {Struct} _a Left fact.
/// @param {Struct} _b Right fact.
/// @returns {Real}
function political_save_compare_facts(_a, _b) {
    return political_save_compare_strings(_a.fact_id, _b.fact_id);
}

/// @desc Compares knowledge records by observer and fact.
/// @param {Struct} _a Left knowledge entry.
/// @param {Struct} _b Right knowledge entry.
/// @returns {Real}
function political_save_compare_knowledge(_a, _b) {
    var _observer = political_save_compare_strings(_a.observer_id, _b.observer_id);
    if (_observer != 0) {
        return _observer;
    }
    return political_save_compare_strings(_a.fact_id, _b.fact_id);
}

/// @desc Compares migration history entries by target version, source, turn, and class.
/// @param {Struct} _a Left migration entry.
/// @param {Struct} _b Right migration entry.
/// @returns {Real}
function political_save_compare_migrations(_a, _b) {
    var _version = _a.to_version - _b.to_version;
    if (_version != 0) {
        return _version;
    }
    var _source = political_save_compare_strings(_a.source, _b.source);
    if (_source != 0) {
        return _source;
    }
    var _turn = _a.turn - _b.turn;
    if (_turn != 0) {
        return _turn;
    }
    return political_save_compare_strings(_a.classification, _b.classification);
}

/// @desc Sorts an array and returns it, so callers never rely on copy-on-write aliasing.
/// @param {Array} _values The array to sort.
/// @param {Function} _comparator The comparator.
/// @returns {Array}
function political_save_sorted_array(_values, _comparator) {
    array_sort(_values, _comparator);
    return _values;
}

/// @desc Rebuilds the ownership struct with system IDs in ascending order.
/// @param {Struct} _ownership Ownership keyed by system ID.
/// @returns {Struct}
function political_save_sort_ownership(_ownership) {
    var _system_ids = struct_get_names(_ownership);
    _system_ids = political_save_sorted_array(_system_ids, political_save_compare_strings);
    var _sorted = {};
    for (var i = 0; i < array_length(_system_ids); i++) {
        _sorted[$ _system_ids[i]] = _ownership[$ _system_ids[i]];
    }
    return _sorted;
}

/// @desc Sorts every political collection into its canonical deterministic order.
/// @param {Struct} _state The political state to sort in place.
/// @returns {Struct}
function political_state_sort(_state) {
    _state.actors = political_save_sorted_array(_state.actors, political_save_compare_actors);
    _state.relations = political_save_sorted_array(_state.relations, political_save_compare_relations);
    _state.facts = political_save_sorted_array(_state.facts, political_save_compare_facts);
    _state.knowledge = political_save_sorted_array(_state.knowledge, political_save_compare_knowledge);
    _state.migration_history = political_save_sorted_array(_state.migration_history, political_save_compare_migrations);
    _state.ownership = political_save_sort_ownership(_state.ownership);
    if (political_state_has_npc_data(_state)) {
        npc_persistence_sort_state(_state);
    }
    return _state;
}

/// @desc Builds a validated, deterministically ordered plain-data save snapshot.
/// @param {Struct} _state The runtime political state.
/// @param {Real} _turn The turn stamped into the snapshot.
/// @returns {Struct}
function political_save_prepare(_state, _turn) {
    political_state_validate(_state, "Political state (save)");
    var _snapshot = political_state_clone_plain(_state, "Political");
    if (struct_exists(_snapshot, POLITICAL_LEGACY_VERSION_KEY)) {
        variable_struct_remove(_snapshot, POLITICAL_LEGACY_VERSION_KEY);
    }
    _snapshot[$ POLITICAL_SCHEMA_VERSION_KEY] = POLITICAL_SCHEMA_VERSION;
    _snapshot.saved_at_turn = _turn;
    political_state_sort(_snapshot);
    political_state_validate(_snapshot, "Political state (save snapshot)");
    return _snapshot;
}

/// @desc Writes the current political state into obj_saveload.GameSave.Political.
/// @param {Real|Undefined} _turn Optional turn override.
/// @returns {Struct} The serialized snapshot.
function political_save_write(_turn = undefined) {
    if (is_undefined(_turn)) {
        _turn = political_runtime_turn();
    }
    var _state = political_state_ensure(_turn);
    var _snapshot = political_save_prepare(_state, _turn);
    obj_saveload.GameSave.Political = _snapshot;
    return _snapshot;
}

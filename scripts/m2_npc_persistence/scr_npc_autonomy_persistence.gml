/// M2: deterministic persistence for goals, grievances, fleet orders, and off-screen logs.
/// Records are deep-cloned plain data and arrays are sorted by their stable IDs.

/// @desc Compares goal records by goal_id.
/// @param {Struct} _a Left goal.
/// @param {Struct} _b Right goal.
/// @returns {Real}
function npc_persistence_compare_goals(_a, _b) {
    return npc_query_compare_strings(_a.goal_id, _b.goal_id);
}

/// @desc Compares grievance records by grievance_id.
/// @param {Struct} _a Left grievance.
/// @param {Struct} _b Right grievance.
/// @returns {Real}
function npc_persistence_compare_grievances(_a, _b) {
    return npc_query_compare_strings(_a.grievance_id, _b.grievance_id);
}

/// @desc Compares fleet order records by order_id.
/// @param {Struct} _a Left order.
/// @param {Struct} _b Right order.
/// @returns {Real}
function npc_persistence_compare_fleet_orders(_a, _b) {
    return npc_query_compare_strings(_a.order_id, _b.order_id);
}

/// @desc Compares off-screen records by action_id.
/// @param {Struct} _a Left action.
/// @param {Struct} _b Right action.
/// @returns {Real}
function npc_persistence_compare_offscreen(_a, _b) {
    return npc_query_compare_strings(_a.action_id, _b.action_id);
}

/// @desc Compares leader history records by leader_id.
/// @param {Struct} _a Left leader.
/// @param {Struct} _b Right leader.
/// @returns {Real}
function npc_persistence_compare_leaders(_a, _b) {
    return npc_query_compare_strings(_a.leader_id, _b.leader_id);
}

/// @desc Compares loyalty causes by cause_id.
/// @param {Struct} _a Left cause.
/// @param {Struct} _b Right cause.
/// @returns {Real}
function npc_persistence_compare_causes(_a, _b) {
    return npc_query_compare_strings(_a.cause_id, _b.cause_id);
}

/// @desc Compares escalation records by escalation_id.
/// @param {Struct} _a Left escalation.
/// @param {Struct} _b Right escalation.
/// @returns {Real}
function npc_persistence_compare_escalations(_a, _b) {
    return npc_query_compare_strings(_a.escalation_id, _b.escalation_id);
}

/// @desc Sorts M2 autonomy collections in place by stable record ID.
/// @param {Struct} _state State or M2 payload containing the four arrays.
/// @returns {Struct}
function npc_autonomy_persistence_sort(_state) {
    _state.npc_goals = political_save_sorted_array(_state.npc_goals, npc_persistence_compare_goals);
    _state.npc_grievances = political_save_sorted_array(_state.npc_grievances, npc_persistence_compare_grievances);
    _state.npc_fleet_orders = political_save_sorted_array(_state.npc_fleet_orders, npc_persistence_compare_fleet_orders);
    _state.npc_offscreen_log = political_save_sorted_array(_state.npc_offscreen_log, npc_persistence_compare_offscreen);
    for (var i = 0; i < array_length(_state.npc_grievances); i++) {
        var _grievance = _state.npc_grievances[i];
        _grievance.escalations = political_save_sorted_array(_grievance.escalations, npc_persistence_compare_escalations);
    }
    return _state;
}

/// @desc Validates M2 autonomy collection shapes and unique record IDs.
/// @param {Struct} _state State or M2 payload containing the four arrays.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function npc_autonomy_persistence_validate(_state, _context = "M2 autonomy state") {
    if (!is_struct(_state)) {
        throw $"[NPC Persistence] {_context}: expected a struct";
    }
    var _fields = ["npc_goals", "npc_grievances", "npc_fleet_orders", "npc_offscreen_log"];
    for (var i = 0; i < array_length(_fields); i++) {
        var _field = _fields[i];
        if (!struct_exists(_state, _field) || !is_array(_state[$ _field])) {
            throw $"[NPC Persistence] {_context}.{_field}: expected an array";
        }
    }
    var _seen = {};
    for (var g = 0; g < array_length(_state.npc_goals); g++) {
        var _goal = _state.npc_goals[g];
        npc_goal_validate(_goal, $"{_context}.npc_goals[{g}]");
        if (struct_exists(_seen, _goal.goal_id)) {
            throw $"[NPC Persistence] {_context}: duplicate goal_id '{_goal.goal_id}'";
        }
        _seen[$ _goal.goal_id] = true;
    }
    _seen = {};
    for (var r = 0; r < array_length(_state.npc_grievances); r++) {
        var _grievance = _state.npc_grievances[r];
        npc_grievance_validate(_grievance, $"{_context}.npc_grievances[{r}]");
        if (struct_exists(_seen, _grievance.grievance_id)) {
            throw $"[NPC Persistence] {_context}: duplicate grievance_id '{_grievance.grievance_id}'";
        }
        _seen[$ _grievance.grievance_id] = true;
    }
    _seen = {};
    for (var o = 0; o < array_length(_state.npc_fleet_orders); o++) {
        var _order = _state.npc_fleet_orders[o];
        npc_fleet_order_validate(_order, $"{_context}.npc_fleet_orders[{o}]");
        if (struct_exists(_seen, _order.order_id)) {
            throw $"[NPC Persistence] {_context}: duplicate order_id '{_order.order_id}'";
        }
        _seen[$ _order.order_id] = true;
    }
    _seen = {};
    for (var a = 0; a < array_length(_state.npc_offscreen_log); a++) {
        var _action = _state.npc_offscreen_log[a];
        npc_offscreen_action_validate(_action, $"{_context}.npc_offscreen_log[{a}]");
        if (struct_exists(_seen, _action.action_id)) {
            throw $"[NPC Persistence] {_context}: duplicate action_id '{_action.action_id}'";
        }
        _seen[$ _action.action_id] = true;
    }
    return true;
}

/// @desc Serializes M2 autonomy collections into a detached deterministic payload.
/// @param {Struct|Undefined} _state Optional source state; defaults to the global state.
/// @returns {Struct}
function npc_autonomy_persistence_serialize(_state = undefined) {
    if (is_undefined(_state)) {
        _state = political_state_get();
    }
    var _fields = ["npc_goals", "npc_grievances", "npc_fleet_orders", "npc_offscreen_log"];
    var _payload = {};
    for (var i = 0; i < array_length(_fields); i++) {
        var _field = _fields[i];
        _payload[$ _field] = political_state_clone_plain(
            npc_chapter_collection_read(_field, _state),
            $"M2.{_field}"
        );
    }
    npc_autonomy_persistence_sort(_payload);
    npc_autonomy_persistence_validate(_payload, "M2 autonomy save");
    political_state_assert_plain_data(_payload, "M2 autonomy save");
    return _payload;
}

/// @desc Restores M2 autonomy collections into a political state.
/// Chapter profiles and M1 actors are restored separately by their own persistence APIs.
/// @param {Struct} _data Serialized autonomy collections or a full political state.
/// @param {Struct|Undefined} _state Optional destination; defaults to the global state.
/// @returns {Struct} The destination state.
function npc_autonomy_persistence_deserialize(_data, _state = undefined) {
    if (!is_struct(_data)) {
        throw $"[NPC Persistence] Autonomy load expected a struct, got {typeof(_data)}";
    }
    var _fields = ["npc_goals", "npc_grievances", "npc_fleet_orders", "npc_offscreen_log"];
    var _payload = {};
    for (var i = 0; i < array_length(_fields); i++) {
        var _field = _fields[i];
        if (!struct_exists(_data, _field) || !is_array(_data[$ _field])) {
            throw $"[NPC Persistence] Autonomy load missing array '{_field}'";
        }
        _payload[$ _field] = political_state_clone_plain(_data[$ _field], $"M2 load.{_field}");
    }
    npc_autonomy_persistence_sort(_payload);
    npc_autonomy_persistence_validate(_payload, "M2 autonomy load");
    political_state_assert_plain_data(_payload, "M2 autonomy load");
    if (is_undefined(_state)) {
        _state = political_state_ensure();
    } else if (!is_struct(_state)) {
        throw $"[NPC Persistence] Autonomy load destination must be a struct, got {typeof(_state)}";
    }
    for (var i = 0; i < array_length(_fields); i++) {
        var _field = _fields[i];
        _state[$ _field] = _payload[$ _field];
    }
    return _state;
}

/// M2: deterministic off-screen Chapter behavior and audit records.
/// Off-screen actions record political choices; they do not implement an economy.

/// @desc Returns the supported off-screen action labels.
/// @returns {Array<String>}
function npc_offscreen_action_types() {
    static _types = [
        "pursue_goal",
        "autonomy_deliberation",
        "internal_consolidation",
        "grievance_review",
        "readiness",
        "custom",
    ];
    return _types;
}

/// @desc Validates one off-screen audit record.
/// @param {Struct} _action The off-screen action.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function npc_offscreen_action_validate(_action, _context = "NPC Offscreen Action") {
    if (!is_struct(_action)) {
        throw $"[NPC Offscreen] {_context}: expected a struct, got {typeof(_action)}";
    }
    var _strings = [
        "action_id",
        "actor_id",
        "action_type",
        "summary",
        "reason",
        "goal_id",
        "target_actor_id",
        "target_system_id",
    ];
    for (var i = 0; i < array_length(_strings); i++) {
        var _field = _strings[i];
        if (!struct_exists(_action, _field) || !is_string(_action[$ _field])) {
            throw $"[NPC Offscreen] {_context}.{_field}: expected a string";
        }
    }
    if (_action.action_id == "" || _action.actor_id == "" || _action.action_type == "") {
        throw $"[NPC Offscreen] {_context}: action_id, actor_id, and action_type must be non-empty";
    }
    if (!array_contains(npc_offscreen_action_types(), _action.action_type)) {
        throw $"[NPC Offscreen] {_context}.action_type: invalid action '{_action.action_type}'";
    }
    if (!struct_exists(_action, "turn") || !is_real(_action.turn)) {
        throw $"[NPC Offscreen] {_context}.turn: expected a real";
    }
    if (!struct_exists(_action, "details") || !is_struct(_action.details)) {
        throw $"[NPC Offscreen] {_context}.details: expected a struct";
    }
    return true;
}

/// @desc Finds an off-screen action index by ID.
/// @param {String} _action_id The action ID.
/// @returns {Real} Index, or -1 when absent.
function npc_offscreen_find_index(_action_id) {
    var _log = npc_chapter_collection_read("npc_offscreen_log");
    for (var i = 0; i < array_length(_log); i++) {
        if (_log[i].action_id == _action_id) {
            return i;
        }
    }
    return -1;
}

/// @desc Returns a detached off-screen action by ID.
/// @param {String} _action_id The action ID.
/// @returns {Struct|Undefined}
function npc_offscreen_get(_action_id) {
    var _index = npc_offscreen_find_index(_action_id);
    if (_index < 0) {
        return undefined;
    }
    return political_state_clone_plain(
        npc_chapter_collection_read("npc_offscreen_log")[_index],
        $"NPC Offscreen '{_action_id}' query"
    );
}

/// @desc Records one off-screen action in both the global log and Chapter profile.
/// @param {String} _actor_id The acting Chapter actor ID.
/// @param {Struct} _data Action fields: action_type, summary, reason, goal_id, targets, details, turn.
/// @returns {String} The new action ID.
function npc_offscreen_record(_actor_id, _data) {
    if (!npc_chapter_registry_exists(_actor_id)) {
        throw $"[NPC Offscreen] Unknown NPC Chapter '{_actor_id}'";
    }
    if (!is_struct(_data)) {
        throw $"[NPC Offscreen] Record expected a struct, got {typeof(_data)}";
    }
    var _action_type = struct_exists(_data, "action_type") ? _data.action_type : "custom";
    if (!is_string(_action_type) || !array_contains(npc_offscreen_action_types(), _action_type)) {
        throw $"[NPC Offscreen] Invalid action_type '{_action_type}'";
    }
    var _turn = struct_exists(_data, "turn") ? _data.turn : political_runtime_turn();
    if (!is_real(_turn)) {
        throw "[NPC Offscreen] turn must be a real";
    }
    var _action_id = struct_exists(_data, "action_id") ? _data.action_id : "";
    if (!is_string(_action_id)) {
        throw "[NPC Offscreen] action_id must be a string";
    }
    if (_action_id == "") {
        var _base = $"offscreen_{_actor_id}_{_turn}";
        _action_id = _base;
        var _suffix = 2;
        while (!is_undefined(npc_offscreen_get(_action_id))) {
            _action_id = _base + "_" + string(_suffix);
            _suffix++;
        }
    } else if (!is_undefined(npc_offscreen_get(_action_id))) {
        throw $"[NPC Offscreen] Duplicate action_id '{_action_id}'";
    }
    var _string_fields = ["summary", "reason", "goal_id", "target_actor_id", "target_system_id"];
    var _values = {};
    for (var i = 0; i < array_length(_string_fields); i++) {
        var _field = _string_fields[i];
        var _value = struct_exists(_data, _field) ? _data[$ _field] : "";
        if (!is_string(_value)) {
            throw $"[NPC Offscreen] {_field} must be a string";
        }
        _values[$ _field] = _value;
    }
    if (_values.target_actor_id != "" && !actor_registry_exists(_values.target_actor_id)) {
        throw $"[NPC Offscreen] Unknown target actor '{_values.target_actor_id}'";
    }
    if (_values.goal_id != "") {
        var _goal = npc_goal_get(_values.goal_id);
        if (is_undefined(_goal) || _goal.actor_id != _actor_id) {
            throw $"[NPC Offscreen] Unknown or foreign goal '{_values.goal_id}'";
        }
    }
    var _details = struct_exists(_data, "details") ? _data.details : {};
    if (!is_struct(_details)) {
        throw "[NPC Offscreen] details must be a struct";
    }
    var _action = {
        action_id: _action_id,
        actor_id: _actor_id,
        action_type: _action_type,
        turn: _turn,
        summary: _values.summary,
        reason: _values.reason,
        goal_id: _values.goal_id,
        target_actor_id: _values.target_actor_id,
        target_system_id: _values.target_system_id,
        details: political_state_clone_plain(_details, "NPC Offscreen details"),
    };
    npc_offscreen_action_validate(_action, "NPC Offscreen record");
    var _chapter = npc_chapter_registry_get(_actor_id);
    npc_chapter_registry_assert_mutable(_actor_id, "Offscreen record");
    var _chapter_candidate = political_state_clone_plain(_chapter, "NPC Offscreen record Chapter candidate");
    array_push(_chapter_candidate.offscreen_actions, _action);
    _chapter_candidate.updated_turn = _turn;
    npc_chapter_definition_validate(_chapter_candidate, $"NPC Chapter '{_actor_id}' offscreen record");
    var _action_log_record = political_state_clone_plain(_action, "NPC Offscreen log record");
    array_push(npc_chapter_state_ensure().npc_offscreen_log, _action_log_record);
    npc_chapter_registry_commit(_chapter_candidate);
    return _action_id;
}

/// @desc Returns off-screen action IDs for a Chapter in deterministic order.
/// @param {String} _actor_id The Chapter actor ID.
/// @param {Real|Undefined} _turn Optional exact turn filter.
/// @returns {Array<String>}
function npc_offscreen_list(_actor_id, _turn = undefined) {
    var _log = npc_chapter_collection_read("npc_offscreen_log");
    var _ids = [];
    for (var i = 0; i < array_length(_log); i++) {
        var _action = _log[i];
        if (_action.actor_id != _actor_id) {
            continue;
        }
        if (!is_undefined(_turn) && _action.turn != _turn) {
            continue;
        }
        array_push(_ids, _action.action_id);
    }
    array_sort(_ids, npc_query_compare_strings);
    return _ids;
}

/// @desc Chooses the deterministic off-screen action for one Chapter.
/// @param {String} _actor_id The Chapter actor ID.
/// @param {Real} _turn The current turn.
/// @returns {Struct} Action data accepted by npc_offscreen_record().
function npc_offscreen_choose_action(_actor_id, _turn) {
    var _chapter = npc_chapter_registry_get(_actor_id);
    if (is_undefined(_chapter)) {
        throw $"[NPC Offscreen] Unknown NPC Chapter '{_actor_id}'";
    }
    if (_chapter.status != POLITICAL_STATUS_ACTIVE) {
        throw $"[NPC Offscreen] Chapter '{_actor_id}' is not active";
    }
    var _goal = npc_goal_select(_actor_id, _turn);
    if (!is_undefined(_goal)) {
        return {
            action_type: "pursue_goal",
            summary: $"Advanced goal '{_goal.goal_type}'",
            reason: _goal.reason,
            goal_id: _goal.goal_id,
            target_actor_id: _goal.target_actor_id,
            target_system_id: _goal.target_system_id,
            details: { progress_before: _goal.progress, priority: _goal.priority },
        };
    }
    if (_chapter.autonomy.secession_risk >= 70) {
        return {
            action_type: "autonomy_deliberation",
            summary: "Debated the Chapter's Imperial obligations",
            reason: "Derived secession risk reached the deliberation threshold",
            details: { secession_risk: _chapter.autonomy.secession_risk },
        };
    }
    if (_chapter.internal_politics.cohesion < 50) {
        return {
            action_type: "internal_consolidation",
            summary: "Reconciled divided internal factions",
            reason: "Cohesion is below 50",
            details: { cohesion_before: _chapter.internal_politics.cohesion },
        };
    }
    if (array_length(npc_grievance_list(_actor_id, true)) > 0) {
        return {
            action_type: "grievance_review",
            summary: "Reviewed unresolved grievances",
            reason: "Unresolved grievances remain active",
            details: { active_grievances: array_length(npc_grievance_list(_actor_id, true)) },
        };
    }
    return {
        action_type: "readiness",
        summary: "Maintained Chapter readiness",
        reason: "No higher-priority off-screen goal or political pressure",
        details: {},
    };
}

/// @desc Advances all active NPC Chapters by one off-screen turn.
/// Processing order and choices are deterministic. Fleet execution remains deferred to M4+.
/// @param {Real|Undefined} _turn Optional turn override.
/// @returns {Array<String>} IDs of the newly recorded off-screen actions.
function npc_offscreen_turn(_turn = undefined) {
    var _current_turn = is_undefined(_turn) ? political_runtime_turn() : _turn;
    if (!is_real(_current_turn)) {
        throw "[NPC Offscreen] _turn must be a real";
    }
    var _actor_ids = npc_chapter_query_list();
    var _action_ids = [];
    for (var i = 0; i < array_length(_actor_ids); i++) {
        var _actor_id = _actor_ids[i];
        var _chapter = npc_chapter_registry_get(_actor_id);
        if (_chapter.status != POLITICAL_STATUS_ACTIVE) {
            continue;
        }
        npc_leader_update_tenure(_actor_id, _current_turn);
        npc_loyalty_decay_causes(_actor_id, 1);
        npc_grievance_check_escalations(_actor_id, _current_turn);
        npc_autonomy_calculate(_actor_id);
        var _action = npc_offscreen_choose_action(_actor_id, _current_turn);
        _action.turn = _current_turn;
        if (_action.action_type == "pursue_goal") {
            npc_goal_progress(_action.goal_id, 5);
            _action.details.progress_after = npc_goal_get(_action.goal_id).progress;
        } else if (_action.action_type == "internal_consolidation") {
            var _consolidation_cohesion = npc_chapter_registry_get(_actor_id).internal_politics.cohesion;
            npc_internal_politics_update(_actor_id, { cohesion: min(100, _consolidation_cohesion + 2) });
            _action.details.cohesion_after = npc_chapter_registry_get(_actor_id).internal_politics.cohesion;
        }
        var _action_id = npc_offscreen_record(_actor_id, _action);
        array_push(_action_ids, _action_id);
    }
    return _action_ids;
}

/// M2: persistent NPC Chapter goals stored as object arrays.
/// Goal IDs are stable strings; no composite map keys are used.

/// @desc Returns valid goal lifecycle statuses.
/// @returns {Array<String>}
function npc_goal_statuses() {
    static _statuses = [
        POLITICAL_STATUS_ACTIVE,
        POLITICAL_STATUS_INACTIVE,
        POLITICAL_STATUS_DESTROYED,
        POLITICAL_STATUS_SUCCEEDED,
    ];
    return _statuses;
}

/// @desc Validates one normalized goal record.
/// @param {Struct} _goal The goal record.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function npc_goal_validate(_goal, _context = "NPC Goal") {
    if (!is_struct(_goal)) {
        throw $"[NPC Goal] {_context}: expected a struct, got {typeof(_goal)}";
    }
    var _strings = [
        "goal_id",
        "actor_id",
        "goal_type",
        "target_actor_id",
        "target_system_id",
        "status",
        "reason",
        "notes",
        "outcome",
    ];
    for (var i = 0; i < array_length(_strings); i++) {
        var _field = _strings[i];
        if (!struct_exists(_goal, _field) || !is_string(_goal[$ _field])) {
            throw $"[NPC Goal] {_context}.{_field}: expected a string";
        }
    }
    if (_goal.goal_id == "" || _goal.actor_id == "" || _goal.goal_type == "") {
        throw $"[NPC Goal] {_context}: goal_id, actor_id, and goal_type must be non-empty";
    }
    if (!array_contains(npc_goal_statuses(), _goal.status)) {
        throw $"[NPC Goal] {_context}.status: invalid goal status '{_goal.status}'";
    }
    var _numbers = ["priority", "progress", "deadline_turn", "created_turn", "updated_turn", "completed_turn"];
    for (var n = 0; n < array_length(_numbers); n++) {
        var _field = _numbers[n];
        if (!struct_exists(_goal, _field) || !is_real(_goal[$ _field])) {
            throw $"[NPC Goal] {_context}.{_field}: expected a real";
        }
    }
    if (_goal.priority < 0 || _goal.priority > 100) {
        throw $"[NPC Goal] {_context}.priority: expected a real in 0..100";
    }
    if (_goal.progress < 0 || _goal.progress > 100) {
        throw $"[NPC Goal] {_context}.progress: expected a real in 0..100";
    }
    if (!struct_exists(_goal, "completed") || !is_bool(_goal.completed)) {
        throw $"[NPC Goal] {_context}.completed: expected a bool";
    }
    if (_goal.completed != (_goal.status == POLITICAL_STATUS_SUCCEEDED)) {
        throw $"[NPC Goal] {_context}.completed: must match the succeeded status";
    }
    if (!struct_exists(_goal, "actions") || !is_array(_goal.actions)) {
        throw $"[NPC Goal] {_context}.actions: expected an array of strings";
    }
    for (var a = 0; a < array_length(_goal.actions); a++) {
        if (!is_string(_goal.actions[a])) {
            throw $"[NPC Goal] {_context}.actions[{a}]: expected a string";
        }
    }
    return true;
}

/// @desc Finds the array index of a goal ID, or -1 when absent.
/// @param {String} _goal_id The goal ID.
/// @returns {Real}
function npc_goal_find_index(_goal_id) {
    var _goals = npc_chapter_collection_read("npc_goals");
    for (var i = 0; i < array_length(_goals); i++) {
        if (_goals[i].goal_id == _goal_id) {
            return i;
        }
    }
    return -1;
}

/// @desc Returns a detached goal record by ID.
/// @param {String} _goal_id The goal ID.
/// @returns {Struct|Undefined}
function npc_goal_get(_goal_id) {
    var _index = npc_goal_find_index(_goal_id);
    if (_index < 0) {
        return undefined;
    }
    return political_state_clone_plain(
        npc_chapter_collection_read("npc_goals")[_index],
        $"NPC Goal '{_goal_id}' query"
    );
}

/// @desc Returns true when a goal exists.
/// @param {String} _goal_id The goal ID.
/// @returns {Bool}
function npc_goal_exists(_goal_id) {
    return npc_goal_find_index(_goal_id) >= 0;
}

/// @desc Commits a validated goal and its validated Chapter profile.
/// @param {Struct} _goal The validated goal candidate.
/// @param {Struct} _chapter The validated Chapter candidate.
/// @param {Real} _index Existing goal index.
/// @returns {Struct} The committed goal.
function npc_goal_store(_goal, _chapter, _index) {
    var _state = npc_chapter_state_ensure();
    _state.npc_goals[@ _index] = _goal;
    npc_chapter_registry_commit(_chapter);
    return _goal;
}

/// @desc Generates a unique goal ID for an actor and goal type.
/// @param {String} _actor_id The owning actor ID.
/// @param {String} _goal_type The goal type.
/// @returns {String}
function npc_goal_generate_id(_actor_id, _goal_type) {
    var _base = $"goal_{_actor_id}_{_goal_type}";
    var _candidate = _base;
    var _suffix = 2;
    while (npc_goal_exists(_candidate)) {
        _candidate = _base + "_" + string(_suffix);
        _suffix++;
    }
    return _candidate;
}

/// @desc Creates a persistent goal for an NPC Chapter.
/// Accepts npc_goal_create(_actor_id, _data) or
/// npc_goal_create(_actor_id, _goal_type, _priority, _target_actor_id, _deadline_turn, _reason).
/// @param {String} _actor_id The owning Chapter actor ID.
/// @param {Struct|String} _data_or_type Goal payload or goal type string.
/// @param {Real|Undefined} _priority Optional priority for flat calls.
/// @param {String|Undefined} _target_actor_id Optional target actor for flat calls.
/// @param {Real|Undefined} _deadline_turn Optional deadline turn for flat calls.
/// @param {String|Undefined} _reason Optional reason for flat calls.
/// @returns {String} The new goal ID.
function npc_goal_create(_actor_id, _data_or_type, _priority = undefined, _target_actor_id = undefined, _deadline_turn = undefined, _reason = undefined) {
    if (!npc_chapter_registry_exists(_actor_id)) {
        throw $"[NPC Goal] Unknown NPC Chapter '{_actor_id}'";
    }
    npc_chapter_registry_assert_mutable(_actor_id, "Goal create");
    var _data = undefined;
    if (is_struct(_data_or_type)) {
        _data = political_state_clone_plain(_data_or_type, "NPC Goal create payload");
    } else if (is_string(_data_or_type) && _data_or_type != "") {
        _data = { goal_type: _data_or_type };
        if (!is_undefined(_priority)) {
            _data.priority = _priority;
        }
        if (!is_undefined(_target_actor_id)) {
            _data.target_actor_id = _target_actor_id;
        }
        if (!is_undefined(_deadline_turn)) {
            _data.deadline_turn = _deadline_turn;
        }
        if (!is_undefined(_reason)) {
            _data.reason = _reason;
        }
    } else {
        throw $"[NPC Goal] Create expected a payload struct or goal type string, got {typeof(_data_or_type)}";
    }
    if (!struct_exists(_data, "goal_type")) {
        if (struct_exists(_data, "type")) {
            _data.goal_type = _data.type;
        } else {
            throw "[NPC Goal] Create requires goal_type";
        }
    }
    if (!is_string(_data.goal_type) || _data.goal_type == "") {
        throw "[NPC Goal] goal_type must be a non-empty string";
    }
    var _turn = political_runtime_turn();
    var _priority_value = 50;
    if (struct_exists(_data, "priority")) {
        _priority_value = _data.priority;
    } else if (struct_exists(_data, "urgency")) {
        _priority_value = _data.urgency;
    }
    if (!is_real(_priority_value) || _priority_value < 0 || _priority_value > 100) {
        throw "[NPC Goal] priority must be a real in 0..100";
    }
    var _progress = struct_exists(_data, "progress") ? _data.progress : 0;
    if (!is_real(_progress) || _progress < 0 || _progress > 100) {
        throw "[NPC Goal] progress must be a real in 0..100";
    }
    var _target_actor_value = struct_exists(_data, "target_actor_id") ? _data.target_actor_id : "";
    if (!is_string(_target_actor_value)) {
        throw "[NPC Goal] target_actor_id must be a string";
    }
    if (_target_actor_value != "" && !actor_registry_exists(_target_actor_value)) {
        throw $"[NPC Goal] Unknown target actor '{_target_actor_value}'";
    }
    var _target_system_id = struct_exists(_data, "target_system_id") ? _data.target_system_id : "";
    if (!is_string(_target_system_id)) {
        throw "[NPC Goal] target_system_id must be a string";
    }
    var _deadline_value = struct_exists(_data, "deadline_turn") ? _data.deadline_turn : -1;
    if (!is_real(_deadline_value)) {
        throw "[NPC Goal] deadline_turn must be a real";
    }
    var _reason_value = struct_exists(_data, "reason") ? _data.reason : "";
    if (!is_string(_reason_value)) {
        throw "[NPC Goal] reason must be a string";
    }
    var _notes = struct_exists(_data, "notes") ? _data.notes : "";
    if (!is_string(_notes)) {
        throw "[NPC Goal] notes must be a string";
    }
    var _actions = [];
    if (struct_exists(_data, "actions")) {
        if (!is_array(_data.actions)) {
            throw "[NPC Goal] actions must be an array of strings";
        }
        for (var i = 0; i < array_length(_data.actions); i++) {
            if (!is_string(_data.actions[i])) {
                throw "[NPC Goal] actions must contain only strings";
            }
            array_push(_actions, _data.actions[i]);
        }
    }
    var _goal_id = "";
    if (struct_exists(_data, "goal_id")) {
        _goal_id = _data.goal_id;
        if (!is_string(_goal_id) || _goal_id == "") {
            throw "[NPC Goal] goal_id must be a non-empty string";
        }
        if (npc_goal_exists(_goal_id)) {
            throw $"[NPC Goal] Duplicate goal_id '{_goal_id}'";
        }
    } else {
        _goal_id = npc_goal_generate_id(_actor_id, _data.goal_type);
    }
    var _status = struct_exists(_data, "status") ? _data.status : POLITICAL_STATUS_ACTIVE;
    if (!is_string(_status) || !array_contains(npc_goal_statuses(), _status)) {
        throw $"[NPC Goal] Invalid status '{_status}'";
    }
    var _goal = {
        goal_id: _goal_id,
        actor_id: _actor_id,
        goal_type: _data.goal_type,
        priority: _priority_value,
        progress: _progress,
        target_actor_id: _target_actor_value,
        target_system_id: _target_system_id,
        deadline_turn: _deadline_value,
        status: _status,
        completed: _status == POLITICAL_STATUS_SUCCEEDED,
        completed_turn: _status == POLITICAL_STATUS_SUCCEEDED ? _turn : -1,
        outcome: struct_exists(_data, "outcome") ? _data.outcome : "",
        reason: _reason_value,
        notes: _notes,
        actions: _actions,
        created_turn: _turn,
        updated_turn: _turn,
    };
    if (!is_string(_goal.outcome)) {
        throw "[NPC Goal] outcome must be a string";
    }
    npc_goal_validate(_goal, "NPC Goal create");
    var _chapter = political_state_clone_plain(
        npc_chapter_registry_get(_actor_id),
        "NPC Goal create Chapter candidate"
    );
    if (!array_contains(_chapter.goal_ids, _goal_id)) {
        array_push(_chapter.goal_ids, _goal_id);
    }
    _chapter.updated_turn = _turn;
    npc_chapter_definition_validate(_chapter, $"NPC Chapter '{_actor_id}' goal create");
    var _state = npc_chapter_state_ensure();
    array_push(_state.npc_goals, _goal);
    npc_chapter_registry_commit(_chapter);
    return _goal_id;
}

/// @desc Returns all goal IDs for an actor in deterministic order.
/// @param {String} _actor_id The Chapter actor ID.
/// @returns {Array<String>}
function npc_goal_list(_actor_id) {
    var _goals = npc_chapter_collection_read("npc_goals");
    var _ids = [];
    for (var i = 0; i < array_length(_goals); i++) {
        if (_goals[i].actor_id == _actor_id) {
            array_push(_ids, _goals[i].goal_id);
        }
    }
    array_sort(_ids, npc_query_compare_strings);
    return _ids;
}

/// @desc Finds goal IDs matching every supplied filter field.
/// @param {Struct} _filter Supported fields: actor_id, status, goal_type, target_actor_id.
/// @returns {Array<String>}
function npc_goal_find(_filter) {
    if (!is_struct(_filter)) {
        throw $"[NPC Goal] Find filter must be a struct, got {typeof(_filter)}";
    }
    var _fields = ["actor_id", "status", "goal_type", "target_actor_id"];
    var _names = struct_get_names(_filter);
    for (var i = 0; i < array_length(_names); i++) {
        if (!array_contains(_fields, _names[i])) {
            throw $"[NPC Goal] Unknown query filter field '{_names[i]}'";
        }
        if (!is_string(_filter[$ _names[i]])) {
            throw $"[NPC Goal] Query filter '{_names[i]}' must be a string";
        }
    }
    var _goals = npc_chapter_collection_read("npc_goals");
    var _matches = [];
    for (var i = 0; i < array_length(_goals); i++) {
        var _goal = _goals[i];
        var _match = true;
        for (var f = 0; f < array_length(_names); f++) {
            var _field = _names[f];
            if (_goal[$ _field] != _filter[$ _field]) {
                _match = false;
                break;
            }
        }
        if (_match) {
            array_push(_matches, _goal.goal_id);
        }
    }
    array_sort(_matches, npc_query_compare_strings);
    return _matches;
}

/// @desc Applies a partial update to a goal record.
/// @param {String} _goal_id The goal ID.
/// @param {Struct} _data Fields: priority, progress, target_actor_id, target_system_id, deadline_turn, reason, notes, actions.
/// @returns {Bool} False when the goal does not exist.
function npc_goal_update(_goal_id, _data) {
    var _index = npc_goal_find_index(_goal_id);
    if (_index < 0) {
        return false;
    }
    var _chapter = npc_chapter_registry_get(npc_chapter_collection_read("npc_goals")[_index].actor_id);
    npc_chapter_registry_assert_mutable(_chapter.actor_id, "Goal update");
    if (!is_struct(_data)) {
        throw $"[NPC Goal] Update expected a struct, got {typeof(_data)}";
    }
    var _allowed = ["priority", "progress", "target_actor_id", "target_system_id", "deadline_turn", "reason", "notes", "actions"];
    var _names = struct_get_names(_data);
    for (var i = 0; i < array_length(_names); i++) {
        if (!array_contains(_allowed, _names[i])) {
            throw $"[NPC Goal] Unknown or immutable update field '{_names[i]}'";
        }
    }
    var _goal = political_state_clone_plain(
        npc_chapter_collection_read("npc_goals")[_index],
        "NPC Goal update candidate"
    );
    if (struct_exists(_data, "priority")) {
        if (!is_real(_data.priority) || _data.priority < 0 || _data.priority > 100) {
            throw "[NPC Goal] priority must be a real in 0..100";
        }
        _goal.priority = _data.priority;
    }
    if (struct_exists(_data, "progress")) {
        if (!is_real(_data.progress) || _data.progress < 0 || _data.progress > 100) {
            throw "[NPC Goal] progress must be a real in 0..100";
        }
        _goal.progress = _data.progress;
    }
    if (struct_exists(_data, "target_actor_id")) {
        if (!is_string(_data.target_actor_id)) {
            throw "[NPC Goal] target_actor_id must be a string";
        }
        if (_data.target_actor_id != "" && !actor_registry_exists(_data.target_actor_id)) {
            throw $"[NPC Goal] Unknown target actor '{_data.target_actor_id}'";
        }
        _goal.target_actor_id = _data.target_actor_id;
    }
    if (struct_exists(_data, "target_system_id")) {
        if (!is_string(_data.target_system_id)) {
            throw "[NPC Goal] target_system_id must be a string";
        }
        _goal.target_system_id = _data.target_system_id;
    }
    if (struct_exists(_data, "deadline_turn")) {
        if (!is_real(_data.deadline_turn)) {
            throw "[NPC Goal] deadline_turn must be a real";
        }
        _goal.deadline_turn = _data.deadline_turn;
    }
    if (struct_exists(_data, "reason")) {
        if (!is_string(_data.reason)) {
            throw "[NPC Goal] reason must be a string";
        }
        _goal.reason = _data.reason;
    }
    if (struct_exists(_data, "notes")) {
        if (!is_string(_data.notes)) {
            throw "[NPC Goal] notes must be a string";
        }
        _goal.notes = _data.notes;
    }
    if (struct_exists(_data, "actions")) {
        if (!is_array(_data.actions)) {
            throw "[NPC Goal] actions must be an array of strings";
        }
        for (var a = 0; a < array_length(_data.actions); a++) {
            if (!is_string(_data.actions[a])) {
                throw "[NPC Goal] actions must contain only strings";
            }
        }
        _goal.actions = variable_clone(_data.actions);
    }
    var _turn = political_runtime_turn();
    _goal.updated_turn = _turn;
    npc_goal_validate(_goal, $"NPC Goal '{_goal_id}'");
    var _chapter_candidate = political_state_clone_plain(_chapter, "NPC Goal update Chapter candidate");
    _chapter_candidate.updated_turn = _turn;
    npc_chapter_definition_validate(_chapter_candidate, $"NPC Chapter '{_chapter.actor_id}' goal update");
    npc_goal_store(_goal, _chapter_candidate, _index);
    return true;
}

/// @desc Advances or sets goal progress and completes the goal at 100.
/// @param {String} _goal_id The goal ID.
/// @param {Real} _amount Amount to add, or absolute value when _absolute is true.
/// @param {Bool} _absolute When true, sets progress instead of adding.
/// @returns {Real} New progress, or -1 when the goal does not exist.
function npc_goal_progress(_goal_id, _amount, _absolute = false) {
    var _index = npc_goal_find_index(_goal_id);
    if (_index < 0) {
        return -1;
    }
    if (!is_real(_amount)) {
        throw "[NPC Goal] Progress amount must be a real";
    }
    var _goal = political_state_clone_plain(
        npc_chapter_collection_read("npc_goals")[_index],
        "NPC Goal progress candidate"
    );
    var _chapter = npc_chapter_registry_get(_goal.actor_id);
    npc_chapter_registry_assert_mutable(_goal.actor_id, "Goal progress");
    if (_goal.status == POLITICAL_STATUS_SUCCEEDED) {
        return 100;
    }
    var _turn = political_runtime_turn();
    var _next = _absolute ? _amount : _goal.progress + _amount;
    _goal.progress = clamp(_next, 0, 100);
    var _completed_now = _goal.progress >= 100;
    if (_completed_now) {
        _goal.completed = true;
        _goal.status = POLITICAL_STATUS_SUCCEEDED;
        _goal.completed_turn = _turn;
        _goal.outcome = "progress_completed";
    }
    _goal.updated_turn = _turn;
    npc_goal_validate(_goal, $"NPC Goal '{_goal_id}'");
    var _chapter_candidate = political_state_clone_plain(_chapter, "NPC Goal progress Chapter candidate");
    _chapter_candidate.updated_turn = _turn;
    npc_chapter_definition_validate(_chapter_candidate, $"NPC Chapter '{_goal.actor_id}' goal progress");
    npc_goal_store(_goal, _chapter_candidate, _index);
    if (_completed_now) {
        LOGGER.info($"NPC Goal completed: {_goal_id} (progress_completed)");
    }
    return _goal.progress;
}

/// @desc Marks a goal as succeeded. Idempotent on terminal goals returns false.
/// @param {String} _goal_id The goal ID.
/// @param {String} _outcome Outcome label stored on the goal.
/// @returns {Bool} False when missing or already terminal.
function npc_goal_complete(_goal_id, _outcome = "success") {
    var _index = npc_goal_find_index(_goal_id);
    if (_index < 0) {
        return false;
    }
    var _goal = political_state_clone_plain(
        npc_chapter_collection_read("npc_goals")[_index],
        "NPC Goal complete candidate"
    );
    if (_goal.status == POLITICAL_STATUS_SUCCEEDED || _goal.status == POLITICAL_STATUS_DESTROYED) {
        return false;
    }
    if (!is_string(_outcome)) {
        throw "[NPC Goal] outcome must be a string";
    }
    npc_chapter_registry_assert_mutable(_goal.actor_id, "Goal complete");
    var _turn = political_runtime_turn();
    _goal.progress = 100;
    _goal.completed = true;
    _goal.status = POLITICAL_STATUS_SUCCEEDED;
    _goal.completed_turn = _turn;
    _goal.outcome = _outcome;
    _goal.updated_turn = _turn;
    npc_goal_validate(_goal, $"NPC Goal '{_goal_id}'");
    var _chapter = npc_chapter_registry_get(_goal.actor_id);
    var _chapter_candidate = political_state_clone_plain(_chapter, "NPC Goal complete Chapter candidate");
    _chapter_candidate.updated_turn = _turn;
    npc_chapter_definition_validate(_chapter_candidate, $"NPC Chapter '{_goal.actor_id}' goal complete");
    npc_goal_store(_goal, _chapter_candidate, _index);
    LOGGER.info($"NPC Goal completed: {_goal_id} ({_outcome})");
    return true;
}

/// @desc Marks a goal inactive with a failure outcome.
/// @param {String} _goal_id The goal ID.
/// @param {String} _reason Failure reason.
/// @returns {Bool} False when missing or already terminal.
function npc_goal_fail(_goal_id, _reason = "failed") {
    var _index = npc_goal_find_index(_goal_id);
    if (_index < 0) {
        return false;
    }
    var _goal = political_state_clone_plain(
        npc_chapter_collection_read("npc_goals")[_index],
        "NPC Goal fail candidate"
    );
    if (_goal.status != POLITICAL_STATUS_ACTIVE) {
        return false;
    }
    if (!is_string(_reason)) {
        throw "[NPC Goal] Failure reason must be a string";
    }
    npc_chapter_registry_assert_mutable(_goal.actor_id, "Goal fail");
    var _turn = political_runtime_turn();
    _goal.status = POLITICAL_STATUS_INACTIVE;
    _goal.completed = false;
    _goal.outcome = _reason;
    _goal.updated_turn = _turn;
    npc_goal_validate(_goal, $"NPC Goal '{_goal_id}'");
    var _chapter = npc_chapter_registry_get(_goal.actor_id);
    var _chapter_candidate = political_state_clone_plain(_chapter, "NPC Goal fail Chapter candidate");
    _chapter_candidate.updated_turn = _turn;
    npc_chapter_definition_validate(_chapter_candidate, $"NPC Chapter '{_goal.actor_id}' goal fail");
    npc_goal_store(_goal, _chapter_candidate, _index);
    return true;
}

/// @desc Selects the best active goal for a Chapter using deterministic scoring.
/// @param {String} _actor_id The Chapter actor ID.
/// @param {Real|Undefined} _turn Optional turn override for deadline evaluation.
/// @returns {Struct|Undefined}
function npc_goal_select(_actor_id, _turn = undefined) {
    var _current_turn = is_undefined(_turn) ? political_runtime_turn() : _turn;
    var _ids = npc_goal_list(_actor_id);
    var _best = undefined;
    var _best_score = -1;
    var _best_deadline = 0;
    for (var i = 0; i < array_length(_ids); i++) {
        var _goal = npc_goal_get(_ids[i]);
        if (is_undefined(_goal) || _goal.status != POLITICAL_STATUS_ACTIVE) {
            continue;
        }
        if (_goal.deadline_turn >= 0 && _current_turn > _goal.deadline_turn) {
            continue;
        }
        var _score = _goal.priority;
        if (_goal.deadline_turn >= 0) {
            _score += clamp(20 - (_goal.deadline_turn - _current_turn), 0, 20);
        }
        _score += (100 - _goal.progress) * 0.05;
        var _deadline_rank = _goal.deadline_turn >= 0 ? _goal.deadline_turn : 999999;
        if (is_undefined(_best) || _score > _best_score || (_score == _best_score && _deadline_rank < _best_deadline)) {
            _best = _goal;
            _best_score = _score;
            _best_deadline = _deadline_rank;
        }
    }
    return _best;
}

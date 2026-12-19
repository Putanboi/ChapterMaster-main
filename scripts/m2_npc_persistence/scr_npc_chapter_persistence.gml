/// M2: deterministic NPC Chapter profile persistence and cross-reference validation.
/// M1 actors remain authoritative for identity; this module stores only M2 collections.

/// @desc Returns true when a payload contains any M2 top-level collection.
/// @param {Struct} _state The state or payload to inspect.
/// @returns {Bool}
function npc_chapter_persistence_has_data(_state) {
    return political_state_has_npc_data(_state);
}

/// @desc Rebuilds the Chapter profile struct with actor IDs in ascending order.
/// @param {Struct} _chapters Chapter profiles keyed by actor ID.
/// @returns {Struct}
function npc_chapter_persistence_sort_chapters(_chapters) {
    var _actor_ids = struct_get_names(_chapters);
    array_sort(_actor_ids, npc_query_compare_strings);
    var _sorted = {};
    for (var i = 0; i < array_length(_actor_ids); i++) {
        var _actor_id = _actor_ids[i];
        _sorted[$ _actor_id] = _chapters[$ _actor_id];
    }
    return _sorted;
}

/// @desc Sorts nested Chapter ID arrays and history records deterministically.
/// @param {Struct} _chapter The Chapter profile to sort in place.
/// @returns {Struct}
function npc_chapter_persistence_sort_profile(_chapter) {
    var _id_fields = ["legal_status_ids", "goal_ids", "grievance_ids", "obligation_ids", "domain_ids", "claim_ids", "fleet_order_ids"];
    for (var i = 0; i < array_length(_id_fields); i++) {
        var _field = _id_fields[i];
        _chapter[$ _field] = political_save_sorted_array(_chapter[$ _field], npc_query_compare_strings);
    }
    _chapter.leader_history = political_save_sorted_array(_chapter.leader_history, npc_persistence_compare_leaders);
    _chapter.loyalty.causes = political_save_sorted_array(_chapter.loyalty.causes, npc_persistence_compare_causes);
    _chapter.offscreen_actions = political_save_sorted_array(_chapter.offscreen_actions, npc_persistence_compare_offscreen);
    return _chapter;
}

/// @desc Sorts every M2 collection in place when M2 data is present.
/// @param {Struct} _state The political state or M2 payload.
/// @returns {Struct}
function npc_persistence_sort_state(_state) {
    if (!npc_chapter_persistence_has_data(_state)) {
        return _state;
    }
    _state.npc_chapters = npc_chapter_persistence_sort_chapters(_state.npc_chapters);
    var _actor_ids = struct_get_names(_state.npc_chapters);
    for (var i = 0; i < array_length(_actor_ids); i++) {
        npc_chapter_persistence_sort_profile(_state.npc_chapters[$ _actor_ids[i]]);
    }
    npc_autonomy_persistence_sort(_state);
    return _state;
}

/// @desc Validates all M2 collection shapes, profile keys, and unique record IDs.
/// @param {Struct} _state The political state or complete M2 payload.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function npc_state_validate_collections(_state, _context = "M2 state") {
    if (!is_struct(_state)) {
        throw $"[NPC Persistence] {_context}: expected a struct";
    }
    if (!struct_exists(_state, "npc_chapters") || !is_struct(_state.npc_chapters)) {
        throw $"[NPC Persistence] {_context}.npc_chapters: expected a struct keyed by actor_id";
    }
    var _actor_ids = struct_get_names(_state.npc_chapters);
    for (var i = 0; i < array_length(_actor_ids); i++) {
        var _actor_id = _actor_ids[i];
        var _chapter = _state.npc_chapters[$ _actor_id];
        npc_chapter_definition_validate(_chapter, $"{_context}.npc_chapters.{_actor_id}");
        if (_chapter.actor_id != _actor_id) {
            throw $"[NPC Persistence] {_context}.npc_chapters.{_actor_id}: profile actor_id does not match its key";
        }
    }
    npc_autonomy_persistence_validate(_state, _context);
    return true;
}

/// @desc Validates actor, profile, goal, grievance, order, and log cross-references.
/// @param {Struct} _state The full political state.
/// @returns {Bool}
function npc_state_validate_cross_references(_state) {
    if (!npc_chapter_persistence_has_data(_state)) {
        return true;
    }
    npc_state_validate_collections(_state, "M2 cross-reference state");
    var _actor_ids = {};
    for (var i = 0; i < array_length(_state.actors); i++) {
        _actor_ids[$ _state.actors[i].actor_id] = _state.actors[i];
    }
    var _goal_ids = {};
    for (var g = 0; g < array_length(_state.npc_goals); g++) {
        var _goal = _state.npc_goals[g];
        _goal_ids[$ _goal.goal_id] = _goal;
        npc_validate_chapter_reference(_state, _goal.actor_id, $"npc_goals[{g}].actor_id");
        npc_validate_actor_reference_if_set(_actor_ids, _goal.target_actor_id, $"npc_goals[{g}].target_actor_id");
        if (!array_contains(_state.npc_chapters[$ _goal.actor_id].goal_ids, _goal.goal_id)) {
            throw $"[NPC Persistence] npc_goals[{g}]: Chapter '{_goal.actor_id}' does not reference '{_goal.goal_id}'";
        }
    }
    var _grievance_ids = {};
    for (var r = 0; r < array_length(_state.npc_grievances); r++) {
        var _grievance = _state.npc_grievances[r];
        _grievance_ids[$ _grievance.grievance_id] = _grievance;
        npc_validate_chapter_reference(_state, _grievance.actor_id, $"npc_grievances[{r}].actor_id");
        npc_validate_actor_reference_if_set(_actor_ids, _grievance.against_actor_id, $"npc_grievances[{r}].against_actor_id");
        if (!array_contains(_state.npc_chapters[$ _grievance.actor_id].grievance_ids, _grievance.grievance_id)) {
            throw $"[NPC Persistence] npc_grievances[{r}]: Chapter '{_grievance.actor_id}' does not reference '{_grievance.grievance_id}'";
        }
    }
    var _order_ids = {};
    for (var o = 0; o < array_length(_state.npc_fleet_orders); o++) {
        var _order = _state.npc_fleet_orders[o];
        _order_ids[$ _order.order_id] = _order;
        npc_validate_chapter_reference(_state, _order.actor_id, $"npc_fleet_orders[{o}].actor_id");
        npc_validate_actor_reference_if_set(_actor_ids, _order.target_actor_id, $"npc_fleet_orders[{o}].target_actor_id");
        if (!array_contains(_state.npc_chapters[$ _order.actor_id].fleet_order_ids, _order.order_id)) {
            throw $"[NPC Persistence] npc_fleet_orders[{o}]: Chapter '{_order.actor_id}' does not reference '{_order.order_id}'";
        }
    }
    var _action_ids = {};
    for (var a = 0; a < array_length(_state.npc_offscreen_log); a++) {
        var _action = _state.npc_offscreen_log[a];
        _action_ids[$ _action.action_id] = _action;
        npc_validate_chapter_reference(_state, _action.actor_id, $"npc_offscreen_log[{a}].actor_id");
        npc_validate_actor_reference_if_set(_actor_ids, _action.target_actor_id, $"npc_offscreen_log[{a}].target_actor_id");
        if (_action.goal_id != "" && !struct_exists(_goal_ids, _action.goal_id)) {
            throw $"[NPC Persistence] npc_offscreen_log[{a}].goal_id: unknown goal '{_action.goal_id}'";
        }
        var _found_action = false;
        var _profile_actions = _state.npc_chapters[$ _action.actor_id].offscreen_actions;
        for (var p = 0; p < array_length(_profile_actions); p++) {
            if (_profile_actions[p].action_id == _action.action_id) {
                _found_action = true;
                break;
            }
        }
        if (!_found_action) {
            throw $"[NPC Persistence] npc_offscreen_log[{a}]: Chapter '{_action.actor_id}' does not reference '{_action.action_id}'";
        }
    }
    var _chapter_ids = struct_get_names(_state.npc_chapters);
    for (var c = 0; c < array_length(_chapter_ids); c++) {
        var _actor_id = _chapter_ids[c];
        var _chapter = _state.npc_chapters[$ _actor_id];
        if (!struct_exists(_actor_ids, _actor_id)) {
            throw $"[NPC Persistence] npc_chapters.{_actor_id}: missing M1 actor";
        }
        var _actor = _actor_ids[$ _actor_id];
        if (_actor.actor_type != ACTOR_TYPE_NPC_CHAPTER) {
            throw $"[NPC Persistence] npc_chapters.{_actor_id}: M1 actor_type must be '{ACTOR_TYPE_NPC_CHAPTER}'";
        }
        if (_chapter.status == POLITICAL_STATUS_DESTROYED) {
            if (_actor.status != POLITICAL_STATUS_DESTROYED || !struct_exists(_chapter, "destroyed_turn")) {
                throw $"[NPC Persistence] npc_chapters.{_actor_id}: destroyed Chapter must have an actor tombstone and destroyed_turn";
            }
        } else if (_actor.status == POLITICAL_STATUS_DESTROYED) {
            throw $"[NPC Persistence] npc_chapters.{_actor_id}: destroyed actor still has a live Chapter profile";
        }
        npc_validate_profile_id_references(_chapter.goal_ids, _goal_ids, "goal", _actor_id);
        npc_validate_profile_id_references(_chapter.grievance_ids, _grievance_ids, "grievance", _actor_id);
        npc_validate_profile_id_references(_chapter.fleet_order_ids, _order_ids, "fleet order", _actor_id);
        for (var h = 0; h < array_length(_chapter.offscreen_actions); h++) {
            var _action_id = _chapter.offscreen_actions[h].action_id;
            if (!struct_exists(_action_ids, _action_id)) {
                throw $"[NPC Persistence] npc_chapters.{_actor_id}.offscreen_actions[{h}]: unknown action '{_action_id}'";
            }
            if (_action_ids[$ _action_id].actor_id != _actor_id) {
                throw $"[NPC Persistence] npc_chapters.{_actor_id}.offscreen_actions[{h}]: action belongs to another Chapter";
            }
        }
    }
    return true;
}

/// @desc Validates that a record belongs to an existing NPC Chapter profile.
/// @param {Struct} _state The full political state.
/// @param {String} _actor_id The Chapter actor ID.
/// @param {String} _path Error context prefix.
/// @returns {Bool}
function npc_validate_chapter_reference(_state, _actor_id, _path) {
    if (!struct_exists(_state.npc_chapters, _actor_id)) {
        throw $"[NPC Persistence] {_path}: unknown NPC Chapter '{_actor_id}'";
    }
    return true;
}

/// @desc Validates an optional M1 actor reference.
/// @param {Struct} _actor_ids Actor records keyed by ID.
/// @param {String} _actor_id The optional actor ID.
/// @param {String} _path Error context prefix.
/// @returns {Bool}
function npc_validate_actor_reference_if_set(_actor_ids, _actor_id, _path) {
    if (_actor_id != "" && !struct_exists(_actor_ids, _actor_id)) {
        throw $"[NPC Persistence] {_path}: unknown actor '{_actor_id}'";
    }
    return true;
}

/// @desc Validates a Chapter profile's ID array against a registry lookup.
/// @param {Array<String>} _ids The profile ID array.
/// @param {Struct} _registry Records keyed by stable ID.
/// @param {String} _label Record label for errors.
/// @param {String} _actor_id The owning Chapter actor ID.
/// @returns {Bool}
function npc_validate_profile_id_references(_ids, _registry, _label, _actor_id) {
    for (var i = 0; i < array_length(_ids); i++) {
        if (!struct_exists(_registry, _ids[i])) {
            throw $"[NPC Persistence] npc_chapters.{_actor_id}: unknown {_label} '{_ids[i]}'";
        }
        if (_registry[$ _ids[i]].actor_id != _actor_id) {
            throw $"[NPC Persistence] npc_chapters.{_actor_id}: {_label} '{_ids[i]}' belongs to another Chapter";
        }
    }
    return true;
}

/// @desc Serializes every M2 collection into a detached deterministic payload.
/// @param {Struct|Undefined} _state Optional source state; defaults to the global state.
/// @returns {Struct}
function npc_chapter_persistence_serialize(_state = undefined) {
    if (is_undefined(_state)) {
        _state = political_state_get();
    }
    if (npc_chapter_persistence_has_data(_state)) {
        npc_state_validate_cross_references(_state);
    }
    var _payload = {
        npc_chapters: political_state_clone_plain(
            npc_chapter_collection_read("npc_chapters", _state),
            "M2 save.npc_chapters"
        ),
    };
    var _fields = ["npc_goals", "npc_grievances", "npc_fleet_orders", "npc_offscreen_log"];
    for (var i = 0; i < array_length(_fields); i++) {
        var _field = _fields[i];
        _payload[$ _field] = political_state_clone_plain(
            npc_chapter_collection_read(_field, _state),
            $"M2 save.{_field}"
        );
    }
    npc_persistence_sort_state(_payload);
    npc_state_validate_collections(_payload, "M2 save");
    political_state_assert_plain_data(_payload, "M2 save");
    return _payload;
}

/// @desc Restores M2 collections and validates their M1/M2 cross-references.
/// Missing M2 fields are treated as an empty M2 layer for M1 save compatibility.
/// @param {Struct} _data Serialized M2 payload or full Political section.
/// @param {Struct|Undefined} _state Optional destination; defaults to the global state.
/// @returns {Struct} The destination state.
function npc_chapter_persistence_deserialize(_data, _state = undefined) {
    if (!is_struct(_data)) {
        throw $"[NPC Persistence] Chapter load expected a struct, got {typeof(_data)}";
    }
    if (is_undefined(_state)) {
        _state = political_state_ensure();
    } else if (!is_struct(_state)) {
        throw $"[NPC Persistence] Chapter load destination must be a struct, got {typeof(_state)}";
    }
    if (!npc_chapter_persistence_has_data(_data)) {
        _state.npc_chapters = {};
        _state.npc_goals = [];
        _state.npc_grievances = [];
        _state.npc_fleet_orders = [];
        _state.npc_offscreen_log = [];
        return _state;
    }
    var _data_chapters = struct_exists(_data, "npc_chapters") ? _data.npc_chapters : {};
    if (!is_struct(_data_chapters)) {
        throw "[NPC Persistence] Chapter load npc_chapters must be a struct";
    }
    var _candidate = political_state_clone_plain(_state, "M2 load destination candidate");
    _candidate.npc_chapters = political_state_clone_plain(_data_chapters, "M2 load.npc_chapters");
    var _fields = ["npc_goals", "npc_grievances", "npc_fleet_orders", "npc_offscreen_log"];
    for (var i = 0; i < array_length(_fields); i++) {
        var _field = _fields[i];
        var _values = struct_exists(_data, _field) ? _data[$ _field] : [];
        if (!is_array(_values)) {
            throw $"[NPC Persistence] Chapter load {_field} must be an array";
        }
        _candidate[$ _field] = political_state_clone_plain(_values, $"M2 load.{_field}");
    }
    npc_persistence_sort_state(_candidate);
    npc_state_validate_cross_references(_candidate);
    political_state_assert_plain_data(_candidate, "M2 load");
    _state.npc_chapters = _candidate.npc_chapters;
    for (var i = 0; i < array_length(_fields); i++) {
        var _field = _fields[i];
        _state[$ _field] = _candidate[$ _field];
    }
    return _state;
}

/// M2: cross-collection NPC Chapter queries and deterministic derived rankings.

/// @desc Returns a complete plain-data view of one Chapter and its records.
/// @param {String} _actor_id The Chapter actor ID.
/// @returns {Struct|Undefined}
function npc_query_chapter_state(_actor_id) {
    var _chapter = npc_chapter_registry_get(_actor_id);
    if (is_undefined(_chapter)) {
        return undefined;
    }
    var _goals = [];
    var _goal_ids = npc_goal_list(_actor_id);
    for (var i = 0; i < array_length(_goal_ids); i++) {
        array_push(_goals, npc_goal_get(_goal_ids[i]));
    }
    var _grievances = [];
    var _grievance_ids = npc_grievance_list(_actor_id);
    for (var g = 0; g < array_length(_grievance_ids); g++) {
        array_push(_grievances, npc_grievance_get(_grievance_ids[g]));
    }
    var _orders = [];
    var _order_ids = npc_fleet_order_list(_actor_id);
    for (var o = 0; o < array_length(_order_ids); o++) {
        array_push(_orders, npc_fleet_order_get(_order_ids[o]));
    }
    var _actions = [];
    var _action_ids = npc_offscreen_list(_actor_id);
    for (var a = 0; a < array_length(_action_ids); a++) {
        array_push(_actions, npc_offscreen_get(_action_ids[a]));
    }
    return {
        chapter: _chapter,
        goals: _goals,
        grievances: _grievances,
        fleet_orders: _orders,
        offscreen_actions: _actions,
    };
}

/// @desc Returns the current derived autonomy record for a Chapter.
/// @param {String} _actor_id The Chapter actor ID.
/// @returns {Struct|Undefined}
function npc_query_autonomy(_actor_id) {
    return npc_autonomy_get(_actor_id);
}

/// @desc Returns the current leader record for a Chapter.
/// @param {String} _actor_id The Chapter actor ID.
/// @returns {Struct|Undefined}
function npc_query_leader(_actor_id) {
    return npc_leader_get(_actor_id);
}

/// @desc Returns goal IDs using the goal registry filter contract.
/// @param {Struct} _filter Goal filter fields.
/// @returns {Array<String>}
function npc_query_goals(_filter) {
    return npc_goal_find(_filter);
}

/// @desc Returns grievance IDs using the grievance registry filter contract.
/// @param {Struct} _filter Grievance filter fields.
/// @returns {Array<String>}
function npc_query_grievances(_filter) {
    return npc_grievance_find(_filter);
}

/// @desc Returns fleet order IDs using the fleet order filter contract.
/// @param {Struct} _filter Fleet order filter fields.
/// @returns {Array<String>}
function npc_query_fleet_orders(_filter) {
    return npc_fleet_order_find(_filter);
}

/// @desc Returns Chapter IDs ordered by descending effective autonomy.
/// Ties are resolved by ascending actor ID, making the result deterministic.
/// @param {Bool} _active_only When true, excludes non-active Chapters.
/// @returns {Array<String>}
function npc_query_autonomy_ranking(_active_only = true) {
    var _actor_ids = npc_chapter_query_list(_active_only);
    array_sort(_actor_ids, npc_query_compare_autonomy_descending);
    return _actor_ids;
}

/// @desc Compares two actor IDs by descending autonomy, then ascending ID.
/// @param {String} _a Left actor ID.
/// @param {String} _b Right actor ID.
/// @returns {Real}
function npc_query_compare_autonomy_descending(_a, _b) {
    var _chapter_a = npc_chapter_registry_get(_a);
    var _chapter_b = npc_chapter_registry_get(_b);
    var _difference = _chapter_b.autonomy.effective_autonomy - _chapter_a.autonomy.effective_autonomy;
    if (_difference != 0) {
        return _difference;
    }
    return npc_query_compare_strings(_a, _b);
}

/// @desc Returns aggregate counts for diagnostics and UI summaries.
/// @returns {Struct}
function npc_query_counts() {
    return {
        chapters: array_length(npc_chapter_query_list()),
        active_chapters: array_length(npc_chapter_query_list(true)),
        goals: array_length(npc_chapter_collection_read("npc_goals")),
        grievances: array_length(npc_chapter_collection_read("npc_grievances")),
        fleet_orders: array_length(npc_chapter_collection_read("npc_fleet_orders")),
        offscreen_actions: array_length(npc_chapter_collection_read("npc_offscreen_log")),
    };
}

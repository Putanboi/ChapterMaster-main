/// M2: deterministic strategic order selection for NPC Chapter fleets.
/// This AI emits stored orders only; legacy fleet AI remains the execution authority.

/// @desc Maps a goal type to an M1 fleet order, or returns an empty string.
/// @param {String} _goal_type The active goal type.
/// @returns {String}
function npc_fleet_ai_order_from_goal(_goal_type) {
    if (!is_string(_goal_type)) {
        throw "[NPC Fleet AI] goal_type must be a string";
    }
    var _normalized = string_lower(_goal_type);
    var _priorities = ["withdraw", "return", "escort", "reinforce", "defend", "raid", "front_assign"];
    for (var i = 0; i < array_length(_priorities); i++) {
        var _order = _priorities[i];
        if (string_pos(_order, _normalized) > 0) {
            return _order;
        }
    }
    if (string_pos("retreat", _normalized) > 0) {
        return "withdraw";
    }
    if (string_pos("protect", _normalized) > 0 || string_pos("home", _normalized) > 0) {
        return "defend";
    }
    if (string_pos("attack", _normalized) > 0 || string_pos("invade", _normalized) > 0) {
        return "raid";
    }
    if (string_pos("front", _normalized) > 0) {
        return "front_assign";
    }
    return "";
}

/// @desc Selects strategic order data for a Chapter and durable fleet reference.
/// @param {String} _actor_id The Chapter actor ID.
/// @param {String} _fleet_key Durable fleet reference; not an instance pointer.
/// @param {Real|Undefined} _turn Optional turn override for goal selection.
/// @returns {Struct} Payload accepted by npc_fleet_order_create().
function npc_fleet_ai_choose_order(_actor_id, _fleet_key = "", _turn = undefined) {
    var _chapter = npc_chapter_registry_get(_actor_id);
    if (is_undefined(_chapter)) {
        throw $"[NPC Fleet AI] Unknown NPC Chapter '{_actor_id}'";
    }
    if (_chapter.status != POLITICAL_STATUS_ACTIVE) {
        throw $"[NPC Fleet AI] Chapter '{_actor_id}' is not active";
    }
    if (!is_string(_fleet_key)) {
        throw "[NPC Fleet AI] fleet_key must be a string";
    }
    var _goal = npc_goal_select(_actor_id, _turn);
    var _order = "none";
    var _reason = "No active strategic goal";
    var _priority = 40;
    var _target_actor_id = "";
    var _target_system_id = "";
    if (!is_undefined(_goal)) {
        _target_actor_id = _goal.target_actor_id;
        _target_system_id = _goal.target_system_id;
        _priority = _goal.priority;
        _order = npc_fleet_ai_order_from_goal(_goal.goal_type);
        _reason = $"Goal {_goal.goal_id}: {_goal.goal_type}";
    }
    if (_order == "") {
        if (_chapter.posture == "homeworld") {
            _order = "defend";
            _target_system_id = _chapter.home_system_id;
        } else if (_chapter.posture == "penitent") {
            _order = "front_assign";
        } else {
            _order = "none";
        }
    }
    return {
        fleet_key: _fleet_key,
        order: _order,
        target_actor_id: _target_actor_id,
        target_system_id: _target_system_id,
        priority: _priority,
        reason: _reason,
    };
}

/// @desc Replaces active orders for a fleet with the AI's current stored choice.
/// @param {String} _actor_id The Chapter actor ID.
/// @param {String} _fleet_key Durable fleet reference.
/// @param {Real|Undefined} _turn Optional turn override.
/// @returns {String} The new order ID.
function npc_fleet_ai_issue_order(_actor_id, _fleet_key = "", _turn = undefined) {
    npc_chapter_registry_assert_mutable(_actor_id, "Fleet AI order");
    var _choice = npc_fleet_ai_choose_order(_actor_id, _fleet_key, _turn);
    var _active = npc_fleet_order_find({ actor_id: _actor_id, fleet_key: _fleet_key, status: POLITICAL_STATUS_ACTIVE });
    var _new_order_id = npc_fleet_order_create(_actor_id, _choice);
    for (var i = 0; i < array_length(_active); i++) {
        npc_fleet_order_cancel(_active[i], "superseded_by_ai");
    }
    return _new_order_id;
}

/// @desc Recomputes stored orders for active NPC Chapters.
/// @param {Real|Undefined} _turn Optional turn override.
/// @param {String|Undefined} _actor_id Optional single Chapter actor ID.
/// @returns {Array<String>} New order IDs in deterministic Chapter order.
function npc_fleet_ai_turn(_turn = undefined, _actor_id = undefined) {
    var _actor_ids = [];
    if (is_undefined(_actor_id)) {
        _actor_ids = npc_chapter_query_list();
    } else {
        if (!is_string(_actor_id) || !npc_chapter_registry_exists(_actor_id)) {
            throw $"[NPC Fleet AI] Unknown NPC Chapter '{_actor_id}'";
        }
        array_push(_actor_ids, _actor_id);
    }
    var _order_ids = [];
    for (var i = 0; i < array_length(_actor_ids); i++) {
        var _id = _actor_ids[i];
        var _chapter = npc_chapter_registry_get(_id);
        if (_chapter.status != POLITICAL_STATUS_ACTIVE) {
            continue;
        }
        var _fleet_keys = npc_fleet_ai_fleet_keys(_id);
        for (var f = 0; f < array_length(_fleet_keys); f++) {
            var _order_id = npc_fleet_ai_issue_order(_id, _fleet_keys[f], _turn);
            array_push(_order_ids, _order_id);
        }
    }
    return _order_ids;
}

/// @desc Returns durable fleet keys already referenced by a Chapter's orders.
/// M2 does not scan live instances or invent persistent fleet identities.
/// @param {String} _actor_id The Chapter actor ID.
/// @returns {Array<String>}
function npc_fleet_ai_fleet_keys(_actor_id) {
    var _orders = npc_chapter_collection_read("npc_fleet_orders");
    var _keys = [];
    for (var i = 0; i < array_length(_orders); i++) {
        var _order = _orders[i];
        if (_order.actor_id != _actor_id || _order.fleet_key == "") {
            continue;
        }
        if (!array_contains(_keys, _order.fleet_key)) {
            array_push(_keys, _order.fleet_key);
        }
    }
    array_sort(_keys, npc_query_compare_strings);
    return _keys;
}

/// @desc Projects every active stored order for a fleet key onto a legacy fleet.
/// Only the highest-priority active order is projected; ties use the lowest order ID.
/// @param {String} _fleet_key Durable fleet reference.
/// @param {Id.Instance} _fleet_obj A legacy player or enemy fleet instance.
/// @returns {Bool} False when no active order can be projected.
function npc_fleet_ai_project_legacy(_fleet_key, _fleet_obj) {
    if (!is_string(_fleet_key) || _fleet_key == "") {
        return false;
    }
    var _ids = npc_fleet_order_find({ fleet_key: _fleet_key, status: POLITICAL_STATUS_ACTIVE });
    var _selected = undefined;
    for (var i = 0; i < array_length(_ids); i++) {
        var _candidate = npc_fleet_order_get(_ids[i]);
        if (is_undefined(_selected) || _candidate.priority > _selected.priority) {
            _selected = _candidate;
        }
    }
    if (is_undefined(_selected)) {
        return false;
    }
    return npc_fleet_order_project_legacy(_selected.order_id, _fleet_obj);
}

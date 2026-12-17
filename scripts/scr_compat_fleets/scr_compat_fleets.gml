/// M1-D: optional political actor identity on legacy fleet instances.
/// Strategic orders are stored for M4+; this module does not execute them.

/// @desc Returns the actor assigned to a fleet, or an empty string when unassigned.
/// @param {Id.Instance} _fleet_obj A player or enemy fleet instance.
/// @returns {String}
function compat_fleets_get_actor(_fleet_obj) {
    return _fleet_obj.actor_id;
}

/// @desc Assigns an active political actor to a fleet.
/// @param {Id.Instance} _fleet_obj A player or enemy fleet instance.
/// @param {String} _actor_id The actor ID to assign.
/// @returns {Bool} False when the actor is missing or inactive.
function compat_fleets_set_actor(_fleet_obj, _actor_id) {
    if (!is_string(_actor_id) || _actor_id == "") {
        return false;
    }
    var _actor = actor_registry_get(_actor_id);
    if (is_undefined(_actor) || _actor.status != POLITICAL_STATUS_ACTIVE) {
        return false;
    }
    _fleet_obj.actor_id = _actor_id;
    return true;
}

/// @desc Returns the strategic orders accepted for storage in M1-D.
/// @returns {Array<String>}
function _compat_fleets_orders() {
    static _orders = [
        "none",
        "raid",
        "defend",
        "escort",
        "reinforce",
        "withdraw",
        "return",
        "front_assign",
    ];
    return _orders;
}

/// @desc Returns the stored strategic order. Execution is reserved for M4+.
/// @param {Id.Instance} _fleet_obj A player or enemy fleet instance.
/// @returns {String}
function compat_fleets_get_order(_fleet_obj) {
    return _fleet_obj.strategic_order;
}

/// @desc Stores a strategic order without executing it.
/// @param {Id.Instance} _fleet_obj A player or enemy fleet instance.
/// @param {String} _order A value from _compat_fleets_orders().
/// @returns {Bool}
function compat_fleets_set_order(_fleet_obj, _order) {
    if (!is_string(_order) || !array_contains(_compat_fleets_orders(), _order)) {
        throw $"[Compat] Unknown fleet strategic order '{_order}'";
    }
    _fleet_obj.strategic_order = _order;
    return true;
}

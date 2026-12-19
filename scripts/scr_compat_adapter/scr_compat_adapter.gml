/// M1-D: single facade for legacy compatibility reads and new-system writes.
/// Legacy arrays are projections; relations and actor IDs remain authoritative.

/// @desc Validates a macro-faction reference and returns its compatibility actor ID.
/// @param {Real} _faction An eFACTION value other than PLAYER.
/// @returns {String}
function compat_adapter_faction_actor_id(_faction) {
    if (!is_numeric(_faction) || _faction <= eFACTION.PLAYER || _faction >= eFACTION._COUNT) {
        throw $"[Compat] faction {_faction} must be a non-player eFACTION value";
    }
    return political_faction_actor_id(_faction);
}

/// @desc Initializes the adapter and projects ownership to legacy.
/// Legacy disposition[] and faction_status[] are not overwritten while the legacy
/// gameplay still writes them directly; sync_all() is an explicit opt-in API.
/// @returns {Bool}
function compat_adapter_init() {
    political_state_ensure();
    return compat_adapter_sync_all_ownership();
}

/// @desc Synchronizes disposition, faction status, and ownership legacy projections.
/// Opt-in only: overwrites legacy arrays with relation projections.
/// @returns {Bool}
function compat_adapter_sync_all() {
    compat_disposition_sync_all();
    compat_faction_status_sync_all();
    compat_adapter_sync_all_ownership();
    return true;
}

/// @desc Reads disposition from the player-to-faction relation, with legacy fallback.
/// @param {Real} _faction An eFACTION value other than PLAYER.
/// @returns {Real}
function compat_adapter_get_disposition(_faction) {
    return compat_disposition_get(_faction);
}

/// @desc Writes disposition to the political relation and its legacy projection.
/// @param {Real} _faction An eFACTION value other than PLAYER.
/// @param {Real} _value Opinion in the -100..100 range.
/// @returns {Bool}
function compat_adapter_set_disposition(_faction, _value) {
    return compat_disposition_set(_faction, _value);
}

/// @desc Reads the derived legacy faction status. There is no status writer in M1-D.
/// @param {Real} _faction An eFACTION value other than PLAYER.
/// @returns {String}
function compat_adapter_get_faction_status(_faction) {
    return compat_faction_status_get(_faction);
}

/// @desc Returns the actor assigned to a fleet, or an empty string when unassigned.
/// @param {Id.Instance} _fleet_obj A player or enemy fleet instance.
/// @returns {String}
function compat_adapter_get_fleet_actor(_fleet_obj) {
    return compat_fleets_get_actor(_fleet_obj);
}

/// @desc Assigns an active political actor to a fleet.
/// @param {Id.Instance} _fleet_obj A player or enemy fleet instance.
/// @param {String} _actor_id The actor ID to assign.
/// @returns {Bool} False when the actor is missing or inactive.
function compat_adapter_set_fleet_actor(_fleet_obj, _actor_id) {
    return compat_fleets_set_actor(_fleet_obj, _actor_id);
}

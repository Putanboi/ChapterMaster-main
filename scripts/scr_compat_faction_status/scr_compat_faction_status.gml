/// M1-D: read-only faction_status compatibility.
/// Status is derived from relation stance and optional legal_status; there is no writer.

/// @desc Derives the legacy status from a relation stance and legal recognition.
/// @param {Struct} _relation The player-to-faction relation.
/// @param {String} _legal_status "recognized" or "unrecognized".
/// @returns {String} "Allied", "Neutral", "Antagonism", "War", or "Unknown".
function _compat_faction_status_derive(_relation, _legal_status) {
    if (_legal_status == "hostile" || _relation.stance == POLITICAL_STANCE_HOSTILE) {
        return "War";
    }
    if (_legal_status == "recognized") {
        return "Allied";
    }
    if (_relation.stance == POLITICAL_STANCE_STRAINED) {
        return "Antagonism";
    }
    return "Neutral";
}

/// @desc Maps a legacy faction_status value to a relation legal_status value.
/// @param {String} _status Legacy status: Allied, Neutral, Antagonism, or War.
/// @returns {String} A valid relation legal_status value.
function compat_faction_status_to_legal_status(_status) {
    if (!is_string(_status)) {
        return "unrecognized";
    }
    switch (_status) {
        case "Allied":
            return "recognized";
        case "Neutral":
            return "neutral";
        case "War":
            return "hostile";
    }
    return "unrecognized";
}

/// @desc Reads faction status from stance and legal status, with legacy fallback.
/// @param {Real} _faction An eFACTION value other than PLAYER.
/// @returns {String}
function compat_faction_status_get(_faction) {
    var _actor_id = compat_adapter_faction_actor_id(_faction);
    var _relation = actor_registry_get_relation(POLITICAL_PLAYER_ACTOR_ID, _actor_id);
    if (is_undefined(_relation)) {
        var _legacy_status = obj_controller.faction_status[_faction];
        return _legacy_status == "" ? "Unknown" : _legacy_status;
    }

    var _legal_status = "unrecognized";
    if (struct_exists(_relation, "legal_status")) {
        _legal_status = _relation.legal_status;
    }
    return _compat_faction_status_derive(_relation, _legal_status);
}

/// @desc Projects one derived status to faction_status[] without accepting a status write.
/// @param {Real} _faction An eFACTION value other than PLAYER.
/// @returns {String} The projected status.
function compat_faction_status_project(_faction) {
    var _status = compat_faction_status_get(_faction);
    obj_controller.faction_status[_faction] = _status;
    return _status;
}

/// @desc Refreshes legacy faction statuses for every available political relation.
/// @returns {Bool}
function compat_faction_status_sync_all() {
    for (var faction = eFACTION.PLAYER + 1; faction < eFACTION._COUNT; faction++) {
        var _actor_id = political_faction_actor_id(faction);
        var _relation = actor_registry_get_relation(POLITICAL_PLAYER_ACTOR_ID, _actor_id);
        if (is_undefined(_relation)) {
            continue;
        }
        compat_faction_status_project(faction);
    }
    return true;
}

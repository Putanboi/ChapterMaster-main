/// M1-D: two-way compatibility through one write path.
/// Reads prefer relations; writes update relations first and project to disposition[].

/// @desc Returns the player-to-faction relation, creating it when the actors exist without one.
/// @param {Real} _faction An eFACTION value other than PLAYER.
/// @returns {Struct}
function _compat_disposition_relation_ensure(_faction) {
    var _actor_id = compat_adapter_faction_actor_id(_faction);
    var _player = actor_registry_get(POLITICAL_PLAYER_ACTOR_ID);
    var _compat = actor_registry_get(_actor_id);
    if (is_undefined(_player) || is_undefined(_compat)) {
        throw $"[Compat] Disposition write requires player_chapter and {_actor_id} actors";
    }

    var _relation = actor_registry_get_relation(POLITICAL_PLAYER_ACTOR_ID, _actor_id);
    if (!is_undefined(_relation)) {
        return _relation;
    }

    return relation_create(POLITICAL_PLAYER_ACTOR_ID, _actor_id);
}

/// @desc Maps legacy disposition to opinion, affinity, hostility, and confidence.
/// Dimensions without a legacy source remain zero with zero confidence.
/// @param {Real} _faction An eFACTION value other than PLAYER.
/// @param {Real} _value Legacy disposition in the -100..100 range.
/// @returns {Struct} The updated relation.
function _compat_disposition_map_legacy_to_relation(_faction, _value) {
    var _relation = _compat_disposition_relation_ensure(_faction);
    var _dimensions = political_relation_default_dimensions();
    _dimensions.opinion = _value;
    _dimensions.affinity = max(_value, 0);
    _dimensions.hostility = max(-_value, 0);
    _relation.dimensions = _dimensions;

    var _confidence = political_relation_default_confidence();
    _confidence.opinion = 100;
    _confidence.affinity = 100;
    _confidence.hostility = 100;
    _relation.confidence = _confidence;
    _relation.stance = political_relation_calculate_stance(_relation);
    _relation.last_interaction_turn = political_runtime_turn();
    return _relation;
}

/// @desc Reads disposition from relations, falling back to the legacy value when absent.
/// @param {Real} _faction An eFACTION value other than PLAYER.
/// @returns {Real} Opinion in the -100..100 range.
function compat_disposition_get(_faction) {
    var _actor_id = compat_adapter_faction_actor_id(_faction);
    var _relation = actor_registry_get_relation(POLITICAL_PLAYER_ACTOR_ID, _actor_id);
    if (is_undefined(_relation)) {
        return obj_controller.disposition[_faction];
    }
    return _relation.dimensions.opinion;
}

/// @desc Writes disposition to the relation and projects the result to legacy arrays.
/// @param {Real} _faction An eFACTION value other than PLAYER.
/// @param {Real} _value Legacy disposition in the -100..100 range.
/// @returns {Bool}
function compat_disposition_set(_faction, _value) {
    if (!is_real(_value)) {
        throw $"[Compat] Disposition must be a real, got {typeof(_value)}";
    }
    var _mapped_value = clamp(_value, -100, 100);
    _compat_disposition_map_legacy_to_relation(_faction, _mapped_value);
    obj_controller.disposition[_faction] = _mapped_value;
    compat_faction_status_project(_faction);
    return true;
}

/// @desc Projects every available player-to-faction opinion to disposition[].
/// Factions without a relation retain their legacy value until M1-G seeds them.
/// @returns {Bool}
function compat_disposition_sync_all() {
    for (var faction = eFACTION.PLAYER + 1; faction < eFACTION._COUNT; faction++) {
        var _actor_id = political_faction_actor_id(faction);
        var _relation = actor_registry_get_relation(POLITICAL_PLAYER_ACTOR_ID, _actor_id);
        if (is_undefined(_relation)) {
            continue;
        }
        obj_controller.disposition[faction] = _relation.dimensions.opinion;
    }
    return true;
}

/// M1-G: turn-end integration hook for the political layer.

/// @desc Rebuilds derived relation stances at the end of a turn.
/// M1 does not simulate political actions yet; later milestones extend this hook.
/// @returns {Bool}
function political_turn_end_hook() {
    political_state_ensure();
    var _state = political_state_get();
    var _relations = _state.relations;
    for (var i = 0; i < array_length(_relations); i++) {
        var _relation = _relations[i];
        _relation.stance = political_relation_calculate_stance(_relation);
    }
    if (political_state_has_npc_data(_state)) {
        npc_offscreen_turn();
    }
    return true;
}

/// M1-E: rebuildable relation stance projection.

/// @desc Calculates the derived stance from the seven relation dimensions.
/// @param {Struct} _relation A relation with a dimensions struct.
/// @returns {String} friendly, neutral, strained, or hostile.
function political_relation_calculate_stance(_relation) {
    var _dimensions = _relation.dimensions;
    var _score = _dimensions.opinion + _dimensions.trust + _dimensions.respect - _dimensions.fear - _dimensions.hostility - _dimensions.tension;
    if (_score > 50) {
        return POLITICAL_STANCE_FRIENDLY;
    }
    if (_score > 10) {
        return POLITICAL_STANCE_NEUTRAL;
    }
    if (_score > -30) {
        return POLITICAL_STANCE_STRAINED;
    }
    return POLITICAL_STANCE_HOSTILE;
}

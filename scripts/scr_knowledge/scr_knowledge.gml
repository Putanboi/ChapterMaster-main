/// M1-E: observer-local knowledge. Each observer/fact pair has one record.

/// @desc Registers or updates an observer's knowledge of a fact.
/// @param {String} _observer_id The observer actor ID.
/// @param {String} _fact_id The observed fact ID.
/// @param {Real} _confidence Confidence in the 0..100 range.
/// @param {String} _interpretation A standard or custom interpretation.
/// @returns {Bool} False when the observer or fact does not exist.
function knowledge_set(_observer_id, _fact_id, _confidence, _interpretation) {
    if (!is_real(_confidence) || _confidence < 0 || _confidence > 100) {
        throw $"[Knowledge] Confidence must be a real in the 0..100 range, got {_confidence}";
    }
    if (!is_string(_interpretation)) {
        throw $"[Knowledge] Interpretation must be a string, got {typeof(_interpretation)}";
    }
    if (!actor_registry_exists(_observer_id) || is_undefined(fact_registry_get(_fact_id))) {
        return false;
    }

    var _index = knowledge_find_index(_observer_id, _fact_id);
    if (_index >= 0) {
        var _existing = political_state_get().knowledge[_index];
        _existing.confidence = _confidence;
        _existing.interpretation = _interpretation;
        _existing.last_updated = political_runtime_turn();
        return true;
    }

    var _entry = {
        observer_id: _observer_id,
        fact_id: _fact_id,
        confidence: _confidence,
        interpretation: _interpretation,
        last_updated: political_runtime_turn(),
    };
    political_state_validate_knowledge([_entry], "Knowledge set");

    var _state = political_state_get();
    var _knowledge = _state.knowledge;
    array_push(_knowledge, _entry);
    _state.knowledge = _knowledge;
    return true;
}

/// @desc Returns one observer's knowledge of a fact.
/// @param {String} _observer_id The observer actor ID.
/// @param {String} _fact_id The fact ID.
/// @returns {Struct|Undefined}
function knowledge_get(_observer_id, _fact_id) {
    var _index = knowledge_find_index(_observer_id, _fact_id);
    if (_index < 0) {
        return undefined;
    }
    return political_state_get().knowledge[_index];
}

/// @desc Returns all knowledge records held by one observer.
/// @param {String} _observer_id The observer actor ID.
/// @returns {Array<Struct>}
function knowledge_get_all(_observer_id) {
    var _knowledge = political_state_get().knowledge;
    var _matches = [];
    for (var i = 0; i < array_length(_knowledge); i++) {
        if (_knowledge[i].observer_id == _observer_id) {
            array_push(_matches, _knowledge[i]);
        }
    }
    return _matches;
}

/// @desc Removes one observer's knowledge of a fact.
/// @param {String} _observer_id The observer actor ID.
/// @param {String} _fact_id The fact ID.
/// @returns {Bool} False when the entry does not exist.
function knowledge_remove(_observer_id, _fact_id) {
    var _index = knowledge_find_index(_observer_id, _fact_id);
    if (_index < 0) {
        return false;
    }

    var _state = political_state_get();
    var _knowledge = _state.knowledge;
    array_delete(_knowledge, _index, 1);
    _state.knowledge = _knowledge;
    return true;
}

/// @desc Finds the unique observer/fact pair, or -1 when absent.
/// @param {String} _observer_id The observer actor ID.
/// @param {String} _fact_id The fact ID.
/// @returns {Real}
function knowledge_find_index(_observer_id, _fact_id) {
    var _knowledge = political_state_get().knowledge;
    for (var i = 0; i < array_length(_knowledge); i++) {
        var _entry = _knowledge[i];
        if (_entry.observer_id == _observer_id && _entry.fact_id == _fact_id) {
            return i;
        }
    }
    return -1;
}

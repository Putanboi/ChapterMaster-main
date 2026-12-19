/// M1-E: directed relation CRUD. Relations live in global.political_state.relations.

/// @desc Creates a directed relation between two existing actors.
/// @param {String} _from_actor_id The source actor ID.
/// @param {String} _to_actor_id The target actor ID.
/// @param {Real} _opinion Opinion dimension.
/// @param {Real} _trust Trust dimension.
/// @param {Real} _fear Fear dimension.
/// @param {Real} _respect Respect dimension.
/// @param {Real} _affinity Affinity dimension.
/// @param {Real} _hostility Hostility dimension.
/// @param {Real} _tension Tension dimension.
/// @param {Struct|Undefined} _confidence Optional per-dimension confidence; omitted values are unknown (0).
/// @param {String} _legal_status Optional legal status: recognized, unrecognized, hostile, neutral, or empty.
/// @returns {Struct} The new relation.
function relation_create(_from_actor_id, _to_actor_id, _opinion = 0, _trust = 0, _fear = 0, _respect = 0, _affinity = 0, _hostility = 0, _tension = 0, _confidence = undefined, _legal_status = "unrecognized") {
    if (!actor_registry_exists(_from_actor_id)) {
        throw $"[Relation] Unknown source actor '{_from_actor_id}'";
    }
    if (!actor_registry_exists(_to_actor_id)) {
        throw $"[Relation] Unknown target actor '{_to_actor_id}'";
    }
    if (!is_undefined(relation_get(_from_actor_id, _to_actor_id))) {
        throw $"[Relation] Directed relation '{_from_actor_id}' -> '{_to_actor_id}' already exists";
    }
    if (!is_string(_legal_status) || !array_contains(relation_legal_statuses(), _legal_status)) {
        throw $"[Relation] Invalid legal_status '{_legal_status}'";
    }

    var _dimensions = relation_normalize_value_struct({opinion: _opinion, trust: _trust, fear: _fear, respect: _respect, affinity: _affinity, hostility: _hostility, tension: _tension}, political_relation_default_dimensions(), -100, 100, "dimensions");
    if (is_undefined(_confidence)) {
        _confidence = political_relation_default_confidence();
    } else {
        _confidence = relation_normalize_value_struct(_confidence, political_relation_default_confidence(), 0, 100, "confidence");
    }

    var _relation = {
        from_actor_id: _from_actor_id,
        to_actor_id: _to_actor_id,
        dimensions: _dimensions,
        confidence: _confidence,
        stance: "",
        legal_status: _legal_status,
        treaty_ids: [],
        grievance_ids: [],
        last_interaction_turn: political_runtime_turn(),
    };
    _relation.stance = political_relation_calculate_stance(_relation);
    political_state_validate_relations([_relation], "Relation create");

    var _state = political_state_get();
    var _relations = _state.relations;
    array_push(_relations, _relation);
    _state.relations = _relations;
    return _relation;
}

/// @desc Returns a directed relation.
/// @param {String} _from_actor_id The source actor ID.
/// @param {String} _to_actor_id The target actor ID.
/// @returns {Struct|Undefined}
function relation_get(_from_actor_id, _to_actor_id) {
    return actor_registry_get_relation(_from_actor_id, _to_actor_id);
}

/// @desc Applies a partial update and rebuilds stance from the resulting dimensions.
/// @param {String} _from_actor_id The source actor ID.
/// @param {String} _to_actor_id The target actor ID.
/// @param {Struct} _data Fields: dimensions?, confidence?, legal_status?, treaty_ids?, grievance_ids?.
/// @returns {Bool} False when the relation does not exist.
function relation_update(_from_actor_id, _to_actor_id, _data) {
    var _relation = relation_get(_from_actor_id, _to_actor_id);
    if (is_undefined(_relation)) {
        return false;
    }
    if (!is_struct(_data)) {
        throw $"[Relation] Update expected a struct, got {typeof(_data)}";
    }

    var _allowed = [
        "dimensions",
        "confidence",
        "legal_status",
        "treaty_ids",
        "grievance_ids",
    ];
    var _names = struct_get_names(_data);
    for (var i = 0; i < array_length(_names); i++) {
        if (!array_contains(_allowed, _names[i])) {
            throw $"[Relation] Unknown or derived update field '{_names[i]}'";
        }
    }

    var _dimensions = _relation.dimensions;
    if (struct_exists(_data, "dimensions")) {
        _dimensions = relation_normalize_value_struct(_data.dimensions, _dimensions, -100, 100, "dimensions");
    }
    var _confidence = _relation.confidence;
    if (struct_exists(_data, "confidence")) {
        _confidence = relation_normalize_value_struct(_data.confidence, _confidence, 0, 100, "confidence");
    }

    var _has_legal_status = struct_exists(_relation, "legal_status");
    var _legal_status = _has_legal_status ? _relation.legal_status : "unrecognized";
    if (struct_exists(_data, "legal_status")) {
        if (!is_string(_data.legal_status) || !array_contains(relation_legal_statuses(), _data.legal_status)) {
            throw $"[Relation] Invalid legal_status '{_data.legal_status}'";
        }
        _legal_status = _data.legal_status;
        _has_legal_status = true;
    }

    var _treaty_ids = _relation.treaty_ids;
    if (struct_exists(_data, "treaty_ids")) {
        political_state_validate_string_array(_data, "treaty_ids", "Relation update");
        _treaty_ids = variable_clone(_data.treaty_ids);
    }
    var _grievance_ids = _relation.grievance_ids;
    if (struct_exists(_data, "grievance_ids")) {
        political_state_validate_string_array(_data, "grievance_ids", "Relation update");
        _grievance_ids = variable_clone(_data.grievance_ids);
    }

    _relation.dimensions = _dimensions;
    _relation.confidence = _confidence;
    _relation.stance = political_relation_calculate_stance(_relation);
    if (_has_legal_status) {
        _relation.legal_status = _legal_status;
    }
    _relation.treaty_ids = _treaty_ids;
    _relation.grievance_ids = _grievance_ids;
    _relation.last_interaction_turn = political_runtime_turn();
    return true;
}

/// @desc Deletes only the specified directed relation.
/// @param {String} _from_actor_id The source actor ID.
/// @param {String} _to_actor_id The target actor ID.
/// @returns {Bool} False when the relation does not exist.
function relation_destroy(_from_actor_id, _to_actor_id) {
    var _state = political_state_get();
    var _relations = _state.relations;
    for (var i = 0; i < array_length(_relations); i++) {
        var _relation = _relations[i];
        if (_relation.from_actor_id == _from_actor_id && _relation.to_actor_id == _to_actor_id) {
            array_delete(_relations, i, 1);
            _state.relations = _relations;
            return true;
        }
    }
    return false;
}

/// @desc Sets the legal status used by the faction status projection.
/// @param {String} _from_actor_id The source actor ID.
/// @param {String} _to_actor_id The target actor ID.
/// @param {String} _legal_status recognized, unrecognized, hostile, neutral, or empty.
/// @returns {Bool} False when the relation does not exist.
function relation_set_legal_status(_from_actor_id, _to_actor_id, _legal_status) {
    return relation_update(_from_actor_id, _to_actor_id, {legal_status: _legal_status});
}

/// @desc Merges and validates a dimension or confidence struct.
/// @param {Struct} _values The supplied values.
/// @param {Struct} _base The complete current or default values.
/// @param {Real} _minimum Minimum accepted value.
/// @param {Real} _maximum Maximum accepted value.
/// @param {String} _label Error context label.
/// @returns {Struct} A complete normalized struct.
function relation_normalize_value_struct(_values, _base, _minimum, _maximum, _label) {
    if (!is_struct(_values)) {
        throw $"[Relation] {_label} must be a struct, got {typeof(_values)}";
    }

    var _normalized = variable_clone(_base);
    var _dimensions = political_relation_dimensions();
    var _names = struct_get_names(_values);
    for (var i = 0; i < array_length(_names); i++) {
        var _dimension = _names[i];
        if (!array_contains(_dimensions, _dimension)) {
            throw $"[Relation] Unknown {_label} dimension '{_dimension}'";
        }
        var _value = _values[$ _dimension];
        if (!is_real(_value) || _value < _minimum || _value > _maximum) {
            throw $"[Relation] {_label}.{_dimension} must be a real in the {_minimum}..{_maximum} range";
        }
        _normalized[$ _dimension] = _value;
    }
    return _normalized;
}

/// @desc Returns the legal statuses accepted by relations.
/// @returns {Array<String>}
function relation_legal_statuses() {
    static _statuses = [
        "recognized",
        "unrecognized",
        "hostile",
        "neutral",
        "",
    ];
    return _statuses;
}

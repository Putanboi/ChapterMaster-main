/// M1-E: shared fact registry. Facts are plain records in global.political_state.facts.

/// @desc Creates a fact in the global registry.
/// @param {Struct} _data Fields: scope, subject_id, content, source_actor, fact_id?, source_turn?, confirmed?.
/// @returns {String} The generated fact ID.
function fact_registry_create(_data) {
    if (!is_struct(_data)) {
        throw $"[Fact] Create expected a struct, got {typeof(_data)}";
    }
    var _required_fields = ["scope", "subject_id", "content", "source_actor"];
    for (var i = 0; i < array_length(_required_fields); i++) {
        if (!struct_exists(_data, _required_fields[i])) {
            throw $"[Fact] Create: missing required field '{_required_fields[i]}'";
        }
    }

    var _source_turn = political_runtime_turn();
    if (struct_exists(_data, "source_turn")) {
        _source_turn = _data.source_turn;
    }
    var _confirmed = false;
    if (struct_exists(_data, "confirmed")) {
        _confirmed = _data.confirmed;
    }

    var _state = political_state_get();
    var _fact_id = fact_registry_generate_id(_data, _state.facts);
    if (struct_exists(_data, "fact_id") && fact_registry_array_find_index(_state.facts, _fact_id) >= 0) {
        throw $"[Fact] Duplicate fact_id '{_fact_id}'";
    }
    var _fact = {
        fact_id: _fact_id,
        scope: _data.scope,
        subject_id: _data.subject_id,
        confirmed: _confirmed,
        content: _data.content,
        source_turn: _source_turn,
        source_actor: _data.source_actor,
    };
    political_state_validate_facts([_fact], "Fact create");
    _fact = political_state_clone_plain(_fact, "Fact create");

    var _facts = _state.facts;
    array_push(_facts, _fact);
    _state.facts = _facts;
    return _fact.fact_id;
}

/// @desc Returns a fact by ID.
/// @param {String} _fact_id The fact ID.
/// @returns {Struct|Undefined}
function fact_registry_get(_fact_id) {
    var _index = fact_registry_find_index(_fact_id);
    if (_index < 0) {
        return undefined;
    }
    return political_state_get().facts[_index];
}

/// @desc Returns the array index of a fact, or -1 when absent.
/// @param {String} _fact_id The fact ID.
/// @returns {Real}
function fact_registry_find_index(_fact_id) {
    var _facts = political_state_get().facts;
    for (var i = 0; i < array_length(_facts); i++) {
        if (_facts[i].fact_id == _fact_id) {
            return i;
        }
    }
    return -1;
}

/// @desc Returns an explicit unique ID or builds an unused scoped fact ID.
/// @param {Struct} _data The fact payload.
/// @param {Array<Struct>} _facts The current fact array.
/// @returns {String}
function fact_registry_generate_id(_data, _facts) {
    if (struct_exists(_data, "fact_id")) {
        return _data.fact_id;
    }

    var _scope = struct_exists(_data, "scope") ? _data.scope : "";
    var _subject_id = struct_exists(_data, "subject_id") ? _data.subject_id : "";
    var _base = string(_scope) + ":" + string(_subject_id);
    if (struct_exists(_data, "content") && is_struct(_data.content)
        && struct_exists(_data.content, "type") && is_string(_data.content.type) && _data.content.type != "") {
        _base += ":" + _data.content.type;
    }
    var _candidate = _base;
    var _suffix = 2;
    while (fact_registry_array_find_index(_facts, _candidate) >= 0) {
        _candidate = _base + ":" + string(_suffix);
        _suffix++;
    }
    return _candidate;
}

/// @desc Finds a fact ID in a supplied array without reading global state.
/// @param {Array<Struct>} _facts The fact array.
/// @param {String} _fact_id The fact ID.
/// @returns {Real}
function fact_registry_array_find_index(_facts, _fact_id) {
    for (var i = 0; i < array_length(_facts); i++) {
        if (_facts[i].fact_id == _fact_id) {
            return i;
        }
    }
    return -1;
}

/// @desc Finds facts matching every supplied filter field.
/// @param {Struct} _filter Supported fields: scope, subject_id, confirmed.
/// @returns {Array<String>} Matching fact IDs.
function fact_registry_find(_filter) {
    if (!is_struct(_filter)) {
        throw $"[Fact] Query filter must be a struct, got {typeof(_filter)}";
    }
    fact_registry_validate_filter(_filter);

    var _facts = political_state_get().facts;
    var _matches = [];
    for (var i = 0; i < array_length(_facts); i++) {
        var _fact = _facts[i];
        if (struct_exists(_filter, "scope") && _fact.scope != _filter.scope) {
            continue;
        }
        if (struct_exists(_filter, "subject_id") && _fact.subject_id != _filter.subject_id) {
            continue;
        }
        if (struct_exists(_filter, "confirmed") && _fact.confirmed != _filter.confirmed) {
            continue;
        }
        array_push(_matches, _fact.fact_id);
    }
    return _matches;
}

/// @desc Validates fact query keys and values.
/// @param {Struct} _filter The query filter.
/// @returns {Bool}
function fact_registry_validate_filter(_filter) {
    var _names = struct_get_names(_filter);
    for (var i = 0; i < array_length(_names); i++) {
        var _field = _names[i];
        var _value = _filter[$ _field];
        switch (_field) {
            case "scope":
                if (!array_contains(political_fact_scopes(), _value)) {
                    throw $"[Fact] Query filter scope '{_value}' is not supported";
                }
                break;
            case "subject_id":
                if (!is_string(_value)) {
                    throw "[Fact] Query filter subject_id must be a string";
                }
                break;
            case "confirmed":
                if (!is_bool(_value)) {
                    throw "[Fact] Query filter confirmed must be a bool";
                }
                break;
            default:
                throw $"[Fact] Unknown query filter '{_field}'";
        }
    }
    return true;
}

/// @desc Applies a partial update to an existing fact. Fact IDs are stable.
/// @param {String} _fact_id The fact ID.
/// @param {Struct} _data Fields to change.
/// @returns {Bool} False when the fact does not exist.
function fact_registry_update(_fact_id, _data) {
    var _fact = fact_registry_get(_fact_id);
    if (is_undefined(_fact)) {
        return false;
    }
    if (!is_struct(_data)) {
        throw $"[Fact] Update expected a struct, got {typeof(_data)}";
    }
    if (struct_exists(_data, "fact_id") && _data.fact_id != _fact_id) {
        throw $"[Fact] '{_fact_id}' cannot be renamed: fact IDs are stable";
    }

    var _updated = variable_clone(_fact);
    var _allowed = [
        "scope",
        "subject_id",
        "confirmed",
        "content",
        "source_turn",
        "source_actor",
    ];
    var _names = struct_get_names(_data);
    for (var i = 0; i < array_length(_names); i++) {
        var _field = _names[i];
        if (_field == "fact_id") {
            continue;
        }
        if (!array_contains(_allowed, _field)) {
            throw $"[Fact] Unknown update field '{_field}'";
        }
        _updated[$ _field] = _data[$ _field];
    }
    political_state_validate_facts([_updated], $"Fact '{_fact_id}'");
    _updated = political_state_clone_plain(_updated, $"Fact '{_fact_id}'");

    _names = struct_get_names(_updated);
    for (var n = 0; n < array_length(_names); n++) {
        _fact[$ _names[n]] = _updated[$ _names[n]];
    }
    return true;
}

/// @desc Deletes a fact when no knowledge or actor memory references it.
/// @param {String} _fact_id The fact ID.
/// @returns {Bool} False when absent or still referenced.
function fact_registry_destroy(_fact_id) {
    var _index = fact_registry_find_index(_fact_id);
    if (_index < 0) {
        return false;
    }

    var _state = political_state_get();
    var _knowledge = _state.knowledge;
    for (var i = 0; i < array_length(_knowledge); i++) {
        if (_knowledge[i].fact_id == _fact_id) {
            return false;
        }
    }
    for (var a = 0; a < array_length(_state.actors); a++) {
        if (array_contains(_state.actors[a].memory_fact_ids, _fact_id)) {
            return false;
        }
    }

    var _facts = _state.facts;
    array_delete(_facts, _index, 1);
    _state.facts = _facts;
    return true;
}

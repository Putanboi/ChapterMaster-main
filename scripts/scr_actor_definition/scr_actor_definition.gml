/// M1-B: actor definition, normalization, and structural validation.
/// Actors are plain data with no `economy` payload (reserved for M2).

#macro ACTOR_TYPE_PLAYER_CHAPTER "player_chapter"
#macro ACTOR_TYPE_NPC_CHAPTER "npc_chapter"
#macro ACTOR_TYPE_IMPERIAL_AUTHORITY "imperial_authority"
#macro ACTOR_TYPE_GOVERNOR "governor"
#macro ACTOR_TYPE_FLEET "fleet"
#macro ACTOR_TYPE_INSTITUTION "institution"
#macro ACTOR_TYPE_WARBAND "warband"
#macro ACTOR_TYPE_COMPATIBILITY_MACRO "compatibility_macro"

/// @desc Returns the actor types accepted by the M1 schema.
/// `compatibility_macro` is the projection that the legacy migration creates.
/// @returns {Array<String>}
function actor_definition_types() {
    static _types = [
        ACTOR_TYPE_PLAYER_CHAPTER,
        ACTOR_TYPE_NPC_CHAPTER,
        ACTOR_TYPE_IMPERIAL_AUTHORITY,
        ACTOR_TYPE_GOVERNOR,
        ACTOR_TYPE_FLEET,
        ACTOR_TYPE_INSTITUTION,
        ACTOR_TYPE_WARBAND,
        ACTOR_TYPE_COMPATIBILITY_MACRO,
    ];
    return _types;
}

/// @desc Returns true when the value is an accepted actor type.
/// @param {Any} _actor_type The value to test.
/// @returns {Bool}
function actor_definition_type_is_valid(_actor_type) {
    return is_string(_actor_type) && array_contains(actor_definition_types(), _actor_type);
}

/// @desc Returns the fields an M1 actor may carry; `economy` is deliberately absent.
/// @returns {Array<String>}
function actor_definition_fields() {
    static _fields = [
        "actor_id",
        "actor_type",
        "faction_ref",
        "display_name",
        "status",
        "home_system_id",
        "capabilities",
        "relations",
        "memory_fact_ids",
        "goals",
        "tags",
        "destroyed_turn",
    ];
    return _fields;
}

/// @desc Returns a field value, or the default when the field is absent.
/// @param {Struct} _data The actor payload.
/// @param {String} _field The field name.
/// @param {Any} _default The value used when the field is absent.
/// @returns {Any}
function actor_definition_optional(_data, _field, _default) {
    if (!struct_exists(_data, _field)) {
        return _default;
    }
    return _data[$ _field];
}

/// @desc Converts a display name into a lowercase ASCII identifier fragment.
/// @param {String} _value The display name.
/// @returns {String}
function actor_definition_slug(_value) {
    var _lower = string_lower(_value);
    var _result = "";
    var _last_was_separator = false;
    for (var i = 1; i <= string_length(_lower); i++) {
        var _char = string_char_at(_lower, i);
        var _code = ord(_char);
        var _is_letter = (_code >= 97 && _code <= 122);
        var _is_digit = (_code >= 48 && _code <= 57);
        if (_is_letter || _is_digit) {
            _result += _char;
            _last_was_separator = false;
        } else if (!_last_was_separator && _result != "") {
            _result += "_";
            _last_was_separator = true;
        }
    }
    while (string_length(_result) > 0 && string_char_at(_result, string_length(_result)) == "_") {
        _result = string_delete(_result, string_length(_result), 1);
    }
    return _result == "" ? "unknown" : _result;
}

/// @desc Builds the base actor ID for a type and display name.
/// The registry appends a numeric suffix when the base ID is already taken.
/// @param {String} _actor_type A valid actor type.
/// @param {String} _display_name The display name used for the slug.
/// @returns {String}
function actor_definition_generate_id(_actor_type, _display_name) {
    return _actor_type + "_" + actor_definition_slug(_display_name);
}

/// @desc Builds the normalized actor struct, validating the raw payload first.
/// Optional fields receive their M1 defaults; `economy` is never carried over.
/// @param {Struct} _data Raw actor fields.
/// @param {String} _context Error context prefix.
/// @returns {Struct}
function actor_definition_create(_data, _context = "Actor") {
    actor_definition_validate(_data, _context);
    var _status = actor_definition_optional(_data, "status", POLITICAL_STATUS_ACTIVE);
    var _home_system_id = actor_definition_optional(_data, "home_system_id", "");
    var _capabilities = actor_definition_optional(_data, "capabilities", {});
    var _relations = actor_definition_optional(_data, "relations", []);
    var _memory_fact_ids = actor_definition_optional(_data, "memory_fact_ids", []);
    var _goals = actor_definition_optional(_data, "goals", []);
    var _tags = actor_definition_optional(_data, "tags", []);
    var _actor = {
        actor_id: _data.actor_id,
        actor_type: _data.actor_type,
        faction_ref: _data.faction_ref,
        display_name: _data.display_name,
        status: _status,
        home_system_id: _home_system_id,
        capabilities: _capabilities,
        relations: _relations,
        memory_fact_ids: _memory_fact_ids,
        goals: _goals,
        tags: _tags,
    };
    if (struct_exists(_data, "destroyed_turn")) {
        _actor.destroyed_turn = _data.destroyed_turn;
    }
    // Struct fields are references, so copy them: the registry must own its records.
    return political_state_clone_plain(_actor, _context);
}

/// @desc Copies an actor and overlays the supplied changes, keeping the stable ID.
/// @param {Struct} _actor The current actor record.
/// @param {Struct} _data The fields to change.
/// @returns {Struct}
function actor_definition_merge(_actor, _data) {
    var _merged = variable_clone(_actor);
    var _names = struct_get_names(_data);
    for (var i = 0; i < array_length(_names); i++) {
        _merged[$ _names[i]] = _data[$ _names[i]];
    }
    _merged.actor_id = _actor.actor_id;
    return _merged;
}

/// @desc Validates one actor record, returning true or throwing with the failing path.
/// The field rules mirror political_state_validate_actors() so a registry actor always
/// survives political_save_write().
/// @param {Struct} _data The actor record.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function actor_definition_validate(_data, _context = "Actor") {
    if (!is_struct(_data)) {
        throw $"[Actor] {_context}: expected a struct, got {typeof(_data)}";
    }

    actor_definition_validate_fields(_data, _context);
    actor_definition_validate_id(_data, _context);

    if (!struct_exists(_data, "actor_type")) {
        throw $"[Actor] {_context}: missing required field 'actor_type'";
    }
    if (!actor_definition_type_is_valid(_data.actor_type)) {
        throw $"[Actor] {_context}: invalid actor_type '{_data.actor_type}'";
    }

    if (!struct_exists(_data, "faction_ref") || !is_numeric(_data.faction_ref)) {
        throw $"[Actor] {_context}: faction_ref must be numeric";
    }
    if (_data.faction_ref < 0 || _data.faction_ref >= eFACTION._COUNT) {
        throw $"[Actor] {_context}: faction_ref {_data.faction_ref} is outside eFACTION range";
    }

    if (!struct_exists(_data, "display_name") || !is_string(_data.display_name) || _data.display_name == "") {
        throw $"[Actor] {_context}: display_name must be a non-empty string";
    }

    if (struct_exists(_data, "status") && !array_contains(political_actor_statuses(), _data.status)) {
        throw $"[Actor] {_context}: invalid status '{_data.status}'";
    }

    if (struct_exists(_data, "home_system_id") && !is_string(_data.home_system_id)) {
        throw $"[Actor] {_context}: home_system_id must be a string";
    }

    if (struct_exists(_data, "capabilities")) {
        actor_definition_validate_capabilities(_data.capabilities, $"{_context}.capabilities");
    }

    var _array_fields = ["relations", "memory_fact_ids", "goals", "tags"];
    for (var i = 0; i < array_length(_array_fields); i++) {
        if (struct_exists(_data, _array_fields[i])) {
            actor_definition_validate_string_array(_data, _array_fields[i], _context);
        }
    }

    if (struct_exists(_data, "destroyed_turn") && !is_real(_data.destroyed_turn)) {
        throw $"[Actor] {_context}: destroyed_turn must be a real";
    }
    return true;
}

/// @desc Rejects unknown actor fields and any non-empty economy payload.
/// @param {Struct} _data The actor record.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function actor_definition_validate_fields(_data, _context) {
    var _names = struct_get_names(_data);
    for (var i = 0; i < array_length(_names); i++) {
        var _field = _names[i];
        if (array_contains(actor_definition_fields(), _field)) {
            continue;
        }
        // The legacy migration writes `economy` as an empty struct; carrying data there is M2 work.
        if (_field == "economy") {
            if (is_struct(_data.economy) && array_length(struct_get_names(_data.economy)) == 0) {
                continue;
            }
            throw $"[Actor] {_context}.economy: reserved for M2; M1 actors carry no economy data";
        }
        throw $"[Actor] {_context}: unknown field '{_field}'";
    }
    return true;
}

/// @desc Validates that actor_id is a non-empty lowercase identifier.
/// @param {Struct} _data The actor record.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function actor_definition_validate_id(_data, _context) {
    if (!struct_exists(_data, "actor_id")) {
        throw $"[Actor] {_context}: missing required field 'actor_id'";
    }
    var _actor_id = _data.actor_id;
    if (!is_string(_actor_id) || _actor_id == "") {
        throw $"[Actor] {_context}: actor_id must be a non-empty string";
    }
    // IDs feed relation pair keys ("from|to") and save lookups, so the charset is restricted.
    for (var i = 1; i <= string_length(_actor_id); i++) {
        var _code = ord(string_char_at(_actor_id, i));
        var _is_digit = (_code >= 48 && _code <= 57);
        var _is_lowercase = (_code >= 97 && _code <= 122);
        if (!(_is_digit || _is_lowercase || _code == 95)) {
            throw $"[Actor] {_context}: actor_id '{_actor_id}' must use lowercase ASCII letters, digits, and underscores";
        }
    }
    return true;
}

/// @desc Validates that capabilities is a struct of real values.
/// @param {Struct} _capabilities The capabilities payload.
/// @param {String} _path Error context prefix.
/// @returns {Bool}
function actor_definition_validate_capabilities(_capabilities, _path) {
    if (!is_struct(_capabilities)) {
        throw $"[Actor] {_path}: expected a struct";
    }
    var _names = struct_get_names(_capabilities);
    for (var i = 0; i < array_length(_names); i++) {
        if (!is_real(_capabilities[$ _names[i]])) {
            throw $"[Actor] {_path}.{_names[i]}: expected a real";
        }
    }
    return true;
}

/// @desc Validates that a field is an array of strings.
/// @param {Struct} _struct The containing actor.
/// @param {String} _field The field name.
/// @param {String} _path Error context prefix.
/// @returns {Bool}
function actor_definition_validate_string_array(_struct, _field, _path) {
    var _values = _struct[$ _field];
    if (!is_array(_values)) {
        throw $"[Actor] {_path}.{_field}: expected an array of strings";
    }
    for (var i = 0; i < array_length(_values); i++) {
        if (!is_string(_values[i])) {
            throw $"[Actor] {_path}.{_field}[{i}]: expected a string";
        }
    }
    return true;
}

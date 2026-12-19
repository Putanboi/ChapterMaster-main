/// M1-G: pre-gameplay validation for actor definitions.

/// @desc Validates one definition without mutating political state.
/// @param {Struct} _definition Actor definition payload.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function definition_validate(_definition, _context = "Definition") {
    return actor_definition_validate(_definition, _context);
}

/// @desc Validates a batch of definitions, rejecting duplicate actor IDs.
/// @param {Array<Struct>} _definitions Definitions to validate.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function definition_validate_many(_definitions, _context = "Definitions") {
    if (!is_array(_definitions)) {
        throw $"[Definition] {_context}: expected an array, got {typeof(_definitions)}";
    }

    var _seen_ids = {};
    for (var i = 0; i < array_length(_definitions); i++) {
        var _definition = _definitions[i];
        var _path = $"{_context}[{i}]";
        definition_validate(_definition, _path);
        var _actor_id = _definition.actor_id;
        if (struct_exists(_seen_ids, _actor_id)) {
            throw $"[Definition] {_path}: duplicate actor_id '{_actor_id}'";
        }
        _seen_ids[$ _actor_id] = true;
    }
    return true;
}

/// @desc Validates the reference Player, NPC Chapter, and Imperial Authority definitions.
/// @returns {Bool}
function definition_validate_examples() {
    return definition_validate_many([
        actor_definition_example_player(),
        actor_definition_example_npc_chapter(),
        actor_definition_example_imperial_authority(),
    ], "Actor definition examples");
}

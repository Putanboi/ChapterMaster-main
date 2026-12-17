/// M1-B: actor registry CRUD. Actors live in global.political_state.actors.
/// Destroyed actors are tombstoned (status + destroyed_turn), never removed, so relation,
/// fact, and ownership references keep resolving to a valid actor ID.

/// @desc Compares two actor IDs in ascending ordinal order.
/// @param {String} _a Left ID.
/// @param {String} _b Right ID.
/// @returns {Real}
function actor_registry_compare_ids(_a, _b) {
    if (_a < _b) {
        return -1;
    }
    if (_a > _b) {
        return 1;
    }
    return 0;
}

/// @desc Creates an actor, generating a unique ID when the payload omits one.
/// @param {Struct} _data Actor fields; see actor_definition_validate().
/// @returns {String} The new actor ID.
function actor_registry_create(_data) {
    if (!is_struct(_data)) {
        throw $"[Actor] Create expected a struct, got {typeof(_data)}";
    }

    var _payload = _data;
    if (!struct_exists(_payload, "actor_id")) {
        _payload = variable_clone(_data);
        _payload.actor_id = actor_registry_generate_id(_data);
    }

    var _actor = actor_definition_create(_payload);
    if (actor_registry_exists(_actor.actor_id)) {
        throw $"[Actor] Duplicate actor_id '{_actor.actor_id}': IDs are never reused";
    }

    var _state = political_state_get();
    var _actors = _state.actors;
    array_push(_actors, _actor);
    _state.actors = _actors;

    LOGGER.debug($"Actor created: {_actor.actor_id} ({_actor.actor_type})");
    return _actor.actor_id;
}

/// @desc Builds an unused actor ID from the payload type and display name.
/// @param {Struct} _data The actor payload.
/// @returns {String}
function actor_registry_generate_id(_data) {
    if (!struct_exists(_data, "actor_type") || !actor_definition_type_is_valid(_data.actor_type)) {
        throw "[Actor] actor_type must be a valid type when actor_id is omitted";
    }
    if (!struct_exists(_data, "display_name") || !is_string(_data.display_name) || _data.display_name == "") {
        throw "[Actor] display_name must be a non-empty string when actor_id is omitted";
    }

    var _base = actor_definition_generate_id(_data.actor_type, _data.display_name);
    var _candidate = _base;
    var _suffix = 2;
    while (actor_registry_exists(_candidate)) {
        _candidate = _base + "_" + string(_suffix);
        _suffix++;
    }
    return _candidate;
}

/// @desc Applies a partial update to an existing actor and revalidates the whole record.
/// The live struct is mutated in place so other references keep pointing at it.
/// @param {String} _actor_id The actor to update.
/// @param {Struct} _data The fields to change.
/// @returns {Bool} False when the actor does not exist.
function actor_registry_update(_actor_id, _data) {
    var _actor = actor_registry_get(_actor_id);
    if (is_undefined(_actor)) {
        return false;
    }
    if (_actor.status == POLITICAL_STATUS_DESTROYED) {
        throw $"[Actor] '{_actor_id}' is a tombstone; destroyed actors cannot be updated";
    }
    if (!is_struct(_data)) {
        throw $"[Actor] Update expected a struct, got {typeof(_data)}";
    }
    if (struct_exists(_data, "actor_id") && _data.actor_id != _actor_id) {
        throw $"[Actor] '{_actor_id}' cannot be renamed to '{_data.actor_id}': actor IDs are stable";
    }
    if (struct_exists(_data, "status") && _data.status == POLITICAL_STATUS_DESTROYED) {
        throw $"[Actor] '{_actor_id}' must be tombstoned with actor_registry_destroy()";
    }

    var _validated = actor_definition_create(actor_definition_merge(_actor, _data), $"Actor '{_actor_id}'");
    var _names = struct_get_names(_validated);
    for (var i = 0; i < array_length(_names); i++) {
        _actor[$ _names[i]] = _validated[$ _names[i]];
    }
    return true;
}

/// @desc Tombstones an actor: sets status to destroyed and stamps destroyed_turn.
/// The record stays in the array so relations, facts, and ownership remain valid.
/// @param {String} _actor_id The actor to destroy.
/// @returns {Bool} False when the actor is missing or already destroyed.
function actor_registry_destroy(_actor_id) {
    var _actor = actor_registry_get(_actor_id);
    if (is_undefined(_actor)) {
        return false;
    }
    if (_actor.status == POLITICAL_STATUS_DESTROYED) {
        return false;
    }

    _actor.status = POLITICAL_STATUS_DESTROYED;
    _actor.destroyed_turn = political_runtime_turn();

    LOGGER.info($"Actor tombstoned: {_actor_id} at turn {_actor.destroyed_turn}");
    return true;
}

/// @desc Alias for the M1 plan wording; identical to actor_registry_destroy().
/// @param {String} _actor_id The actor to destroy.
/// @returns {Bool}
function actor_registry_delete(_actor_id) {
    return actor_registry_destroy(_actor_id);
}

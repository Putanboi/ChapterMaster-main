/// M1-B: actor serialization into GameSave.Political.actors.
/// Snapshots are validated plain data ordered by actor_id, so save output is deterministic.
/// political_save_write() embeds global.political_state.actors directly; these helpers produce
/// and consume the canonical array for that section.

/// @desc Compares two actor records by stable actor ID.
/// @param {Struct} _a Left actor.
/// @param {Struct} _b Right actor.
/// @returns {Real}
function actor_persistence_compare_actors(_a, _b) {
    return actor_registry_compare_ids(_a.actor_id, _b.actor_id);
}

/// @desc Returns a validated, deterministically ordered copy of the registry.
/// @returns {Array<Struct>}
function actor_persistence_serialize() {
    var _source = political_state_get().actors;
    var _actors = [];
    for (var i = 0; i < array_length(_source); i++) {
        // create() validates and deep-copies, so the snapshot cannot alias live state.
        array_push(_actors, actor_definition_create(_source[i], $"Political.actors[{i}]"));
    }
    array_sort(_actors, actor_persistence_compare_actors);
    return _actors;
}

/// @desc Replaces the registry contents with a validated actor array.
/// Duplicate IDs are rejected because IDs are never reused.
/// @param {Array<Struct>} _actors_array The persisted actors.
/// @returns {Bool}
function actor_persistence_deserialize(_actors_array) {
    if (!is_array(_actors_array)) {
        throw $"[Actor] Deserialize expected an array, got {typeof(_actors_array)}";
    }

    var _actors = [];
    var _seen_ids = {};
    for (var i = 0; i < array_length(_actors_array); i++) {
        var _path = $"Political.actors[{i}]";
        var _actor = actor_definition_create(_actors_array[i], _path);
        if (struct_exists(_seen_ids, _actor.actor_id)) {
            throw $"[Actor] {_path}: duplicate actor_id '{_actor.actor_id}'";
        }
        _seen_ids[$ _actor.actor_id] = true;
        array_push(_actors, _actor);
    }
    array_sort(_actors, actor_persistence_compare_actors);

    var _state = political_state_get();
    _state.actors = _actors;

    LOGGER.info($"Actor registry loaded: {array_length(_actors)} actors");
    return true;
}

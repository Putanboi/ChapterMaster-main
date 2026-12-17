/// M1-C: ownership registry keyed by durable system IDs.
/// The registry lives in `global.political_state.ownership`, the same collection
/// M1-A already validates and persists. Entries are plain data: actor IDs, never
/// faction numbers or instance references.

/// @desc Returns the ownership entry of a system, creating an empty one when absent.
/// @param {String} _system_id Durable system ID.
/// @returns {Struct}
function territory_ownership_get(_system_id) {
    territory_validate_system_id(_system_id);
    var _ownership = political_state_get().ownership;
    if (struct_exists(_ownership, _system_id)) {
        return _ownership[$ _system_id];
    }
    var _entry = {
        system_id: _system_id,
        system_owner_actor_id: "",
        planet_owner_actor_id: {},
        planet_controller_actor_id: {},
        planet_occupant_actor_id: {},
        recognized_by: [],
        contested: false,
        last_transfer_turn: 0,
    };
    _ownership[$ _system_id] = _entry;
    return _entry;
}

/// @desc Returns the ownership entry of a system without creating it.
/// @param {String} _system_id Durable system ID.
/// @returns {Struct|Undefined}
function territory_ownership_find(_system_id) {
    territory_validate_system_id(_system_id);
    var _ownership = political_state_get().ownership;
    if (!struct_exists(_ownership, _system_id)) {
        return undefined;
    }
    return _ownership[$ _system_id];
}

/// @desc Returns the owner actor ID of one planet, or "" when unowned.
/// @param {String} _system_id Durable system ID.
/// @param {String} _planet_key Canonical 0-based planet key.
/// @returns {String}
function territory_owner_get(_system_id, _planet_key) {
    var _entry = territory_ownership_find(_system_id);
    if (is_undefined(_entry) || !struct_exists(_entry.planet_owner_actor_id, _planet_key)) {
        return "";
    }
    return _entry.planet_owner_actor_id[$ _planet_key];
}

/// @desc Sets the owner actor ID of one planet and stamps last_transfer_turn.
/// Internal write primitive: gameplay must go through territory_transfer().
/// @param {String} _system_id Durable system ID.
/// @param {String} _planet_key Canonical 0-based planet key.
/// @param {String} _actor_id Active actor ID.
/// @returns {Bool}
function territory_owner_set(_system_id, _planet_key, _actor_id) {
    territory_validate_system_id(_system_id);
    if (territory_planet_key_index(_system_id, _planet_key) < 0) {
        throw $"[Territory] planet key '{_planet_key}' cannot belong to system '{_system_id}'";
    }
    if (!territory_owner_validate(_actor_id)) {
        throw $"[Territory] '{_actor_id}' is not an active actor and cannot own territory";
    }
    var _entry = territory_ownership_get(_system_id);
    _entry.planet_owner_actor_id[$ _planet_key] = _actor_id;
    _entry.last_transfer_turn = political_runtime_turn();
    return true;
}

/// @desc Returns the system owner actor ID, deriving it from the capital planet
/// (key "0") when no explicit system owner is stored.
/// @param {String} _system_id Durable system ID.
/// @returns {String}
function territory_system_owner_get(_system_id) {
    var _entry = territory_ownership_find(_system_id);
    if (is_undefined(_entry)) {
        return "";
    }
    if (_entry.system_owner_actor_id != "") {
        return _entry.system_owner_actor_id;
    }
    return territory_owner_get(_system_id, location_planet_key(0));
}

/// @desc Returns true when the actor exists in the registry and is active.
/// @param {String} _actor_id The actor ID to validate.
/// @returns {Bool}
function territory_owner_validate(_actor_id) {
    if (!is_string(_actor_id) || _actor_id == "") {
        return false;
    }
    var _actor = actor_registry_get(_actor_id);
    if (is_undefined(_actor)) {
        return false;
    }
    return _actor.status == POLITICAL_STATUS_ACTIVE;
}

/// @desc Returns the 0-based index a planet key denotes inside a system, or -1 when
/// the key is malformed or outside the linked star's planet count. Without a live
/// star the whole supported range applies.
/// @param {String} _system_id Durable system ID.
/// @param {String} _planet_key The key to check.
/// @returns {Real}
function territory_planet_key_index(_system_id, _planet_key) {
    var _index = location_planet_key_index(_planet_key);
    if (_index < 0) {
        return -1;
    }
    var _max_index = PLANET_ARRAY_SIZE - 2;
    var _star = location_find_star_by_system_id(_system_id);
    if (_star != noone) {
        _max_index = _star.planets - 1;
    }
    return _index <= _max_index ? _index : -1;
}

/// @desc Validates that a system ID is a usable key.
/// @param {String} _system_id The ID to validate.
/// @returns {Bool}
function territory_validate_system_id(_system_id) {
    if (!is_string(_system_id) || _system_id == "") {
        throw "[Territory] system_id must be a non-empty string";
    }
    return true;
}

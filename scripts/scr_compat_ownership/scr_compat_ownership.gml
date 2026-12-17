/// M1-C: compatibility projection from the ownership registry to legacy arrays.
/// The ownership registry (actor IDs) is the authority; `obj_star.p_owner`
/// (faction numbers) is a read-only legacy projection. The direction is one-way:
/// territory_transfer() is the only writer of ownership, and nothing here ever
/// reads p_owner back into it.

/// @desc Returns the eFACTION value of an actor, or 0 when the actor is absent.
/// @param {String} _actor_id The actor ID.
/// @returns {Real}
function compat_adapter_actor_to_faction(_actor_id) {
    if (!is_string(_actor_id) || _actor_id == "") {
        return 0;
    }
    var _actor = actor_registry_get(_actor_id);
    if (is_undefined(_actor)) {
        return 0;
    }
    return real(_actor.faction_ref);
}

/// @desc Projects the whole ownership registry into the legacy p_owner arrays.
/// Called after territory_transfer, migration, and save load.
/// @returns {Bool}
function compat_adapter_sync_ownership() {
    return compat_adapter_sync_all_ownership();
}

/// @desc Full projection of every registered system; see compat_adapter_sync_ownership().
/// Stars without a durable ID get one first, so ownership entries saved by the
/// migration (derived from star names) match their live star.
/// @returns {Bool}
function compat_adapter_sync_all_ownership() {
    var _state = political_state_get();
    with (obj_star) {
        location_ensure_system_id(id);
    }
    var _system_ids = struct_get_names(_state.ownership);
    for (var i = 0; i < array_length(_system_ids); i++) {
        compat_adapter_project_system(_state.ownership[$ _system_ids[i]]);
    }
    return true;
}

/// @desc Writes one system's planet owners into the matching star's p_owner slots.
/// Systems without a live star are political-layer only and are skipped.
/// @param {Struct} _entry An ownership entry from the registry.
/// @returns {Bool} False when no live star matches the system ID.
function compat_adapter_project_system(_entry) {
    var _star = location_find_star_by_system_id(_entry.system_id);
    if (_star == noone) {
        return false;
    }
    var _planet_keys = struct_get_names(_entry.planet_owner_actor_id);
    for (var i = 0; i < array_length(_planet_keys); i++) {
        var _planet_key = _planet_keys[i];
        var _index = location_planet_key_index(_planet_key);
        if (_index < 0) {
            throw $"[Compat] ownership.{_entry.system_id}: planet key '{_planet_key}' is not a canonical 0-based key";
        }
        if (_index >= _star.planets) {
            throw $"[Compat] ownership.{_entry.system_id}: planet key '{_planet_key}' is outside the star's {_star.planets} planets";
        }
        _star.p_owner[_index + 1] = compat_adapter_actor_to_faction(_entry.planet_owner_actor_id[$ _planet_key]);
    }
    return true;
}

/// @desc Counts the planets a faction owns in the legacy projection.
/// Read-only view for legacy UI; 0 means the faction holds no planets.
/// @param {Real} _faction An eFACTION value.
/// @returns {Real}
function compat_adapter_get_ownership(_faction) {
    if (!is_numeric(_faction) || _faction < 0 || _faction >= eFACTION._COUNT) {
        throw $"[Compat] faction {_faction} is outside eFACTION range";
    }
    var _count = 0;
    with (obj_star) {
        for (var p = 1; p <= planets; p++) {
            if (p_owner[p] == _faction) {
                _count++;
            }
        }
    }
    return _count;
}

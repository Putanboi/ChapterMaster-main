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

/// @desc Routes a legacy faction ownership change through the political ownership registry.
/// @param {Id.Instance.obj_star} _star_obj The affected star.
/// @param {Real} _planet_index The legacy 1-based planet slot.
/// @param {Real} _faction The new legacy faction value.
/// @param {String} _transfer_type The territory transfer type.
/// @param {String} _reason The reason recorded in the transfer fact.
/// @returns {Bool}
function compat_adapter_set_planet_owner(_star_obj, _planet_index, _faction, _transfer_type, _reason = "") {
    if (!instance_exists(_star_obj)) {
        throw "[Compat] ownership writer requires a live star";
    }
    if (!is_real(_planet_index) || frac(_planet_index) != 0 || _planet_index < 1 || _planet_index >= PLANET_ARRAY_SIZE) {
        throw $"[Compat] ownership writer received invalid planet slot {_planet_index}";
    }
    if (!is_numeric(_faction) || _faction < eFACTION.NONE || _faction >= eFACTION._COUNT) {
        throw $"[Compat] ownership writer received invalid faction {_faction}";
    }
    if (!array_contains(territory_transfer_types(), _transfer_type)) {
        throw $"[Compat] ownership writer received invalid transfer type '{_transfer_type}'";
    }
    if (!variable_global_exists("political_state") || array_length(global.political_state.actors) == 0) {
        // World generation runs before the political seed. The legacy array is the
        // bootstrap source that new_game_seed_init() imports into the registry.
        _star_obj.p_owner[_planet_index] = _faction;
        return true;
    }

    var _system_id = location_ensure_system_id(_star_obj);
    var _planet_key = location_planet_key(_planet_index - 1);
    var _new_owner = "";
    if (_faction == eFACTION.PLAYER) {
        _new_owner = POLITICAL_PLAYER_ACTOR_ID;
    } else if (_faction != eFACTION.NONE) {
        _new_owner = political_faction_actor_id(_faction);
    }

    var _previous_owner = territory_owner_get(_system_id, _planet_key);
    if (_previous_owner == _new_owner) {
        return true;
    }

    var _result = territory_transfer(
        _system_id,
        _planet_key,
        _new_owner,
        _transfer_type,
        {
            previous_owner_actor_id: _previous_owner,
            reason: _reason,
        }
    );
    if (!_result.success) {
        throw $"[Compat] ownership transfer failed for {_system_id} planet {_planet_key}: {_result.reason}";
    }
    return true;
}

/// @desc Imports the legacy ownership baseline into the political registry once.
/// This is only valid during new-game initialization, before the registry becomes
/// authoritative. Gameplay ownership changes must use territory_transfer().
/// @returns {Bool}
function compat_adapter_import_legacy_ownership() {
    with (obj_star) {
        var _system_id = location_ensure_system_id(self);
        var _entry = territory_ownership_get(_system_id);
        for (var planet = 1; planet <= planets; planet++) {
            var _faction = p_owner[planet];
            var _actor_id = "";
            if (_faction == eFACTION.PLAYER) {
                _actor_id = POLITICAL_PLAYER_ACTOR_ID;
            } else if (_faction > eFACTION.PLAYER && _faction < eFACTION._COUNT) {
                _actor_id = political_faction_actor_id(_faction);
            }
            if (_actor_id != "") {
                _entry.planet_owner_actor_id[$ location_planet_key(planet - 1)] = _actor_id;
            }
        }
        if (struct_exists(_entry.planet_owner_actor_id, location_planet_key(0))) {
            _entry.system_owner_actor_id = _entry.planet_owner_actor_id[$ location_planet_key(0)];
        }
    }
    return true;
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
    }
    for (var planet = 1; planet <= _star.planets; planet++) {
        var _key = string(planet - 1);
        if (struct_exists(_entry.planet_owner_actor_id, _key)) {
            _star.p_owner[planet] = compat_adapter_actor_to_faction(_entry.planet_owner_actor_id[$ _key]);
        } else {
            _star.p_owner[planet] = eFACTION.NONE;
        }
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

/// M1-C: durable location identity for stars and planets.
/// Ownership is keyed by these IDs, never by volatile instance ids: `obj_star.id`
/// changes every load, `system_id` and the 0-based planet index do not.
/// The slug itself comes from M1-A's `political_legacy_slug()` so freshly ensured
/// IDs match the ones the migration derives from saved star names.

#macro LOCATION_ID_PREFIX "system_"

/// @desc Generates a durable system ID from a system name.
/// @param {String} _system_name Non-empty display name.
/// @returns {String}
function location_system_id(_system_name) {
    if (!is_string(_system_name) || _system_name == "") {
        throw "[Location] system name must be a non-empty string";
    }
    return LOCATION_ID_PREFIX + political_legacy_slug(_system_name);
}

/// @desc Returns the stable string key for a 0-based planet index.
/// @param {Real} _planet_index Zero-based planet index.
/// @returns {String}
function location_planet_key(_planet_index) {
    if (!is_real(_planet_index) || frac(_planet_index) != 0 || _planet_index < 0) {
        throw "[Location] planet index must be a non-negative integer";
    }
    // Legacy p_* arrays hold planets 1..PLANET_ARRAY_SIZE-1, so keys run 0..PLANET_ARRAY_SIZE-2.
    if (_planet_index > PLANET_ARRAY_SIZE - 2) {
        throw $"[Location] planet index {_planet_index} is outside the supported 0..{PLANET_ARRAY_SIZE - 2} range";
    }
    return string(_planet_index);
}

/// @desc Parses a canonical planet key, returning its 0-based index or -1 when the
/// key is not a plain decimal string ("0", "1", ...) with no leading zeros.
/// @param {Any} _planet_key The key to parse.
/// @returns {Real}
function location_planet_key_index(_planet_key) {
    if (!is_string(_planet_key) || _planet_key == "") {
        return -1;
    }
    var _value = 0;
    for (var i = 1; i <= string_length(_planet_key); i++) {
        var _code = ord(string_char_at(_planet_key, i));
        if (_code < 48 || _code > 57) {
            return -1;
        }
        _value = _value * 10 + (_code - 48);
        if (_value > PLANET_ARRAY_SIZE) {
            return -1;
        }
    }
    if (string_length(_planet_key) > 1 && string_char_at(_planet_key, 1) == "0") {
        return -1;
    }
    if (_value > PLANET_ARRAY_SIZE - 2) {
        return -1;
    }
    return _value;
}

/// @desc Returns the first live star whose system_id matches, or noone.
/// @param {String} _system_id The durable system ID.
/// @param {Id.Instance|Noone} _exclude Optional star to skip.
/// @returns {Id.Instance.obj_star|Noone}
function location_find_star_by_system_id(_system_id, _exclude = noone) {
    var _found = noone;
    with (obj_star) {
        if (id == _exclude) {
            continue;
        }
        if (system_id == _system_id) {
            _found = id;
            break;
        }
    }
    return _found;
}

/// @desc Returns the first live star whose name matches, or noone.
/// @param {String} _system_name The system display name.
/// @returns {Id.Instance.obj_star|Noone}
function location_find_star_by_name(_system_name) {
    var _found = noone;
    with (obj_star) {
        if (name == _system_name) {
            _found = id;
            break;
        }
    }
    return _found;
}

/// @desc Returns the star's durable system ID, generating and assigning it when absent.
/// Two stars must never share a system_id, so a collision fails loudly.
/// @param {Id.Instance.obj_star} _star_obj The star instance.
/// @returns {String}
function location_ensure_system_id(_star_obj) {
    if (!instance_exists(_star_obj)) {
        throw "[Location] system ID can only be ensured on a live obj_star instance";
    }
    if (is_string(_star_obj.system_id) && _star_obj.system_id != "") {
        return _star_obj.system_id;
    }
    if (!is_string(_star_obj.name) || _star_obj.name == "") {
        throw "[Location] star has no name yet; its system_id cannot be generated";
    }
    var _system_id = location_system_id(_star_obj.name);
    if (location_find_star_by_system_id(_system_id, _star_obj) != noone) {
        throw $"[Location] duplicate system_id '{_system_id}': another star already holds it";
    }
    _star_obj.system_id = _system_id;
    return _system_id;
}

/// @desc Returns the 0-based index persisted on a planet entry, assigning it when absent.
/// The index is written through to the owning star's `p_planet_index` slot so
/// PlanetData.save() persists it with the rest of the legacy planet arrays.
/// @param {Struct} _planet_data_entry A PlanetData struct.
/// @param {Real} _planet_index Zero-based index of the entry's planet slot.
/// @returns {Real}
function location_ensure_planet_index(_planet_data_entry, _planet_index) {
    if (!is_struct(_planet_data_entry)) {
        throw $"[Location] planet entry expected a struct, got {typeof(_planet_data_entry)}";
    }
    if (!is_real(_planet_index) || frac(_planet_index) != 0 || _planet_index < 0) {
        throw "[Location] planet index must be a non-negative integer";
    }
    if (struct_exists(_planet_data_entry, "planet_index")) {
        var _existing = _planet_data_entry.planet_index;
        if (_existing != _planet_index) {
            throw $"[Location] planet entry already carries index {_existing}, cannot re-index to {_planet_index}";
        }
        return _existing;
    }
    _planet_data_entry.planet_index = _planet_index;
    if (struct_exists(_planet_data_entry, "system") && struct_exists(_planet_data_entry, "planet")) {
        _planet_data_entry.system.p_planet_index[_planet_data_entry.planet] = _planet_index;
    }
    return _planet_index;
}

/// @desc Resolves a durable system ID from a star instance or a name.
/// A string that already matches a star's system_id passes through; a system name
/// is ensured on its star; with no live star the ID is derived from the name so the
/// political layer stays usable on its own.
/// @param {Real|String} _star_or_name Star instance, system name, or system ID.
/// @returns {String}
function location_resolve_system_id(_star_or_name) {
    if (is_string(_star_or_name)) {
        if (location_find_star_by_system_id(_star_or_name) != noone) {
            return _star_or_name;
        }
        if (string_starts_with(_star_or_name, LOCATION_ID_PREFIX)) {
            return _star_or_name;
        }
        var _star = location_find_star_by_name(_star_or_name);
        if (_star != noone) {
            return location_ensure_system_id(_star);
        }
        return location_system_id(_star_or_name);
    }
    if (instance_exists(_star_or_name)) {
        return location_ensure_system_id(_star_or_name);
    }
    throw $"[Location] expected a star instance or system name, got {typeof(_star_or_name)}";
}

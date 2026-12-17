/// M1-C: atomic territory transfer with audit trail.
/// This is the only writer of planet ownership: `p_owner` (legacy) and the
/// ownership registry (authority) must never be edited by hand. The transfer
/// validates first, mutates the registry, records the fact, projects to legacy
/// arrays, and rolls the registry back if the projection fails.

#macro TERRITORY_TRANSFER_CAPTURE "capture"
#macro TERRITORY_TRANSFER_NEGOTIATED "negotiated"
#macro TERRITORY_TRANSFER_CEDED "ceded"
#macro TERRITORY_TRANSFER_SECESSION "secession"

/// @desc Returns the valid transfer types.
/// @returns {Array<String>}
function territory_transfer_types() {
    static _types = [
        TERRITORY_TRANSFER_CAPTURE,
        TERRITORY_TRANSFER_NEGOTIATED,
        TERRITORY_TRANSFER_CEDED,
        TERRITORY_TRANSFER_SECESSION,
    ];
    return _types;
}

/// @desc Executes an atomic territory transfer and records its audit trail.
/// @param {String} _system_id Durable system ID.
/// @param {String} _planet_key Canonical 0-based planet key.
/// @param {String} _new_owner_actor_id Active actor that receives the territory.
/// @param {String} _transfer_type One of territory_transfer_types().
/// @param {Struct|Undefined} _options Optional: previous_owner_actor_id, reason, force.
/// @returns {Struct} success, operation_id, previous_owner, new_owner, system_id,
/// planet_key, transfer_type, turn; failures add a reason and skip the mutation.
function territory_transfer(_system_id, _planet_key, _new_owner_actor_id, _transfer_type, _options = undefined) {
    territory_validate_system_id(_system_id);
    if (!is_string(_planet_key)) {
        throw "[Territory] transfer: planet_key must be a string";
    }
    if (!is_string(_new_owner_actor_id) || _new_owner_actor_id == "") {
        throw "[Territory] transfer: new_owner_actor_id must be a non-empty string";
    }
    if (!is_string(_transfer_type) || !array_contains(territory_transfer_types(), _transfer_type)) {
        throw $"[Territory] transfer: unknown transfer type '{_transfer_type}'";
    }
    if (!is_undefined(_options) && !is_struct(_options)) {
        throw $"[Territory] transfer: options must be a struct or undefined, got {typeof(_options)}";
    }
    var _expected_previous = "";
    var _reason = "";
    var _force = false;
    if (!is_undefined(_options)) {
        territory_transfer_validate_options(_options);
        if (struct_exists(_options, "previous_owner_actor_id")) {
            _expected_previous = _options.previous_owner_actor_id;
        }
        if (struct_exists(_options, "reason")) {
            _reason = _options.reason;
        }
        if (struct_exists(_options, "force")) {
            _force = _options.force;
        }
    }

    var _turn = political_runtime_turn();
    var _result = {
        success: false,
        operation_id: "",
        previous_owner: "",
        new_owner: _new_owner_actor_id,
        system_id: _system_id,
        planet_key: _planet_key,
        transfer_type: _transfer_type,
        turn: _turn,
        reason: "",
    };

    var _entry = territory_ownership_find(_system_id);
    if (is_undefined(_entry)) {
        _result.reason = "unknown_system";
        LOGGER.debug($"[Territory] transfer rejected: unknown system '{_system_id}'");
        return _result;
    }
    if (territory_planet_key_index(_system_id, _planet_key) < 0) {
        _result.reason = "invalid_planet_key";
        LOGGER.debug($"[Territory] transfer rejected: planet key '{_planet_key}' cannot belong to '{_system_id}'");
        return _result;
    }
    if (!territory_owner_validate(_new_owner_actor_id)) {
        _result.reason = "invalid_new_owner";
        LOGGER.debug($"[Territory] transfer rejected: '{_new_owner_actor_id}' is not an active actor");
        return _result;
    }
    var _previous_owner = territory_owner_get(_system_id, _planet_key);
    if (_previous_owner == _new_owner_actor_id) {
        _result.reason = "owner_already_holds_territory";
        LOGGER.debug($"[Territory] transfer rejected: '{_new_owner_actor_id}' already owns {_system_id} planet {_planet_key}");
        return _result;
    }
    if (_expected_previous != "" && !_force && _expected_previous != _previous_owner) {
        _result.reason = "stale_previous_owner";
        LOGGER.debug($"[Territory] transfer rejected: expected previous owner '{_expected_previous}', found '{_previous_owner}'");
        return _result;
    }

    // Atomic mutation: every restored value is captured before the first write.
    var _previous_system_owner = _entry.system_owner_actor_id;
    var _previous_contested = _entry.contested;
    var _previous_transfer_turn = _entry.last_transfer_turn;
    var _planet_map_had_key = struct_exists(_entry.planet_owner_actor_id, _planet_key);

    var _operation_id = territory_transfer_operation_id(_system_id, _planet_key, _turn);
    var _fact_id = "fact_" + _operation_id;

    territory_owner_set(_system_id, _planet_key, _new_owner_actor_id);
    var _system_owner_changed = false;
    if (_planet_key == location_planet_key(0)) {
        _entry.system_owner_actor_id = _new_owner_actor_id;
        _system_owner_changed = true;
    }
    _entry.contested = false;

    array_push(political_state_get().facts, {
        fact_id: _fact_id,
        scope: "location",
        subject_id: _system_id,
        confirmed: true,
        content: {
            type: "territory_transferred",
            system_id: _system_id,
            planet_key: _planet_key,
            previous_owner: _previous_owner,
            new_owner: _new_owner_actor_id,
            transfer_type: _transfer_type,
            operation_id: _operation_id,
            reason: _reason,
        },
        source_turn: _turn,
        source_actor: _new_owner_actor_id,
    });

    try {
        compat_adapter_sync_all_ownership();
    } catch (_sync_error) {
        // Ownership and the legacy projection must never disagree, so the registry
        // goes back to its exact previous shape before the error surfaces.
        if (_planet_map_had_key) {
            _entry.planet_owner_actor_id[$ _planet_key] = _previous_owner;
        } else {
            variable_struct_remove(_entry.planet_owner_actor_id, _planet_key);
        }
        if (_system_owner_changed) {
            _entry.system_owner_actor_id = _previous_system_owner;
        }
        _entry.contested = _previous_contested;
        _entry.last_transfer_turn = _previous_transfer_turn;
        territory_transfer_remove_fact(_fact_id);
        throw _sync_error;
    }

    scr_event_log("", localize("Territory transferred: {0} from {1} to {2} via {3}", [
        territory_transfer_planet_label(_system_id, _planet_key),
        territory_transfer_actor_label(_previous_owner),
        actor_registry_get(_new_owner_actor_id).display_name,
        _transfer_type,
    ]));
    LOGGER.info($"[Territory] transferred {_system_id} planet {_planet_key}: {_previous_owner} -> {_new_owner_actor_id} ({_transfer_type}) at turn {_turn}");

    _result.success = true;
    _result.operation_id = _operation_id;
    _result.previous_owner = _previous_owner;
    return _result;
}

/// @desc Builds a unique operation ID from the turn, system, and planet key, adding
/// a numeric suffix when this turn already transferred the same planet.
/// @param {String} _system_id Durable system ID.
/// @param {String} _planet_key Canonical 0-based planet key.
/// @param {Real} _turn The transfer turn.
/// @returns {String}
function territory_transfer_operation_id(_system_id, _planet_key, _turn) {
    var _base = $"transfer_{_turn}_{_system_id}_{_planet_key}";
    var _operation_id = _base;
    var _suffix = 2;
    while (territory_transfer_fact_exists("fact_" + _operation_id)) {
        _operation_id = _base + "_" + string(_suffix);
        _suffix++;
    }
    return _operation_id;
}

/// @desc Returns true when a fact with the given ID is already recorded.
/// @param {String} _fact_id The fact ID to look for.
/// @returns {Bool}
function territory_transfer_fact_exists(_fact_id) {
    var _facts = political_state_get().facts;
    for (var i = 0; i < array_length(_facts); i++) {
        if (_facts[i].fact_id == _fact_id) {
            return true;
        }
    }
    return false;
}

/// @desc Removes the audit fact of a rolled-back transfer.
/// @param {String} _fact_id The fact ID to remove.
/// @returns {Bool}
function territory_transfer_remove_fact(_fact_id) {
    var _facts = political_state_get().facts;
    for (var i = 0; i < array_length(_facts); i++) {
        if (_facts[i].fact_id == _fact_id) {
            array_delete(_facts, i, 1);
            return true;
        }
    }
    return false;
}

/// @desc Returns a display label for one planet of a system.
/// @param {String} _system_id Durable system ID.
/// @param {String} _planet_key Canonical 0-based planet key.
/// @returns {String}
function territory_transfer_planet_label(_system_id, _planet_key) {
    var _star = location_find_star_by_system_id(_system_id);
    if (_star != noone) {
        return planet_numeral_name(real(_planet_key) + 1, _star);
    }
    return $"{_system_id}[{_planet_key}]";
}

/// @desc Returns an actor display name, or "unowned" for empty IDs.
/// @param {String} _actor_id The actor ID to label.
/// @returns {String}
function territory_transfer_actor_label(_actor_id) {
    if (_actor_id == "") {
        return localize("unowned");
    }
    return actor_registry_get(_actor_id).display_name;
}

/// @desc Validates the optional transfer payload; unknown keys fail loudly.
/// @param {Struct} _options The options struct.
/// @returns {Bool}
function territory_transfer_validate_options(_options) {
    var _names = struct_get_names(_options);
    for (var i = 0; i < array_length(_names); i++) {
        switch (_names[i]) {
            case "previous_owner_actor_id":
                if (!is_string(_options.previous_owner_actor_id)) {
                    throw "[Territory] transfer options.previous_owner_actor_id must be a string";
                }
                break;
            case "reason":
                if (!is_string(_options.reason)) {
                    throw "[Territory] transfer options.reason must be a string";
                }
                break;
            case "force":
                if (!is_bool(_options.force)) {
                    throw "[Territory] transfer options.force must be a bool";
                }
                break;
            default:
                throw $"[Territory] transfer: unknown option '{_names[i]}'";
        }
    }
    return true;
}

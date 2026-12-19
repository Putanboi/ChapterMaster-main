/// M1-A: legacy save classification and migration from political schema version 0 to 1.
/// Migration reads the legacy save but never mutates it. Unsupported shapes fail loudly.

#macro POLITICAL_LEGACY_SOURCE "legacy_save"

/// @desc Returns the classification values accepted by the migration matrix.
/// @returns {Array<String>}
function political_migration_classifications() {
    static _classifications = [
        POLITICAL_MIGRATION_MIGRABLE,
        POLITICAL_MIGRATION_TRANSFORMED,
        POLITICAL_MIGRATION_UNSUPPORTED,
        POLITICAL_MIGRATION_EMPTY,
    ];
    return _classifications;
}

/// @desc Validates and returns a legacy classification value.
/// @param {String} _classification The classification to validate.
/// @returns {String}
function political_migration_validate_classification(_classification) {
    if (!is_string(_classification) || !array_contains(political_migration_classifications(), _classification)) {
        throw $"[Political] Unknown legacy classification '{_classification}'";
    }
    return _classification;
}

/// @desc Resolves the classification from an explicit hint, meta.classification, or the save shape.
/// @param {Struct} _game_save The legacy GameSave struct.
/// @param {String|Undefined} _classification Optional explicit classification.
/// @returns {String}
function political_migration_detect_classification(_game_save, _classification = undefined) {
    if (!is_undefined(_classification)) {
        return political_migration_validate_classification(_classification);
    }
    if (struct_exists(_game_save, "meta")) {
        var _meta = _game_save.meta;
        if (!is_struct(_meta)) {
            throw "[Political] Legacy meta section must be a struct";
        }
        if (struct_exists(_meta, "classification")) {
            return political_migration_validate_classification(_meta.classification);
        }
    }
    if (!is_undefined(political_legacy_controller(_game_save))) {
        return POLITICAL_MIGRATION_MIGRABLE;
    }
    if (array_length(political_legacy_stars(_game_save)) == 0) {
        return POLITICAL_MIGRATION_EMPTY;
    }
    throw "[Political] Legacy save has stars but no controller; shape is unsupported";
}

/// @desc Returns a save section using either its legacy lowercase key or its saved PascalCase key.
/// @param {Struct} _game_save The GameSave struct.
/// @param {String} _lower_key The lowercase key used by fixtures.
/// @param {String} _upper_key The key used by the game save writer.
/// @returns {Any|Undefined}
function political_legacy_section(_game_save, _lower_key, _upper_key) {
    if (struct_exists(_game_save, _upper_key)) {
        return _game_save[$ _upper_key];
    }
    if (struct_exists(_game_save, _lower_key)) {
        return _game_save[$ _lower_key];
    }
    return undefined;
}

/// @desc Returns the legacy controller section.
/// @param {Struct} _game_save The legacy GameSave struct.
/// @returns {Struct|Undefined}
function political_legacy_controller(_game_save) {
    var _controller = political_legacy_section(_game_save, "controller", "Controller");
    if (is_undefined(_controller)) {
        return undefined;
    }
    if (!is_struct(_controller)) {
        throw "[Political] Legacy controller section must be a struct";
    }
    return _controller;
}

/// @desc Returns the legacy stars section.
/// @param {Struct} _game_save The legacy GameSave struct.
/// @returns {Array<Struct>}
function political_legacy_stars(_game_save) {
    var _stars = political_legacy_section(_game_save, "stars", "Stars");
    if (is_undefined(_stars)) {
        return [];
    }
    if (!is_array(_stars)) {
        throw "[Political] Legacy stars section must be an array";
    }
    for (var i = 0; i < array_length(_stars); i++) {
        if (!is_struct(_stars[i])) {
            throw $"[Political] Legacy stars[{i}] must be a struct";
        }
    }
    return _stars;
}

/// @desc Returns the legacy disposition container.
/// @param {Struct} _game_save The legacy GameSave struct.
/// @returns {Array|Struct|Undefined}
function political_legacy_disposition(_game_save) {
    var _controller = political_legacy_controller(_game_save);
    if (is_undefined(_controller) || !struct_exists(_controller, "disposition")) {
        return undefined;
    }
    var _disposition = _controller.disposition;
    if (!is_array(_disposition) && !is_struct(_disposition)) {
        throw "[Political] Legacy controller.disposition must be an array or struct";
    }
    return _disposition;
}

/// @desc Returns the legacy faction_status container.
/// @param {Struct} _game_save The legacy GameSave struct.
/// @returns {Array|Struct|Undefined}
function political_legacy_faction_status(_game_save) {
    var _controller = political_legacy_controller(_game_save);
    if (is_undefined(_controller) || !struct_exists(_controller, "faction_status")) {
        return undefined;
    }
    var _statuses = _controller.faction_status;
    if (!is_array(_statuses) && !is_struct(_statuses)) {
        throw "[Political] Legacy controller.faction_status must be an array or struct";
    }
    return _statuses;
}

/// @desc Reads an indexed real from a sparse JSON struct or an array, returning 0 when absent.
/// @param {Array|Struct|Undefined} _container The indexed container.
/// @param {Real} _index The zero-based array index or numeric struct key.
/// @returns {Real}
function political_legacy_read_indexed(_container, _index) {
    if (is_array(_container)) {
        if (_index < 0 || _index >= array_length(_container)) {
            return 0;
        }
        var _array_value = _container[_index];
        return is_real(_array_value) ? _array_value : 0;
    }
    if (is_struct(_container)) {
        var _key = string(_index);
        if (!struct_exists(_container, _key)) {
            return 0;
        }
        var _struct_value = _container[$ _key];
        return is_real(_struct_value) ? _struct_value : 0;
    }
    if (is_undefined(_container)) {
        return 0;
    }
    throw $"[Political] Expected an indexed array or struct, got {typeof(_container)}";
}

/// @desc Returns true when a sparse JSON struct or array contains an index.
/// @param {Array|Struct|Undefined} _container The indexed container.
/// @param {Real} _index The zero-based array index or numeric struct key.
/// @returns {Bool}
function political_legacy_has_indexed(_container, _index) {
    if (is_array(_container)) {
        return _index >= 0 && _index < array_length(_container);
    }
    if (is_struct(_container)) {
        return struct_exists(_container, string(_index));
    }
    return false;
}

/// @desc Reads an indexed entry from a sparse JSON struct or an array.
/// @param {Array|Struct|Undefined} _container The indexed container.
/// @param {Real} _index The array index or numeric struct key.
/// @returns {Any|Undefined}
function political_legacy_read_entry(_container, _index) {
    if (is_array(_container)) {
        if (_index < 0 || _index >= array_length(_container)) {
            return undefined;
        }
        return _container[_index];
    }
    if (is_struct(_container)) {
        var _key = string(_index);
        if (!struct_exists(_container, _key)) {
            return undefined;
        }
        return _container[$ _key];
    }
    if (is_undefined(_container)) {
        return undefined;
    }
    throw $"[Political] Expected an indexed array or struct, got {typeof(_container)}";
}

/// @desc Returns the turn recorded by a legacy save.
/// @param {Struct} _game_save The legacy GameSave struct.
/// @returns {Real}
function political_migration_saved_turn(_game_save) {
    var _controller = political_legacy_controller(_game_save);
    if (!is_undefined(_controller) && struct_exists(_controller, "turn") && is_real(_controller.turn)) {
        return _controller.turn;
    }
    if (struct_exists(_game_save, "meta")) {
        var _meta = _game_save.meta;
        if (is_struct(_meta) && struct_exists(_meta, "turn") && is_real(_meta.turn)) {
            return _meta.turn;
        }
    }
    return 0;
}

/// @desc Returns a human-readable source name for migration history.
/// @param {Struct} _game_save The legacy GameSave struct.
/// @returns {String}
function political_migration_source_name(_game_save) {
    if (struct_exists(_game_save, "meta")) {
        var _meta = _game_save.meta;
        if (is_struct(_meta) && struct_exists(_meta, "save_name")
            && is_string(_meta.save_name) && _meta.save_name != "") {
            return _meta.save_name;
        }
    }
    return POLITICAL_LEGACY_SOURCE;
}

/// @desc Returns the stable actor ID for a macro faction.
/// @param {Real} _faction The eFACTION value, excluding PLAYER.
/// @returns {String}
function political_faction_actor_id(_faction) {
    static _keys = [
        "",
        "player",
        "imperium",
        "mechanicus",
        "inquisition",
        "ecclesiarchy",
        "eldar",
        "orks",
        "tau",
        "tyranids",
        "chaos",
        "heretics",
        "genestealer",
        "necrons",
    ];
    return POLITICAL_COMPAT_ACTOR_PREFIX + _keys[_faction];
}

/// @desc Converts a display name into a lowercase ASCII identifier fragment.
/// @param {String} _value The display name.
/// @returns {String}
function political_legacy_slug(_value) {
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

/// @desc Returns a durable system ID from the legacy star, or a deterministic fallback.
/// @param {Struct} _star The legacy star record.
/// @param {Real} _index The star index inside the save array.
/// @returns {String}
function political_legacy_system_id(_star, _index) {
    if (struct_exists(_star, "system_id") && is_string(_star.system_id) && _star.system_id != "") {
        return _star.system_id;
    }
    if (!struct_exists(_star, "name") || !is_string(_star.name) || _star.name == "") {
        throw $"[Political] Legacy stars[{_index}] has no system_id or name";
    }
    return "system_" + political_legacy_slug(_star.name);
}

/// @desc Returns the legacy star planet count.
/// @param {Struct} _star The legacy star record.
/// @returns {Real}
function political_legacy_planet_count(_star) {
    if (struct_exists(_star, "planets")) {
        var _planets = _star.planets;
        if (is_real(_planets)) {
            return max(0, floor(_planets));
        }
        if (is_array(_planets)) {
            return array_length(_planets);
        }
    }
    if (struct_exists(_star, "planet_data")) {
        var _planet_data = _star.planet_data;
        if (is_array(_planet_data)) {
            return max(0, array_length(_planet_data) - 1);
        }
        if (is_struct(_planet_data)) {
            var _keys = struct_get_names(_planet_data);
            var _max_planet = 0;
            for (var i = 0; i < array_length(_keys); i++) {
                var _planet_number = real(_keys[i]);
                _max_planet = max(_max_planet, _planet_number);
            }
            return _max_planet;
        }
    }
    return 0;
}

/// @desc Returns the owner faction stored on a planet entry.
/// @param {Struct} _entry The legacy planet entry.
/// @returns {Real}
function political_legacy_entry_owner_faction(_entry) {
    if (struct_exists(_entry, "p_owner") && is_real(_entry.p_owner)) {
        return _entry.p_owner;
    }
    return 0;
}

/// @desc Returns the owner faction of one planet in a legacy star record.
/// @param {Struct} _star The legacy star record.
/// @param {Real} _planet The one-based planet number.
/// @returns {Real}
function political_legacy_planet_owner_faction(_star, _planet) {
    if (struct_exists(_star, "planets") && is_array(_star.planets)) {
        var _planet_entry = political_legacy_read_entry(_star.planets, _planet - 1);
        if (!is_struct(_planet_entry)) {
            throw $"[Political] Legacy star has no planets[{_planet - 1}] entry";
        }
        return political_legacy_entry_owner_faction(_planet_entry);
    }
    if (struct_exists(_star, "planet_data")) {
        var _planet_data_entry = political_legacy_read_entry(_star.planet_data, _planet);
        if (!is_struct(_planet_data_entry)) {
            throw $"[Political] Legacy star has no planet_data[{_planet}] entry";
        }
        return political_legacy_entry_owner_faction(_planet_data_entry);
    }
    if (struct_exists(_star, "p_owner")) {
        var _owner = _star.p_owner;
        if (is_real(_owner)) {
            return _owner;
        }
        return political_legacy_read_indexed(_owner, _planet);
    }
    return 0;
}

/// @desc Returns the owner faction projected for the whole star.
/// @param {Struct} _star The legacy star record.
/// @returns {Real}
function political_legacy_star_owner_faction(_star) {
    if (struct_exists(_star, "p_owner")) {
        var _owner = _star.p_owner;
        if (is_real(_owner)) {
            return _owner;
        }
        var _planet_one_owner = political_legacy_read_indexed(_owner, 1);
        if (_planet_one_owner != 0) {
            return _planet_one_owner;
        }
    }
    if (political_legacy_planet_count(_star) < 1) {
        return 0;
    }
    return political_legacy_planet_owner_faction(_star, 1);
}

/// @desc Maps a legacy faction value to the actor ID that represents it.
/// @param {Real} _faction The legacy eFACTION value.
/// @returns {String} An actor ID, or an empty string for unowned territory.
function political_legacy_actor_for_faction(_faction) {
    if (!is_real(_faction) || _faction <= 0 || _faction >= eFACTION._COUNT) {
        return "";
    }
    if (_faction == eFACTION.PLAYER) {
        return POLITICAL_PLAYER_ACTOR_ID;
    }
    return political_faction_actor_id(_faction);
}

/// @desc Marks a faction as requiring a compatibility actor.
/// @param {Struct} _needed The set of needed factions keyed by numeric string.
/// @param {Real} _faction The legacy eFACTION value.
/// @returns {Undefined}
function political_migration_mark_faction(_needed, _faction) {
    if (!is_real(_faction) || _faction <= 0 || _faction >= eFACTION._COUNT) {
        return;
    }
    if (_faction == eFACTION.PLAYER) {
        return;
    }
    _needed[$ string(_faction)] = true;
}

/// @desc Collects the factions that need compatibility actors.
/// @param {Struct} _game_save The legacy GameSave struct.
/// @param {Array<Struct>} _stars The legacy stars.
/// @returns {Array<Real>}
function political_migration_collect_factions(_game_save, _stars) {
    var _needed = {};
    var _disposition = political_legacy_disposition(_game_save);
    for (var faction = 2; faction < eFACTION._COUNT; faction++) {
        if (political_legacy_read_indexed(_disposition, faction) != 0) {
            political_migration_mark_faction(_needed, faction);
        }
    }
    for (var i = 0; i < array_length(_stars); i++) {
        var _star = _stars[i];
        political_migration_mark_faction(_needed, political_legacy_star_owner_faction(_star));
        var _planet_count = political_legacy_planet_count(_star);
        for (var planet = 1; planet <= _planet_count; planet++) {
            political_migration_mark_faction(_needed, political_legacy_planet_owner_faction(_star, planet));
        }
    }

    var _factions = [];
    var _keys = struct_get_names(_needed);
    for (var k = 0; k < array_length(_keys); k++) {
        array_push(_factions, real(_keys[k]));
    }
    _factions = political_save_sorted_array(_factions, political_sort_numbers_ascending);
    return _factions;
}

/// @desc Builds the player actor from the loaded chapter name.
/// @param {Struct} _game_save The legacy GameSave struct.
/// @returns {Struct}
function political_migration_create_player_actor(_game_save) {
    var _display_name = "Player Chapter";
    if (is_string(global.chapter_name) && global.chapter_name != "" && global.chapter_name != "None") {
        _display_name = global.chapter_name;
    }
    var _controller = political_legacy_controller(_game_save);
    if (!is_undefined(_controller) && struct_exists(_controller, "chapter_name")
        && is_string(_controller.chapter_name) && _controller.chapter_name != "") {
        _display_name = _controller.chapter_name;
    }
    return {
        actor_id: POLITICAL_PLAYER_ACTOR_ID,
        actor_type: "player_chapter",
        faction_ref: eFACTION.PLAYER,
        display_name: _display_name,
        home_system_id: "",
        status: POLITICAL_STATUS_ACTIVE,
        capabilities: {},
        economy: {},
        relations: [],
        memory_fact_ids: [],
        goals: [],
        tags: [],
    };
}

/// @desc Builds a compatibility actor for a macro faction.
/// @param {Real} _faction The eFACTION value, excluding PLAYER.
/// @returns {Struct}
function political_migration_create_compat_actor(_faction) {
    return {
        actor_id: political_faction_actor_id(_faction),
        actor_type: "compatibility_macro",
        faction_ref: _faction,
        display_name: global.faction_names[_faction],
        home_system_id: "",
        status: POLITICAL_STATUS_ACTIVE,
        capabilities: {},
        economy: {},
        relations: [],
        memory_fact_ids: [],
        goals: [],
        tags: [],
    };
}

/// @desc Maps legacy disposition into directed player-to-faction relations.
/// @param {Struct} _game_save The legacy GameSave struct.
/// @param {Array<Struct>} _actors The actors created by the migration.
/// @returns {Array<Struct>}
function political_migration_create_relations(_game_save, _actors) {
    var _actor_ids = {};
    for (var i = 0; i < array_length(_actors); i++) {
        _actor_ids[$ _actors[i].actor_id] = true;
    }
    var _disposition = political_legacy_disposition(_game_save);
    var _faction_status = political_legacy_faction_status(_game_save);
    var _relations = [];
    for (var faction = 2; faction < eFACTION._COUNT; faction++) {
        var _actor_id = political_faction_actor_id(faction);
        if (!struct_exists(_actor_ids, _actor_id)) {
            continue;
        }
        var _has_disposition = political_legacy_has_indexed(_disposition, faction);
        var _dimensions = political_relation_default_dimensions();
        if (_has_disposition) {
            var _value = clamp(political_legacy_read_indexed(_disposition, faction), -100, 100);
            _dimensions.opinion = _value;
            _dimensions.affinity = max(_value, 0);
            _dimensions.hostility = max(-_value, 0);
        }

        var _confidence = political_relation_default_confidence();
        if (_has_disposition) {
            _confidence.opinion = 100;
            _confidence.affinity = 100;
            _confidence.hostility = 100;
        }

        var _legal_status = "unrecognized";
        if (political_legacy_has_indexed(_faction_status, faction)) {
            var _legacy_status = political_legacy_read_entry(_faction_status, faction);
            if (is_string(_legacy_status)) {
                _legal_status = compat_faction_status_to_legal_status(_legacy_status);
            }
        }

        array_push(_relations, {
            from_actor_id: POLITICAL_PLAYER_ACTOR_ID,
            to_actor_id: _actor_id,
            dimensions: _dimensions,
            confidence: _confidence,
            stance: political_relation_calculate_stance({ dimensions: _dimensions }),
            legal_status: _legal_status,
            treaty_ids: [],
            grievance_ids: [],
            last_interaction_turn: 0,
        });
    }
    return _relations;
}

/// @desc Projects legacy star and planet ownership into the v1 ownership registry.
/// @param {Array<Struct>} _stars The legacy stars.
/// @returns {Struct}
function political_migration_create_ownership(_stars) {
    var _ownership = {};
    for (var i = 0; i < array_length(_stars); i++) {
        var _star = _stars[i];
        var _system_id = political_legacy_system_id(_star, i);
        if (struct_exists(_ownership, _system_id)) {
            throw $"[Political] Duplicate legacy system ID '{_system_id}' during migration";
        }

        var _planet_owner_actor_id = {};
        var _planet_count = political_legacy_planet_count(_star);
        for (var planet = 1; planet <= _planet_count; planet++) {
            var _actor_id = political_legacy_actor_for_faction(
                political_legacy_planet_owner_faction(_star, planet)
            );
            if (_actor_id != "") {
                // Ownership keys are the canonical 0-based planet index
                // (location_planet_key); legacy planet numbers count from 1.
                _planet_owner_actor_id[$ string(planet - 1)] = _actor_id;
            }
        }

        var _system_owner_actor_id = political_legacy_actor_for_faction(
            political_legacy_star_owner_faction(_star)
        );
        _ownership[$ _system_id] = {
            system_id: _system_id,
            system_owner_actor_id: _system_owner_actor_id,
            planet_owner_actor_id: _planet_owner_actor_id,
            planet_controller_actor_id: political_state_clone_plain(_planet_owner_actor_id, "planet_controller_actor_id"),
            planet_occupant_actor_id: political_state_clone_plain(_planet_owner_actor_id, "planet_occupant_actor_id"),
            recognized_by: [],
            contested: false,
            last_transfer_turn: 0,
        };
    }
    return _ownership;
}

/// @desc Migrates a legacy GameSave into a validated schema version 1 political state.
/// @param {Struct} _game_save The legacy GameSave struct.
/// @param {String|Undefined} _classification Optional reviewed classification hint.
/// @returns {Struct}
function political_migrate_0_to_1(_game_save, _classification = undefined) {
    if (!is_struct(_game_save)) {
        throw $"[Political] Legacy migration expected a GameSave struct, got {typeof(_game_save)}";
    }
    var _resolved = political_migration_detect_classification(_game_save, _classification);
    if (_resolved == POLITICAL_MIGRATION_UNSUPPORTED) {
        throw "[Political] Legacy save is classified NO_SOPORTADO and has no reviewed migration path";
    }

    var _turn = political_migration_saved_turn(_game_save);
    var _state = political_state_create_empty(_turn);
    var _notes = [];

    if (_resolved == POLITICAL_MIGRATION_EMPTY) {
        array_push(_notes, "No legacy political data was present; state initialized empty at schema version 1.");
        _state.migration_history = [{
            from_version: 0,
            to_version: POLITICAL_SCHEMA_VERSION,
            classification: _resolved,
            source: political_migration_source_name(_game_save),
            turn: _turn,
            notes: _notes,
        }];
        political_state_sort(_state);
        political_state_validate(_state, "Political state (empty migration)");
        return _state;
    }

    var _stars = political_legacy_stars(_game_save);
    var _actors = [political_migration_create_player_actor(_game_save)];
    var _factions = political_migration_collect_factions(_game_save, _stars);
    for (var i = 0; i < array_length(_factions); i++) {
        array_push(_actors, political_migration_create_compat_actor(_factions[i]));
    }

    var _relations = political_migration_create_relations(_game_save, _actors);
    var _ownership = political_migration_create_ownership(_stars);

    if (array_length(_relations) > 0) {
        array_push(_notes, "Legacy disposition mapped to player-to-faction opinion; affinity and hostility derived from its sign.");
        array_push(_notes, "Legacy faction_status mapped to relation legal_status.");
    }
    if (array_length(_stars) > 0) {
        array_push(_notes, "Ownership projected from legacy stars; system owner uses planet 1 and transfer turns default to 0.");
    }
    array_push(_notes, $"Compatibility actors created for {array_length(_factions)} legacy factions with non-zero disposition or owned territory.");
    array_push(_notes, "Player actor projected from the legacy chapter name.");
    array_push(_notes, "Interaction and transfer turns default to 0 because legacy saves do not record them.");
    array_push(_notes, "No facts, knowledge, conflicts, decisions, or obligations were invented.");
    if (_resolved == POLITICAL_MIGRATION_TRANSFORMED) {
        array_push(_notes, "Legacy save classified TRANSFORMADO; only explicit legacy fields were mapped.");
    }

    _state.actors = _actors;
    _state.relations = _relations;
    _state.ownership = _ownership;
    _state.migration_history = [{
        from_version: 0,
        to_version: POLITICAL_SCHEMA_VERSION,
        classification: _resolved,
        source: political_migration_source_name(_game_save),
        turn: _turn,
        notes: _notes,
    }];
    political_state_sort(_state);
    political_state_validate(_state, "Political state (migrated)");
    return _state;
}

/// @desc Migrates any political state value to the current schema version.
/// @param {Struct} _state The state or legacy save to migrate.
/// @returns {Struct}
function political_migrate_state(_state) {
    if (!is_struct(_state)) {
        throw $"[Political] Migration expected a struct, got {typeof(_state)}";
    }
    var _version = political_state_get_version(_state);
    if (_version > POLITICAL_SCHEMA_VERSION) {
        throw "[Political] Cannot migrate future schema version " + string(_version);
    }
    if (_version == POLITICAL_SCHEMA_VERSION) {
        var _copy = political_state_clone_plain(_state, "Political state (migration)");
        _copy[$ POLITICAL_SCHEMA_VERSION_KEY] = POLITICAL_SCHEMA_VERSION;
        if (struct_exists(_copy, POLITICAL_LEGACY_VERSION_KEY)) {
            variable_struct_remove(_copy, POLITICAL_LEGACY_VERSION_KEY);
        }
        political_state_sort(_copy);
        political_state_validate(_copy, "Political state (migration)");
        return _copy;
    }
    if (_version == 0) {
        return political_migrate_0_to_1(_state);
    }
    throw "[Political] No migration path from schema version " + string(_version);
}

/// M1-G: deterministic political seed for a newly generated game.

/// @desc Resolves the live player home system when no explicit option is supplied.
/// @returns {String}
function _new_game_seed_resolve_home_system() {
    if (instance_exists(obj_controller) && obj_controller.player_home_star != noone) {
        return location_resolve_system_id(obj_controller.player_home_star);
    }
    if (instance_exists(obj_ini) && is_string(obj_ini.home_name) && obj_ini.home_name != "" && obj_ini.home_name != "random") {
        return location_resolve_system_id(obj_ini.home_name);
    }
    var _home_star = noone;
    with (obj_star) {
        if (owner == eFACTION.PLAYER) {
            _home_star = id;
            break;
        }
    }
    if (_home_star == noone) {
        throw "[New Game Seed] home_system was not provided and no player home star exists";
    }
    return location_ensure_system_id(_home_star);
}

/// @desc Seeds the home system ownership from the live star's legacy p_owner values.
/// The player's real homeworld gets the player actor; other planets keep their faction owner.
/// @param {String} _home_system Durable home system ID.
/// @param {String} _player_id Player actor ID.
/// @returns {Bool}
function _new_game_seed_seed_home_ownership(_home_system, _player_id) {
    var _star = location_find_star_by_system_id(_home_system);
    if (_star == noone) {
        territory_owner_set(_home_system, location_planet_key(0), _player_id);
        return true;
    }

    var _player_planet_found = false;
    for (var planet = 1; planet <= _star.planets; planet++) {
        var _faction = _star.p_owner[planet];
        if (_faction == eFACTION.PLAYER) {
            territory_owner_set(_home_system, location_planet_key(planet - 1), _player_id);
            _player_planet_found = true;
            continue;
        }
        if (_faction > eFACTION.PLAYER && _faction < eFACTION._COUNT) {
            territory_owner_set(_home_system, location_planet_key(planet - 1), political_faction_actor_id(_faction));
        }
    }
    if (!_player_planet_found) {
        territory_owner_set(_home_system, location_planet_key(0), _player_id);
    }
    territory_ownership_get(_home_system).system_owner_actor_id = _player_id;
    return true;
}

/// @desc Initializes a complete new-game political state from the legacy baseline.
/// @param {String} _chapter_name Player chapter display name.
/// @param {Real} _faction_ref Player eFACTION value.
/// @param {Struct|Undefined} _options Optional home_system override; other keys are ignored.
/// @returns {Bool}
function new_game_seed_init(_chapter_name, _faction_ref = eFACTION.PLAYER, _options = undefined) {
    var _home_system_option = undefined;
    if (!is_undefined(_options)) {
        if (!is_struct(_options)) {
            throw $"[New Game Seed] Options expected a struct, got {typeof(_options)}";
        }
        if (struct_exists(_options, "home_system")) {
            _home_system_option = _options.home_system;
            if (!is_string(_home_system_option) || _home_system_option == "") {
                throw "[New Game Seed] options.home_system must be a non-empty string";
            }
        }
    }

    var _home_system = "";
    if (is_undefined(_home_system_option)) {
        _home_system = _new_game_seed_resolve_home_system();
    } else {
        _home_system = location_resolve_system_id(_home_system_option);
    }

    political_state_reset(0);

    var _player_id = actor_registry_create({
        actor_id: POLITICAL_PLAYER_ACTOR_ID,
        actor_type: ACTOR_TYPE_PLAYER_CHAPTER,
        faction_ref: _faction_ref,
        display_name: _chapter_name,
        home_system_id: _home_system,
        capabilities: {military: 50, political: 50},
        tags: ["player", "loyalist"],
    });

    for (var faction = eFACTION.PLAYER + 1; faction < eFACTION._COUNT; faction++) {
        var _actor_id = actor_registry_create({
            actor_id: political_faction_actor_id(faction),
            actor_type: ACTOR_TYPE_COMPATIBILITY_MACRO,
            faction_ref: faction,
            display_name: global.faction_names[faction],
            home_system_id: "",
            status: POLITICAL_STATUS_ACTIVE,
            capabilities: {},
            relations: [],
            memory_fact_ids: [],
            goals: [],
            tags: [],
        });

        var _opinion = clamp(obj_controller.disposition[faction], -100, 100);
        var _confidence = political_relation_default_confidence();
        _confidence.opinion = 100;
        _confidence.affinity = 100;
        _confidence.hostility = 100;
        var _legal_status = compat_faction_status_to_legal_status(obj_controller.faction_status[faction]);
        relation_create(
            _player_id,
            _actor_id,
            _opinion,
            0,
            0,
            0,
            max(_opinion, 0),
            max(-_opinion, 0),
            0,
            _confidence,
            _legal_status
        );
        relation_create(_actor_id, _player_id, 100);
    }

    compat_adapter_import_legacy_ownership();
    _new_game_seed_seed_home_ownership(_home_system, _player_id);

    var _fact_id = fact_registry_create({
        scope: "global",
        subject_id: _home_system,
        content: {type: "founding", chapter: _player_id, founder: "Temperus Maximus"},
        confirmed: true,
        source_actor: _player_id,
        source_turn: 0,
    });
    knowledge_set(_player_id, _fact_id, 100, POLITICAL_STANCE_FRIENDLY);

    with (obj_p_fleet) {
        compat_fleets_set_actor(id, _player_id);
        compat_fleets_set_order(id, "none");
    }

    compat_adapter_init();
    var _state = political_state_get();
    political_state_validate(_state, "New Game Seed");

    LOGGER.info($"New Game Seed validated: {array_length(_state.actors)} actors, {array_length(_state.relations)} relations");
    return true;
}

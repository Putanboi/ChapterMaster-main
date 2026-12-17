/// M1-G: deterministic political seed for a newly generated game.

/// @desc Initializes a complete new-game political state and saves the generated game.
/// @param {String} _chapter_name Player chapter display name.
/// @param {Real} _faction_ref Player eFACTION value.
/// @param {Struct|Undefined} _options Optional difficulty, sector_name, chapter_type, and home_system values.
/// Only home_system changes the political seed; legacy setup owns the other new-game settings.
/// @returns {Bool}
function new_game_seed_init(_chapter_name, _faction_ref = eFACTION.PLAYER, _options = undefined) {
    var _home_system = "system_terra";
    if (!is_undefined(_options)) {
        if (!is_struct(_options)) {
            throw $"[New Game Seed] Options expected a struct, got {typeof(_options)}";
        }
        if (struct_exists(_options, "home_system")) {
            _home_system = _options.home_system;
        }
    }

    political_state_reset(0);

    var _player_id = actor_registry_create({actor_id: POLITICAL_PLAYER_ACTOR_ID, actor_type: ACTOR_TYPE_PLAYER_CHAPTER, faction_ref: _faction_ref, display_name: _chapter_name, home_system_id: _home_system, capabilities: {military: 50, political: 50}, tags: ["player", "loyalist"]});

    var _factions = [
        {
            faction_ref: eFACTION.IMPERIUM,
            opinion: 10,
        },
        {
            faction_ref: eFACTION.MECHANICUS,
            opinion: 0,
        },
        {
            faction_ref: eFACTION.INQUISITION,
            opinion: -10,
        },
        {
            faction_ref: eFACTION.ECCLESIARCHY,
            opinion: 5,
        },
        {
            faction_ref: eFACTION.ELDAR,
            opinion: -20,
        },
        {
            faction_ref: eFACTION.ORK,
            opinion: -80,
        },
        {
            faction_ref: eFACTION.TAU,
            opinion: -10,
        },
        {
            faction_ref: eFACTION.TYRANIDS,
            opinion: -100,
        },
        {
            faction_ref: eFACTION.CHAOS,
            opinion: -100,
        },
    ];

    for (var i = 0; i < array_length(_factions); i++) {
        var _faction = _factions[i];
        var _actor_id = actor_registry_create({actor_id: political_faction_actor_id(_faction.faction_ref), actor_type: ACTOR_TYPE_COMPATIBILITY_MACRO, faction_ref: _faction.faction_ref, display_name: global.faction_names[_faction.faction_ref], home_system_id: "", status: POLITICAL_STATUS_ACTIVE, capabilities: {}, relations: [], memory_fact_ids: [], goals: [], tags: []});
        relation_create(_player_id, _actor_id, _faction.opinion);
        relation_create(_actor_id, _player_id, 100);
    }

    territory_owner_set(_home_system, location_planet_key(0), _player_id);

    var _fact_id = fact_registry_create({scope: "global", subject_id: _home_system, content: {type: "founding", chapter: _player_id, founder: "Temperus Maximus"}, confirmed: true, source_actor: _player_id, source_turn: 0});
    knowledge_set(_player_id, _fact_id, 100, POLITICAL_STANCE_FRIENDLY);

    with (obj_p_fleet) {
        compat_fleets_set_actor(id, _player_id);
        compat_fleets_set_order(id, "none");
    }

    compat_adapter_sync_all();
    var _state = political_state_get();
    political_state_validate(_state, "New Game Seed");

    // The existing autosave pipeline creates obj_saveload and persists Political with the full game.
    scr_autosave();

    LOGGER.info($"New Game Seed validated: {array_length(_state.actors)} actors, {array_length(_state.relations)} relations");
    return true;
}

/// M1-G: reference actor definitions for examples and pre-gameplay validation.

/// @desc Returns an example player chapter definition.
/// @param {String} _display_name Chapter display name.
/// @param {String} _home_system_id Durable home system ID.
/// @returns {Struct} Normalized actor payload.
function actor_definition_example_player(_display_name = "Raven Guard", _home_system_id = "system_deliverance") {
    return actor_definition_create({
        actor_id: POLITICAL_PLAYER_ACTOR_ID,
        actor_type: ACTOR_TYPE_PLAYER_CHAPTER,
        faction_ref: eFACTION.PLAYER,
        display_name: _display_name,
        home_system_id: _home_system_id,
        capabilities: {military: 100, political: 75},
        goals: [],
        tags: ["player", "loyalist", "codex_compliant"],
    }, "Player example");
}

/// @desc Returns an example NPC chapter definition.
/// @param {String} _display_name Chapter display name.
/// @param {String} _home_system_id Durable home system ID.
/// @param {Real} _faction_ref Legacy faction reference.
/// @returns {Struct} Normalized actor payload.
function actor_definition_example_npc_chapter(_display_name = "Crimson Fists", _home_system_id = "system_rynn", _faction_ref = eFACTION.IMPERIUM) {
    return actor_definition_format_npc_chapter(
        _display_name,
        _home_system_id,
        _faction_ref,
        {military: 70, political: 45},
        ["loyalist"]
    );
}

/// @desc Returns an example imperial authority definition.
/// @param {String} _display_name Authority display name.
/// @param {String} _home_system_id Durable home system ID.
/// @returns {Struct} Normalized actor payload.
function actor_definition_example_imperial_authority(_display_name = "Sector Command", _home_system_id = "system_deliverance") {
    return actor_definition_create({
        actor_id: actor_definition_generate_id(ACTOR_TYPE_IMPERIAL_AUTHORITY, _display_name),
        actor_type: ACTOR_TYPE_IMPERIAL_AUTHORITY,
        faction_ref: eFACTION.IMPERIUM,
        display_name: _display_name,
        home_system_id: _home_system_id,
        capabilities: {military: 60, political: 90},
        goals: [],
        tags: ["imperial", "authority"],
    }, "Imperial authority example");
}

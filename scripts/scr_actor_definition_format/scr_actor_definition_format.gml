/// M1-G: pre-gameplay definition format for actor profiles.

/// @desc Returns the fields used by the normalized NPC Chapter definition payload.
/// The full accepted actor schema lives in actor_definition_fields().
/// @returns {Array<String>}
function actor_definition_format_fields() {
    static _fields = [
        "actor_id",
        "actor_type",
        "faction_ref",
        "display_name",
        "home_system_id",
        "capabilities",
        "goals",
        "tags",
    ];
    return _fields;
}

/// @desc Builds a normalized NPC chapter definition without mutating political state.
/// @param {String} _display_name Chapter display name.
/// @param {String} _home_system_id Durable home system ID.
/// @param {Real} _faction_ref Legacy faction reference; defaults to the Imperium.
/// @param {Struct|Undefined} _capabilities Optional capability values.
/// @param {Array<String>|Undefined} _tags Optional tags.
/// @returns {Struct} Normalized actor payload.
function actor_definition_format_npc_chapter(_display_name, _home_system_id, _faction_ref = eFACTION.IMPERIUM, _capabilities = undefined, _tags = undefined) {
    var _payload = {
        actor_id: actor_definition_generate_id(ACTOR_TYPE_NPC_CHAPTER, _display_name),
        actor_type: ACTOR_TYPE_NPC_CHAPTER,
        faction_ref: _faction_ref,
        display_name: _display_name,
        home_system_id: _home_system_id,
        capabilities: is_undefined(_capabilities) ? {military: 50, political: 50} : _capabilities,
        goals: [],
        tags: is_undefined(_tags) ? ["loyalist"] : _tags,
    };
    return actor_definition_create(_payload, "NPC Chapter definition");
}

/// M2: NPC Chapter registry lifecycle. Chapters are actor-backed tombstones.
/// Chapter profile state lives in global.political_state.npc_chapters keyed by actor_id.

/// @desc Returns an NPC Chapter profile by actor ID, including destroyed tombstones.
/// @param {String} _actor_id The stable Chapter actor ID.
/// @returns {Struct|Undefined}
function npc_chapter_registry_get(_actor_id) {
    if (!is_string(_actor_id) || _actor_id == "") {
        return undefined;
    }
    var _state = political_state_get();
    if (!struct_exists(_state, "npc_chapters") || !is_struct(_state.npc_chapters)) {
        return undefined;
    }
    if (!struct_exists(_state.npc_chapters, _actor_id)) {
        return undefined;
    }
    return political_state_clone_plain(
        _state.npc_chapters[$ _actor_id],
        $"NPC Chapter '{_actor_id}' query"
    );
}

/// @desc Commits an already validated Chapter profile candidate.
/// @param {Struct} _profile The validated profile candidate.
/// @returns {Struct} The committed profile.
function npc_chapter_registry_commit(_profile) {
    var _state = npc_chapter_state_ensure();
    _state.npc_chapters[$ _profile.actor_id] = _profile;
    return _profile;
}

/// @desc Returns true when an NPC Chapter profile exists, including tombstones.
/// @param {String} _actor_id The stable Chapter actor ID.
/// @returns {Bool}
function npc_chapter_registry_exists(_actor_id) {
    return !is_undefined(npc_chapter_registry_get(_actor_id));
}

/// @desc Throws when an NPC Chapter is missing or tombstoned.
/// @param {String} _actor_id The stable Chapter actor ID.
/// @param {String} _operation Caller operation label.
/// @returns {Bool}
function npc_chapter_registry_assert_mutable(_actor_id, _operation = "Update") {
    var _chapter = npc_chapter_registry_get(_actor_id);
    if (is_undefined(_chapter)) {
        throw $"[NPC Chapter] {_operation}: unknown NPC Chapter '{_actor_id}'";
    }
    if (_chapter.status == POLITICAL_STATUS_DESTROYED || _chapter.status == POLITICAL_STATUS_INACTIVE) {
        throw $"[NPC Chapter] {_operation}: '{_actor_id}' is not active (status '{_chapter.status}')";
    }
    return true;
}

/// @desc Generates an unused NPC Chapter actor ID from a display name.
/// @param {String} _display_name The Chapter display name.
/// @returns {String}
function npc_chapter_registry_generate_id(_display_name) {
    var _base = actor_definition_generate_id(ACTOR_TYPE_NPC_CHAPTER, _display_name);
    var _candidate = _base;
    var _suffix = 2;
    while (actor_registry_exists(_candidate) || npc_chapter_registry_exists(_candidate)) {
        _candidate = _base + "_" + string(_suffix);
        _suffix++;
    }
    return _candidate;
}

/// @desc Normalizes the actor-compatible capabilities struct for an NPC Chapter.
/// @param {Struct} _data The raw chapter payload.
/// @returns {Struct}
function npc_chapter_registry_actor_capabilities(_data) {
    var _source = undefined;
    if (struct_exists(_data, "capabilities") && is_struct(_data.capabilities)) {
        _source = _data.capabilities;
    } else if (struct_exists(_data, "strategic_capability") && is_struct(_data.strategic_capability)) {
        _source = _data.strategic_capability;
    } else if (struct_exists(_data, "capability") && is_struct(_data.capability)) {
        _source = _data.capability;
    }
    if (is_undefined(_source)) {
        return {};
    }
    var _capabilities = {};
    var _names = struct_get_names(_source);
    for (var i = 0; i < array_length(_names); i++) {
        var _value = _source[$ _names[i]];
        if (!is_real(_value)) {
            throw $"[NPC Chapter] capabilities.{_names[i]}: expected a real";
        }
        _capabilities[$ _names[i]] = _value;
    }
    return _capabilities;
}

/// @desc Creates an NPC Chapter actor plus its M2 profile.
/// Accepts either npc_chapter_registry_create(_data) or
/// npc_chapter_registry_create(_actor_id, _data_or_display_name, _home_system_id).
/// Direct autonomy values are ignored; autonomy is derived by npc_autonomy_calculate().
/// @param {Struct|String} _first Payload struct or explicit actor ID.
/// @param {Struct|String|Undefined} _second Payload, display name, or home system.
/// @param {String|Undefined} _third Optional home system ID when using flat arguments.
/// @returns {String} The created actor ID.
function npc_chapter_registry_create(_first, _second = undefined, _third = undefined) {
    var _data = {};
    var _explicit_actor_id = "";
    if (is_struct(_first)) {
        _data = political_state_clone_plain(_first, "NPC Chapter create payload");
        if (is_string(_second) && _second != "") {
            _explicit_actor_id = _second;
        }
    } else if (is_string(_first) && _first != "") {
        _explicit_actor_id = _first;
        if (is_struct(_second)) {
            _data = political_state_clone_plain(_second, "NPC Chapter create payload");
        } else if (is_string(_second) && _second != "") {
            _data = { display_name: _second };
            if (is_string(_third) && _third != "") {
                _data.home_system_id = _third;
            }
        } else if (is_undefined(_second)) {
            _data = {};
        } else {
            throw $"[NPC Chapter] Create expected a struct or display name as second argument, got {typeof(_second)}";
        }
    } else {
        throw $"[NPC Chapter] Create expected a payload struct or actor ID string, got {typeof(_first)}";
    }
    if (_explicit_actor_id != "") {
        if (struct_exists(_data, "actor_id") && _data.actor_id != _explicit_actor_id) {
            throw $"[NPC Chapter] Explicit actor ID '{_explicit_actor_id}' conflicts with payload actor_id '{_data.actor_id}'";
        }
        _data.actor_id = _explicit_actor_id;
    }
    var _display_name = _explicit_actor_id;
    if (struct_exists(_data, "display_name")) {
        _display_name = _data.display_name;
    } else if (struct_exists(_data, "name")) {
        _display_name = _data.name;
    }
    if (!is_string(_display_name) || _display_name == "") {
        throw "[NPC Chapter] Create requires a non-empty display_name (or name)";
    }
    var _actor_id = struct_exists(_data, "actor_id") ? _data.actor_id : npc_chapter_registry_generate_id(_display_name);
    if (!is_string(_actor_id) || _actor_id == "") {
        throw "[NPC Chapter] actor_id must be a non-empty string";
    }
    if (actor_registry_exists(_actor_id) || npc_chapter_registry_exists(_actor_id)) {
        throw $"[NPC Chapter] Duplicate actor_id '{_actor_id}'";
    }

    var _home_system_id = "";
    if (struct_exists(_data, "home_system_id")) {
        if (!is_string(_data.home_system_id)) {
            throw "[NPC Chapter] home_system_id must be a string";
        }
        _home_system_id = _data.home_system_id;
    } else if (struct_exists(_data, "home") && is_struct(_data.home) && struct_exists(_data.home, "system_id") && is_string(_data.home.system_id)) {
        _home_system_id = _data.home.system_id;
    }
    var _faction_ref = struct_exists(_data, "faction_ref") ? _data.faction_ref : eFACTION.IMPERIUM;
    if (!is_numeric(_faction_ref) || _faction_ref < 0 || _faction_ref >= eFACTION._COUNT) {
        throw $"[NPC Chapter] Invalid faction_ref '{_faction_ref}'";
    }
    var _status = struct_exists(_data, "status") ? _data.status : POLITICAL_STATUS_ACTIVE;
    if (!is_string(_status) || !array_contains(political_actor_statuses(), _status)) {
        throw $"[NPC Chapter] Invalid actor status '{_status}'";
    }
    var _tags = [];
    if (struct_exists(_data, "tags")) {
        if (!is_array(_data.tags)) {
            throw "[NPC Chapter] tags must be an array of strings";
        }
        for (var t = 0; t < array_length(_data.tags); t++) {
            if (!is_string(_data.tags[t])) {
                throw $"[NPC Chapter] tags must contain only strings";
            }
            array_push(_tags, _data.tags[t]);
        }
    } else {
        array_push(_tags, "npc");
    }
    var _actor_payload = {
        actor_id: _actor_id,
        actor_type: ACTOR_TYPE_NPC_CHAPTER,
        faction_ref: _faction_ref,
        display_name: _display_name,
        status: _status,
        home_system_id: _home_system_id,
        capabilities: npc_chapter_registry_actor_capabilities(_data),
        relations: [],
        memory_fact_ids: [],
        goals: [],
        tags: _tags,
    };
    if (_status == POLITICAL_STATUS_DESTROYED) {
        _actor_payload.destroyed_turn = political_runtime_turn();
    }
    var _profile_data = _data;
    _profile_data.actor_id = _actor_id;
    _profile_data.display_name = _display_name;
    _profile_data.home_system_id = _home_system_id;
    var _profile = npc_chapter_definition_create(_profile_data, _actor_id);
    _profile.status = _status;
    if (_status == POLITICAL_STATUS_DESTROYED) {
        _profile.destroyed_turn = _actor_payload.destroyed_turn;
    }
    var _turn = political_runtime_turn();
    _profile.autonomy = npc_autonomy_derive(_profile, _turn);
    _profile.updated_turn = _turn;
    npc_chapter_definition_validate(_profile, $"NPC Chapter '{_actor_id}'");
    actor_registry_create(_actor_payload);
    npc_chapter_registry_commit(_profile);
    LOGGER.info($"NPC Chapter created: {_actor_id} ({_display_name})");
    return _actor_id;
}

/// @desc Updates editable NPC Chapter profile fields and its actor projection.
/// Nested politics, loyalty, and leader transitions should use their dedicated APIs.
/// @param {String} _actor_id The Chapter actor ID.
/// @param {Struct} _data Partial profile fields.
/// @returns {Bool} False when the Chapter does not exist.
function npc_chapter_registry_update(_actor_id, _data) {
    var _chapter = npc_chapter_registry_get(_actor_id);
    if (is_undefined(_chapter)) {
        return false;
    }
    npc_chapter_registry_assert_mutable(_actor_id, "Update");
    if (!is_struct(_data)) {
        throw $"[NPC Chapter] Update expected a struct, got {typeof(_data)}";
    }
    if (struct_exists(_data, "actor_id") && _data.actor_id != _actor_id) {
        throw $"[NPC Chapter] '{_actor_id}' cannot be renamed: actor IDs are stable";
    }
    var _turn = political_runtime_turn();
    var _candidate = political_state_clone_plain(_chapter, "NPC Chapter update candidate");
    var _actor_changes = {};
    var _simple_strings = ["display_name", "chapter_seed", "progenitor", "origin", "doctrine", "legal_status", "legal_status_summary"];
    for (var i = 0; i < array_length(_simple_strings); i++) {
        var _field = _simple_strings[i];
        if (!struct_exists(_data, _field)) {
            continue;
        }
        if (!is_string(_data[$ _field]) || _data[$ _field] == "") {
            throw $"[NPC Chapter] Update.{_field}: expected a non-empty string";
        }
        var _value = _data[$ _field];
        if (_field == "doctrine" || _field == "legal_status" || _field == "legal_status_summary") {
            _value = string_lower(_value);
        }
        _candidate[$ _field] = _value;
    }
    if (struct_exists(_data, "doctrine")) {
        if (!array_contains(npc_chapter_definition_doctrines(), _candidate.doctrine)) {
            throw $"[NPC Chapter] Update.doctrine: invalid doctrine '{_candidate.doctrine}'";
        }
    }
    if (struct_exists(_data, "legal_status")) {
        if (!array_contains(npc_chapter_definition_legal_statuses(), _candidate.legal_status)) {
            throw $"[NPC Chapter] Update.legal_status: invalid status '{_candidate.legal_status}'";
        }
        _candidate.legal_status_summary = _candidate.legal_status;
    } else if (struct_exists(_data, "legal_status_summary")) {
        if (_candidate.legal_status_summary != _candidate.legal_status) {
            throw "[NPC Chapter] Update.legal_status_summary must match legal_status";
        }
    }
    if (struct_exists(_data, "home_system_id")) {
        if (!is_string(_data.home_system_id)) {
            throw "[NPC Chapter] Update.home_system_id must be a string";
        }
        _candidate.home_system_id = _data.home_system_id;
        _candidate.home.system_id = _data.home_system_id;
        _actor_changes.home_system_id = _data.home_system_id;
    }
    var _posture_value = undefined;
    if (struct_exists(_data, "posture")) {
        _posture_value = _data.posture;
    } else if (struct_exists(_data, "fleet_posture")) {
        _posture_value = _data.fleet_posture;
    }
    if (!is_undefined(_posture_value)) {
        if (!is_string(_posture_value)) {
            throw $"[NPC Chapter] Update.posture: invalid posture '{_posture_value}'";
        }
        _posture_value = string_lower(_posture_value);
        if (!array_contains(npc_chapter_definition_fleet_postures(), _posture_value)) {
            throw $"[NPC Chapter] Update.posture: invalid posture '{_posture_value}'";
        }
        _candidate.posture = _posture_value;
        _candidate.fleet_posture = _posture_value;
    }
    if (struct_exists(_data, "methods")) {
        if (!is_array(_data.methods)) {
            throw "[NPC Chapter] Update.methods must be an array of strings";
        }
        for (var m = 0; m < array_length(_data.methods); m++) {
            if (!is_string(_data.methods[m])) {
                throw "[NPC Chapter] Update.methods must contain only strings";
            }
        }
        _candidate.methods = variable_clone(_data.methods);
    }
    if (struct_exists(_data, "strategic_capability")) {
        if (!is_struct(_data.strategic_capability)) {
            throw "[NPC Chapter] Update.strategic_capability must be a struct";
        }
        var _capability = {};
        var _cap_names = struct_get_names(_data.strategic_capability);
        for (var c = 0; c < array_length(_cap_names); c++) {
            var _cap_value = _data.strategic_capability[$ _cap_names[c]];
            if (!is_real(_cap_value)) {
                throw $"[NPC Chapter] Update.strategic_capability.{_cap_names[c]} must be a real";
            }
            _capability[$ _cap_names[c]] = _cap_value;
        }
        _candidate.strategic_capability = _capability;
        _actor_changes.capabilities = _capability;
    }
    if (struct_exists(_data, "obligations")) {
        if (!is_array(_data.obligations)) {
            throw "[NPC Chapter] Update.obligations must be an array of structs";
        }
        var _obligations = [];
        for (var o = 0; o < array_length(_data.obligations); o++) {
            if (!is_struct(_data.obligations[o])) {
                throw $"[NPC Chapter] Update.obligations must contain structs";
            }
            array_push(_obligations, political_state_clone_plain(_data.obligations[o], $"NPC Chapter obligations[{o}]"));
        }
        _candidate.obligations = _obligations;
    }
    if (struct_exists(_data, "internal_politics")) {
        _candidate.internal_politics = npc_internal_politics_normalize(_data.internal_politics, _candidate.internal_politics);
    }
    if (struct_exists(_data, "leader")) {
        _candidate.leader = npc_leader_normalize(_data.leader, _actor_id, _candidate.display_name, _turn, _candidate.leader);
    }
    if (struct_exists(_data, "loyalty")) {
        _candidate.loyalty = npc_loyalty_normalize(_data.loyalty, _candidate.loyalty, _actor_id);
    }
    if (struct_exists(_data, "display_name")) {
        _actor_changes.display_name = _candidate.display_name;
    }
    _candidate.autonomy = npc_autonomy_derive(_candidate, _turn);
    _candidate.updated_turn = _turn;
    npc_chapter_definition_validate(_candidate, $"NPC Chapter '{_actor_id}'");
    var _actor_candidate = undefined;
    if (array_length(struct_get_names(_actor_changes)) > 0) {
        var _actor = actor_registry_get(_actor_id);
        _actor_candidate = actor_definition_create(
            actor_definition_merge(_actor, _actor_changes),
            $"NPC Chapter actor '{_actor_id}' update"
        );
    }
    if (!is_undefined(_actor_candidate)) {
        var _actor_names = struct_get_names(_actor_candidate);
        for (var a = 0; a < array_length(_actor_names); a++) {
            _actor[$ _actor_names[a]] = _actor_candidate[$ _actor_names[a]];
        }
    }
    npc_chapter_registry_commit(_candidate);
    return true;
}

/// @desc Tombstones an NPC Chapter actor and preserves its profile in state.
/// @param {String} _actor_id The Chapter actor ID.
/// @returns {Bool} False when missing or already destroyed.
function npc_chapter_registry_destroy(_actor_id) {
    var _chapter = npc_chapter_registry_get(_actor_id);
    if (is_undefined(_chapter)) {
        return false;
    }
    if (_chapter.status == POLITICAL_STATUS_DESTROYED) {
        return false;
    }
    npc_chapter_registry_assert_mutable(_actor_id, "Destroy");
    var _turn = political_runtime_turn();
    var _actor = actor_registry_get(_actor_id);
    if (is_undefined(_actor)) {
        throw $"[NPC Chapter] Destroy found no actor record for '{_actor_id}'";
    }
    var _candidate = political_state_clone_plain(_chapter, "NPC Chapter destroy candidate");
    _candidate.status = POLITICAL_STATUS_DESTROYED;
    _candidate.destroyed_turn = _turn;
    _candidate.updated_turn = _turn;
    npc_chapter_definition_validate(_candidate, $"NPC Chapter '{_actor_id}' destroy");
    if (_actor.status != POLITICAL_STATUS_DESTROYED) {
        actor_registry_destroy(_actor_id);
    }
    npc_chapter_registry_commit(_candidate);
    LOGGER.info($"NPC Chapter tombstoned: {_actor_id} at turn {_turn}");
    return true;
}

/// @desc Alias for npc_chapter_registry_destroy().
/// @param {String} _actor_id The Chapter actor ID.
/// @returns {Bool}
function npc_chapter_registry_delete(_actor_id) {
    return npc_chapter_registry_destroy(_actor_id);
}

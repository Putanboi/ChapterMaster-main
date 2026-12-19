/// M2: NPC Chapter aggregate profile definition, normalization, and validation.
/// The chapter actor stays an M1 actor; M2 state lives in
/// global.political_state.npc_chapters keyed by the stable actor_id.

#macro NPC_CHAPTER_ACTOR_TYPE "npc_chapter"
#macro NPC_CHAPTER_DEFAULT_DOCTRINE "line"
#macro NPC_CHAPTER_DEFAULT_POSTURE "homeworld"
#macro NPC_CHAPTER_DEFAULT_LEGAL_STATUS "imperial_subject"

/// @desc Returns the accepted NPC Chapter combat doctrines.
/// @returns {Array<String>}
function npc_chapter_definition_doctrines() {
    static _doctrines = [
        "assault",
        "siege",
        "line",
        "scout",
        "reserve",
        "specialist",
        "naval",
        "nomad",
        "zealous",
        "guerrilla",
    ];
    return _doctrines;
}

/// @desc Returns the example political methods accepted in method lists.
/// @returns {Array<String>}
function npc_chapter_definition_methods() {
    static _methods = [
        "honor_bound",
        "isolationist",
        "expansionist",
        "pragmatic",
        "opportunist",
        "vengeful",
        "loyal",
        "zealous",
        "protective",
        "martial",
        "mercantile",
    ];
    return _methods;
}

/// @desc Returns the accepted fleet postures.
/// @returns {Array<String>}
function npc_chapter_definition_fleet_postures() {
    static _postures = [
        "homeworld",
        "fleet_based",
        "penitent",
        "nomad",
    ];
    return _postures;
}

/// @desc Returns the accepted authority-scoped legal status labels.
/// @returns {Array<String>}
function npc_chapter_definition_legal_statuses() {
    static _statuses = [
        "imperial_subject",
        "provisional_charter",
        "autonomous_unrecognized",
        "autonomous_recognized",
        "secessionist",
        "excommunicate",
        "destroyed",
        "successor_pending",
    ];
    return _statuses;
}

/// @desc Returns the accepted succession rules.
/// @returns {Array<String>}
function npc_chapter_definition_succession_rules() {
    static _rules = [
        "challenge",
        "trial_by_combat",
        "trial_by_challenge",
        "election",
        "merit",
        "appointment",
        "seniority",
        "hereditary",
        "successor_named",
    ];
    return _rules;
}

/// @desc Returns the four aggregate internal politics groups.
/// @returns {Array<String>}
function npc_chapter_definition_internal_groups() {
    static _groups = [
        "loyalists",
        "reformists",
        "separatists",
        "uncommitted",
    ];
    return _groups;
}

/// @desc Validates a string array field and returns a cloned array.
/// @param {Any} _value The candidate array.
/// @param {String} _field The field label.
/// @param {String} _context Error context prefix.
/// @returns {Array<String>}
function npc_chapter_definition_string_array(_value, _field, _context) {
    if (is_undefined(_value)) {
        return [];
    }
    if (!is_array(_value)) {
        throw $"[NPC] {_context}.{_field}: expected an array of strings";
    }
    var _copy = [];
    for (var i = 0; i < array_length(_value); i++) {
        if (!is_string(_value[i])) {
            throw $"[NPC] {_context}.{_field}[{i}]: expected a string";
        }
        array_push(_copy, _value[i]);
    }
    return _copy;
}

/// @desc Validates a numeric struct field and returns a cloned struct.
/// @param {Any} _value The candidate struct.
/// @param {String} _field The field label.
/// @param {String} _context Error context prefix.
/// @returns {Struct}
function npc_chapter_definition_numeric_struct(_value, _field, _context) {
    if (is_undefined(_value)) {
        return {};
    }
    if (!is_struct(_value)) {
        throw $"[NPC] {_context}.{_field}: expected a struct";
    }
    var _copy = {};
    var _names = struct_get_names(_value);
    for (var i = 0; i < array_length(_names); i++) {
        var _name = _names[i];
        var _entry = _value[$ _name];
        if (!is_real(_entry)) {
            throw $"[NPC] {_context}.{_field}.{_name}: expected a real";
        }
        _copy[$ _name] = _entry;
    }
    return _copy;
}

/// @desc Builds a normalized NPC Chapter profile for an existing actor ID.
/// Direct autonomy values are ignored because autonomy is derived from state.
/// @param {Struct} _data Raw chapter profile payload.
/// @param {String} _actor_id The stable actor ID.
/// @returns {Struct}
function npc_chapter_definition_create(_data, _actor_id) {
    if (!is_struct(_data)) {
        throw $"[NPC] Definition expected a struct, got {typeof(_data)}";
    }
    if (struct_exists(_data, "economy")) {
        throw "[NPC] economy is reserved and not supported in M2";
    }

    var _display_name = struct_exists(_data, "display_name") ? _data.display_name : (struct_exists(_data, "name") ? _data.name : _actor_id);
    if (!is_string(_display_name) || _display_name == "") {
        _display_name = _actor_id;
    }
    var _turn = political_runtime_turn();

    var _seed = struct_exists(_data, "chapter_seed") ? _data.chapter_seed : actor_definition_slug(_display_name);
    if (!is_string(_seed) || _seed == "") {
        _seed = actor_definition_slug(_display_name);
    }
    var _progenitor = struct_exists(_data, "progenitor") ? _data.progenitor : "";
    if (!is_string(_progenitor)) {
        throw "[NPC] Definition.progenitor: expected a string";
    }
    var _origin = struct_exists(_data, "origin") ? _data.origin : "";
    if (!is_string(_origin)) {
        throw "[NPC] Definition.origin: expected a string";
    }

    var _doctrine = struct_exists(_data, "doctrine") ? string_lower(_data.doctrine) : NPC_CHAPTER_DEFAULT_DOCTRINE;
    if (!is_string(_doctrine) || !array_contains(npc_chapter_definition_doctrines(), _doctrine)) {
        throw $"[NPC] Definition.doctrine: invalid doctrine '{_doctrine}'";
    }
    var _methods = [];
    if (struct_exists(_data, "methods")) {
        _methods = npc_chapter_definition_string_array(_data.methods, "methods", "Definition");
    }

    var _posture_value = NPC_CHAPTER_DEFAULT_POSTURE;
    if (struct_exists(_data, "fleet_posture")) {
        _posture_value = _data.fleet_posture;
    } else if (struct_exists(_data, "posture")) {
        _posture_value = _data.posture;
    }
    if (!is_string(_posture_value)) {
        throw "[NPC] Definition.posture: expected a string";
    }
    _posture_value = string_lower(_posture_value);
    if (!array_contains(npc_chapter_definition_fleet_postures(), _posture_value)) {
        throw $"[NPC] Definition.posture: invalid fleet posture '{_posture_value}'";
    }

    var _home = { system_id: "", planet_index: 0, recruiting_system_id: "" };
    if (struct_exists(_data, "home") && is_struct(_data.home)) {
        var _home_data = _data.home;
        if (struct_exists(_home_data, "system_id") && is_string(_home_data.system_id)) {
            _home.system_id = _home_data.system_id;
        }
        if (struct_exists(_home_data, "planet_index") && is_real(_home_data.planet_index)) {
            _home.planet_index = _home_data.planet_index;
        }
        if (struct_exists(_home_data, "recruiting_system_id") && is_string(_home_data.recruiting_system_id)) {
            _home.recruiting_system_id = _home_data.recruiting_system_id;
        }
    }
    if (struct_exists(_data, "home_system_id") && is_string(_data.home_system_id)) {
        _home.system_id = _data.home_system_id;
    }
    if (struct_exists(_data, "home_planet") && is_real(_data.home_planet)) {
        _home.planet_index = _data.home_planet;
    }
    if (struct_exists(_data, "recruiting_system_id") && is_string(_data.recruiting_system_id)) {
        _home.recruiting_system_id = _data.recruiting_system_id;
    }

    var _legal_status = NPC_CHAPTER_DEFAULT_LEGAL_STATUS;
    if (struct_exists(_data, "legal_status")) {
        _legal_status = _data.legal_status;
    } else if (struct_exists(_data, "legal_status_summary")) {
        _legal_status = _data.legal_status_summary;
    }
    if (!is_string(_legal_status)) {
        throw "[NPC] Definition.legal_status: expected a string";
    }
    _legal_status = string_lower(_legal_status);
    if (!array_contains(npc_chapter_definition_legal_statuses(), _legal_status)) {
        throw $"[NPC] Definition.legal_status: invalid legal status '{_legal_status}'";
    }
    var _legal_status_ids = [];
    if (struct_exists(_data, "legal_status_ids")) {
        _legal_status_ids = npc_chapter_definition_string_array(_data.legal_status_ids, "legal_status_ids", "Definition");
    }

    var _alignment = {};
    if (struct_exists(_data, "alignment")) {
        if (!is_struct(_data.alignment)) {
            throw "[NPC] Definition.alignment: expected a struct";
        }
        _alignment = political_state_clone_plain(_data.alignment, "NPC Definition.alignment");
    }

    var _internal_source = undefined;
    if (struct_exists(_data, "internal_politics")) {
        _internal_source = _data.internal_politics;
    } else if (struct_exists(_data, "internal")) {
        _internal_source = _data.internal;
    }
    var _internal_politics = npc_internal_politics_normalize(_internal_source, undefined);

    var _autonomy = npc_autonomy_default_state();
    if (struct_exists(_data, "autonomy") && is_struct(_data.autonomy) && struct_exists(_data.autonomy, "declared") && is_bool(_data.autonomy.declared)) {
        _autonomy.declared = _data.autonomy.declared;
    }

    var _leader_source = undefined;
    if (struct_exists(_data, "leader")) {
        _leader_source = _data.leader;
    } else if (struct_exists(_data, "leadership")) {
        _leader_source = _data.leadership;
    }
    var _leader = npc_leader_normalize(_leader_source, _actor_id, _display_name, _turn);

    var _loyalty_source = struct_exists(_data, "loyalty") ? _data.loyalty : undefined;
    var _loyalty = npc_loyalty_normalize(_loyalty_source, undefined, _actor_id);

    var _capability_source = undefined;
    if (struct_exists(_data, "strategic_capability")) {
        _capability_source = _data.strategic_capability;
    } else if (struct_exists(_data, "capability")) {
        _capability_source = _data.capability;
    } else if (struct_exists(_data, "capabilities")) {
        _capability_source = _data.capabilities;
    }
    var _strategic_capability = npc_chapter_definition_numeric_struct(_capability_source, "strategic_capability", "Definition");

    var _obligations = [];
    if (struct_exists(_data, "obligations")) {
        if (!is_array(_data.obligations)) {
            throw "[NPC] Definition.obligations: expected an array of structs";
        }
        for (var i = 0; i < array_length(_data.obligations); i++) {
            if (!is_struct(_data.obligations[i])) {
                throw $"[NPC] Definition.obligations[{i}]: expected a struct";
            }
            array_push(_obligations, political_state_clone_plain(_data.obligations[i], $"NPC Definition.obligations[{i}]"));
        }
    }

    var _goal_ids = npc_chapter_definition_string_array(struct_exists(_data, "goal_ids") ? _data.goal_ids : undefined, "goal_ids", "Definition");
    var _grievance_ids = npc_chapter_definition_string_array(struct_exists(_data, "grievance_ids") ? _data.grievance_ids : undefined, "grievance_ids", "Definition");
    var _obligation_ids = npc_chapter_definition_string_array(struct_exists(_data, "obligation_ids") ? _data.obligation_ids : undefined, "obligation_ids", "Definition");
    var _domain_ids = npc_chapter_definition_string_array(struct_exists(_data, "domain_ids") ? _data.domain_ids : undefined, "domain_ids", "Definition");
    var _claim_ids = npc_chapter_definition_string_array(struct_exists(_data, "claim_ids") ? _data.claim_ids : undefined, "claim_ids", "Definition");

    var _profile = {
        actor_id: _actor_id,
        display_name: _display_name,
        chapter_seed: _seed,
        progenitor: _progenitor,
        origin: _origin,
        doctrine: _doctrine,
        methods: _methods,
        posture: _posture_value,
        fleet_posture: _posture_value,
        home_system_id: _home.system_id,
        home_planet: _home.planet_index,
        home: _home,
        legal_status: _legal_status,
        legal_status_summary: _legal_status,
        legal_status_ids: _legal_status_ids,
        alignment: _alignment,
        internal_politics: _internal_politics,
        autonomy: _autonomy,
        leader: _leader,
        leader_history: [],
        loyalty: _loyalty,
        strategic_capability: _strategic_capability,
        goal_ids: _goal_ids,
        grievance_ids: _grievance_ids,
        obligations: _obligations,
        obligation_ids: _obligation_ids,
        domain_ids: _domain_ids,
        claim_ids: _claim_ids,
        fleet_order_ids: [],
        offscreen_actions: [],
        status: POLITICAL_STATUS_ACTIVE,
        created_turn: _turn,
        updated_turn: _turn,
    };
    npc_chapter_definition_validate(_profile, $"NPC Chapter '{_actor_id}'");
    return political_state_clone_plain(_profile, $"NPC Chapter '{_actor_id}'");
}

/// @desc Validates an NPC Chapter profile and all nested plain-data records.
/// @param {Struct} _profile The chapter profile.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function npc_chapter_definition_validate(_profile, _context = "NPC Chapter") {
    if (!is_struct(_profile)) {
        throw $"[NPC] {_context}: expected a struct, got {typeof(_profile)}";
    }
    var _required_strings = [
        "actor_id",
        "display_name",
        "chapter_seed",
        "progenitor",
        "origin",
        "doctrine",
        "posture",
        "fleet_posture",
        "home_system_id",
        "legal_status",
        "legal_status_summary",
        "status",
    ];
    for (var i = 0; i < array_length(_required_strings); i++) {
        var _field = _required_strings[i];
        if (!struct_exists(_profile, _field) || !is_string(_profile[$ _field])) {
            throw $"[NPC] {_context}.{_field}: expected a string";
        }
    }
    if (_profile.actor_id == "") {
        throw $"[NPC] {_context}.actor_id: must be a non-empty string";
    }
    if (!array_contains(npc_chapter_definition_doctrines(), _profile.doctrine)) {
        throw $"[NPC] {_context}.doctrine: invalid doctrine '{_profile.doctrine}'";
    }
    if (!array_contains(npc_chapter_definition_fleet_postures(), _profile.posture)
        || !array_contains(npc_chapter_definition_fleet_postures(), _profile.fleet_posture)
        || _profile.posture != _profile.fleet_posture) {
        throw $"[NPC] {_context}.posture: invalid or mismatched fleet posture";
    }
    if (!array_contains(npc_chapter_definition_legal_statuses(), _profile.legal_status)
        || !array_contains(npc_chapter_definition_legal_statuses(), _profile.legal_status_summary)
        || _profile.legal_status != _profile.legal_status_summary) {
        throw $"[NPC] {_context}.legal_status: invalid or mismatched legal status";
    }
    if (!array_contains(political_actor_statuses(), _profile.status)) {
        throw $"[NPC] {_context}.status: invalid chapter status '{_profile.status}'";
    }
    if (!struct_exists(_profile, "methods") || !is_array(_profile.methods)) {
        throw $"[NPC] {_context}.methods: expected an array of strings";
    }
    for (var i = 0; i < array_length(_profile.methods); i++) {
        if (!is_string(_profile.methods[i])) {
            throw $"[NPC] {_context}.methods[{i}]: expected a string";
        }
    }
    if (!struct_exists(_profile, "home") || !is_struct(_profile.home)) {
        throw $"[NPC] {_context}.home: expected a struct";
    }
    if (!struct_exists(_profile.home, "system_id") || !is_string(_profile.home.system_id)) {
        throw $"[NPC] {_context}.home.system_id: expected a string";
    }
    if (!struct_exists(_profile.home, "planet_index") || !is_real(_profile.home.planet_index)) {
        throw $"[NPC] {_context}.home.planet_index: expected a real";
    }
    if (!struct_exists(_profile.home, "recruiting_system_id") || !is_string(_profile.home.recruiting_system_id)) {
        throw $"[NPC] {_context}.home.recruiting_system_id: expected a string";
    }
    if (!struct_exists(_profile, "home_planet") || !is_real(_profile.home_planet)) {
        throw $"[NPC] {_context}.home_planet: expected a real";
    }
    if (!struct_exists(_profile, "legal_status_ids") || !is_array(_profile.legal_status_ids)) {
        throw $"[NPC] {_context}.legal_status_ids: expected an array of strings";
    }
    if (!struct_exists(_profile, "alignment") || !is_struct(_profile.alignment)) {
        throw $"[NPC] {_context}.alignment: expected a struct";
    }
    if (!struct_exists(_profile, "strategic_capability") || !is_struct(_profile.strategic_capability)) {
        throw $"[NPC] {_context}.strategic_capability: expected a struct";
    }
    var _capability_names = struct_get_names(_profile.strategic_capability);
    for (var i = 0; i < array_length(_capability_names); i++) {
        if (!is_real(_profile.strategic_capability[$ _capability_names[i]])) {
            throw $"[NPC] {_context}.strategic_capability.{_capability_names[i]}: expected a real";
        }
    }
    if (!struct_exists(_profile, "internal_politics") || !is_struct(_profile.internal_politics)) {
        throw $"[NPC] {_context}.internal_politics: expected a struct";
    }
    npc_internal_politics_validate(_profile.internal_politics, $"{_context}.internal_politics");
    if (!struct_exists(_profile, "autonomy") || !is_struct(_profile.autonomy)) {
        throw $"[NPC] {_context}.autonomy: expected a struct";
    }
    if (!struct_exists(_profile.autonomy, "effective_autonomy") || !is_real(_profile.autonomy.effective_autonomy)
        || _profile.autonomy.effective_autonomy < 0 || _profile.autonomy.effective_autonomy > 100) {
        throw $"[NPC] {_context}.autonomy.effective_autonomy: expected a real in 0..100";
    }
    if (!struct_exists(_profile.autonomy, "declared") || !is_bool(_profile.autonomy.declared)) {
        throw $"[NPC] {_context}.autonomy.declared: expected a bool";
    }
    if (!struct_exists(_profile.autonomy, "factors") || !is_struct(_profile.autonomy.factors)) {
        throw $"[NPC] {_context}.autonomy.factors: expected a struct";
    }
    var _factor_names = npc_autonomy_factor_names();
    for (var i = 0; i < array_length(_factor_names); i++) {
        var _factor = _factor_names[i];
        if (!struct_exists(_profile.autonomy.factors, _factor) || !is_real(_profile.autonomy.factors[$ _factor])) {
            throw $"[NPC] {_context}.autonomy.factors.{_factor}: expected a real";
        }
    }
    if (!struct_exists(_profile, "leader") || !is_struct(_profile.leader)) {
        throw $"[NPC] {_context}.leader: expected a struct";
    }
    npc_leader_validate(_profile.leader, $"{_context}.leader");
    if (_profile.leader.actor_id != _profile.actor_id) {
        throw $"[NPC] {_context}.leader.actor_id: must match Chapter actor_id '{_profile.actor_id}'";
    }
    if (!struct_exists(_profile, "leader_history") || !is_array(_profile.leader_history)) {
        throw $"[NPC] {_context}.leader_history: expected an array";
    }
    for (var i = 0; i < array_length(_profile.leader_history); i++) {
        npc_leader_validate(_profile.leader_history[i], $"{_context}.leader_history[{i}]");
        if (_profile.leader_history[i].actor_id != _profile.actor_id) {
            throw $"[NPC] {_context}.leader_history[{i}].actor_id: must match Chapter actor_id '{_profile.actor_id}'";
        }
    }
    if (!struct_exists(_profile, "loyalty") || !is_struct(_profile.loyalty)) {
        throw $"[NPC] {_context}.loyalty: expected a struct";
    }
    npc_loyalty_validate(_profile.loyalty, $"{_context}.loyalty");

    var _arrays = [
        "goal_ids",
        "grievance_ids",
        "obligation_ids",
        "domain_ids",
        "claim_ids",
        "fleet_order_ids",
    ];
    for (var a = 0; a < array_length(_arrays); a++) {
        var _array_field = _arrays[a];
        if (!struct_exists(_profile, _array_field) || !is_array(_profile[$ _array_field])) {
            throw $"[NPC] {_context}.{_array_field}: expected an array of strings";
        }
        for (var b = 0; b < array_length(_profile[$ _array_field]); b++) {
            if (!is_string(_profile[$ _array_field][b])) {
                throw $"[NPC] {_context}.{_array_field}[{b}]: expected a string";
            }
        }
    }
    if (!struct_exists(_profile, "obligations") || !is_array(_profile.obligations)) {
        throw $"[NPC] {_context}.obligations: expected an array of structs";
    }
    for (var i = 0; i < array_length(_profile.obligations); i++) {
        if (!is_struct(_profile.obligations[i])) {
            throw $"[NPC] {_context}.obligations[{i}]: expected a struct";
        }
    }
    if (!struct_exists(_profile, "offscreen_actions") || !is_array(_profile.offscreen_actions)) {
        throw $"[NPC] {_context}.offscreen_actions: expected an array of structs";
    }
    for (var i = 0; i < array_length(_profile.offscreen_actions); i++) {
        if (!is_struct(_profile.offscreen_actions[i])) {
            throw $"[NPC] {_context}.offscreen_actions[{i}]: expected a struct";
        }
    }
    if (!struct_exists(_profile, "created_turn") || !is_real(_profile.created_turn)) {
        throw $"[NPC] {_context}.created_turn: expected a real";
    }
    if (!struct_exists(_profile, "updated_turn") || !is_real(_profile.updated_turn)) {
        throw $"[NPC] {_context}.updated_turn: expected a real";
    }
    if (struct_exists(_profile, "destroyed_turn") && !is_real(_profile.destroyed_turn)) {
        throw $"[NPC] {_context}.destroyed_turn: expected a real";
    }
    if (struct_exists(_profile, "economy")) {
        throw $"[NPC] {_context}.economy: reserved and not supported in M2";
    }
    return true;
}

/// @desc Ensures the M2 NPC collections exist on a political state.
/// @param {Struct|Undefined} _state Optional state; defaults to global political state.
/// @returns {Struct}
function npc_chapter_state_ensure(_state = undefined) {
    if (is_undefined(_state)) {
        _state = political_state_get();
    }
    if (!is_struct(_state)) {
        throw $"[NPC] Expected a political state struct, got {typeof(_state)}";
    }
    if (!struct_exists(_state, "npc_chapters")) {
        _state.npc_chapters = {};
    } else if (!is_struct(_state.npc_chapters)) {
        throw "[NPC] Political state npc_chapters must be a struct";
    }
    var _array_fields = ["npc_goals", "npc_grievances", "npc_fleet_orders", "npc_offscreen_log"];
    for (var i = 0; i < array_length(_array_fields); i++) {
        var _field = _array_fields[i];
        if (!struct_exists(_state, _field)) {
            _state[$ _field] = [];
        } else if (!is_array(_state[$ _field])) {
            throw $"[NPC] Political state {_field} must be an array";
        }
    }
    return _state;
}

/// @desc Reads one M2 collection without adding fields to an M1-only state.
/// @param {String} _field Collection field name.
/// @param {Struct|Undefined} _state Optional state; defaults to global political state.
/// @returns {Struct|Array}
function npc_chapter_collection_read(_field, _state = undefined) {
    if (is_undefined(_state)) {
        _state = political_state_get();
    }
    if (!struct_exists(_state, _field)) {
        return _field == "npc_chapters" ? {} : [];
    }
    return _state[$ _field];
}

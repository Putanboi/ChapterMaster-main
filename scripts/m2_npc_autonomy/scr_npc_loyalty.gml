/// M2: NPC Chapter loyalty, suspicion, prestige, honor, and named causes.
/// Legacy obj_controller.loyalty and loyalty_hidden remain untouched by M2.

/// @desc Returns the authority keys carried by institutional loyalty and suspicion.
/// @returns {Array<String>}
function npc_loyalty_authorities() {
    static _authorities = [
        "imperium",
        "mechanicus",
        "inquisition",
        "ecclesiarchy",
    ];
    return _authorities;
}

/// @desc Returns the named cause categories documented for M2 loyalty changes.
/// @returns {Array<String>}
function npc_loyalty_cause_categories() {
    static _categories = [
        "leadership",
        "honor",
        "casualties",
        "resources",
        "ideology",
        "corruption",
        "xeno_contact",
        "imperial_recognition",
        "blood_debt",
        "shared_hardship",
        "unjust_orders",
        "favoritism",
        "heresy_exposure",
    ];
    return _categories;
}

/// @desc Builds a zeroed authority score struct.
/// @param {Real} _value Value assigned to every authority.
/// @returns {Struct}
function npc_loyalty_authority_struct(_value) {
    var _values = {};
    var _authorities = npc_loyalty_authorities();
    for (var i = 0; i < array_length(_authorities); i++) {
        _values[$ _authorities[i]] = _value;
    }
    return _values;
}

/// @desc Returns the default aggregate loyalty state for a new NPC Chapter.
/// @returns {Struct}
function npc_loyalty_default_state() {
    return {
        institutional_loyalty: {
            imperium: 60,
            mechanicus: 50,
            inquisition: 40,
            ecclesiarchy: 50,
        },
        suspicion: {
            imperium: 10,
            mechanicus: 10,
            inquisition: 15,
            ecclesiarchy: 10,
        },
        prestige: 50,
        honor_traits: [],
        honor_constraints: [],
        causes: [],
        last_updated_turn: political_runtime_turn(),
    };
}

/// @desc Clamps a numeric authority map value into 0..100.
/// @param {Any} _value The candidate value.
/// @param {String} _path Error context prefix.
/// @returns {Real}
function npc_loyalty_score(_value, _path) {
    if (!is_real(_value)) {
        throw $"[NPC Loyalty] {_path}: expected a real";
    }
    return clamp(_value, 0, 100);
}

/// @desc Validates and normalizes an authority score map.
/// @param {Any} _source The incoming authority map.
/// @param {Struct} _base The existing/default authority map.
/// @param {String} _path Error context prefix.
/// @returns {Struct}
function npc_loyalty_normalize_authority_map(_source, _base, _path) {
    var _normalized = {};
    var _authorities = npc_loyalty_authorities();
    for (var i = 0; i < array_length(_authorities); i++) {
        _normalized[$ _authorities[i]] = _base[$ _authorities[i]];
    }
    if (is_undefined(_source)) {
        return _normalized;
    }
    if (!is_struct(_source)) {
        throw $"[NPC Loyalty] {_path}: expected a struct, got {typeof(_source)}";
    }
    var _names = struct_get_names(_source);
    for (var n = 0; n < array_length(_names); n++) {
        var _authority = _names[n];
        if (!array_contains(_authorities, _authority)) {
            throw $"[NPC Loyalty] {_path}: unknown authority '{_authority}'";
        }
        _normalized[$ _authority] = npc_loyalty_score(_source[$ _authority], $"{_path}.{_authority}");
    }
    return _normalized;
}

/// @desc Normalizes a string array field, rejecting non-string entries.
/// @param {Any} _value The candidate array.
/// @param {String} _path Error context prefix.
/// @returns {Array<String>}
function npc_loyalty_string_array(_value, _path) {
    if (is_undefined(_value)) {
        return [];
    }
    if (!is_array(_value)) {
        throw $"[NPC Loyalty] {_path}: expected an array of strings";
    }
    var _copy = [];
    for (var i = 0; i < array_length(_value); i++) {
        if (!is_string(_value[i])) {
            throw $"[NPC Loyalty] {_path}[{i}]: expected a string";
        }
        array_push(_copy, _value[i]);
    }
    return _copy;
}

/// @desc Normalizes one named loyalty cause record.
/// @param {Struct} _cause The incoming cause.
/// @param {String} _actor_id The owning Chapter actor ID.
/// @param {Real} _turn The current turn.
/// @returns {Struct}
function npc_loyalty_normalize_cause(_cause, _actor_id, _turn) {
    if (!is_struct(_cause)) {
        throw $"[NPC Loyalty] cause: expected a struct, got {typeof(_cause)}";
    }
    var _category = struct_exists(_cause, "category") ? _cause.category : "leadership";
    if (!is_string(_category) || _category == "") {
        throw "[NPC Loyalty] cause.category: expected a non-empty string";
    }
    var _intensity = struct_exists(_cause, "intensity") ? _cause.intensity : 0;
    if (!is_real(_intensity) || _intensity < -100 || _intensity > 100) {
        throw "[NPC Loyalty] cause.intensity: expected a real in -100..100";
    }
    var _duration = struct_exists(_cause, "duration") ? _cause.duration : 0;
    if (!is_real(_duration) || _duration < 0) {
        throw "[NPC Loyalty] cause.duration: expected a real >= 0";
    }
    var _source_actor = struct_exists(_cause, "source_actor") ? _cause.source_actor : "";
    if (!is_string(_source_actor)) {
        throw "[NPC Loyalty] cause.source_actor: expected a string";
    }
    var _affected_scope = struct_exists(_cause, "affected_scope") ? _cause.affected_scope : _actor_id;
    if (!is_string(_affected_scope) || _affected_scope == "") {
        throw "[NPC Loyalty] cause.affected_scope: expected a non-empty string";
    }
    var _visible = struct_exists(_cause, "visible") ? _cause.visible : true;
    if (!is_bool(_visible)) {
        throw "[NPC Loyalty] cause.visible: expected a bool";
    }
    var _target_authority = struct_exists(_cause, "target_authority") ? _cause.target_authority : "imperium";
    if (!is_string(_target_authority) || !array_contains(npc_loyalty_authorities(), _target_authority)) {
        throw $"[NPC Loyalty] cause.target_authority: invalid authority '{_target_authority}'";
    }
    var _cause_id = "";
    if (struct_exists(_cause, "cause_id")) {
        _cause_id = _cause.cause_id;
        if (!is_string(_cause_id) || _cause_id == "") {
            throw "[NPC Loyalty] cause.cause_id: expected a non-empty string";
        }
    }
    var _created_turn = _turn;
    if (struct_exists(_cause, "created_turn")) {
        if (!is_real(_cause.created_turn)) {
            throw "[NPC Loyalty] cause.created_turn: expected a real";
        }
        _created_turn = _cause.created_turn;
    }
    return {
        cause_id: _cause_id,
        category: _category,
        intensity: _intensity,
        duration: _duration,
        source_actor: _source_actor,
        affected_scope: _affected_scope,
        visible: _visible,
        target_authority: _target_authority,
        created_turn: _created_turn,
    };
}

/// @desc Normalizes a partial loyalty payload against an optional existing state.
/// @param {Any|Undefined} _data Incoming loyalty fields.
/// @param {Struct|Undefined} _existing Existing loyalty state.
/// @param {String} _actor_id Owning Chapter actor ID for default cause scopes.
/// @returns {Struct}
function npc_loyalty_normalize(_data, _existing = undefined, _actor_id = "") {
    var _base = npc_loyalty_default_state();
    if (!is_undefined(_existing)) {
        npc_loyalty_validate(_existing, "NPC Loyalty existing");
        _base = political_state_clone_plain(_existing, "NPC Loyalty existing");
    }
    if (is_undefined(_data)) {
        return _base;
    }
    if (!is_struct(_data)) {
        throw $"[NPC Loyalty] Normalize expected a struct, got {typeof(_data)}";
    }
    var _turn = political_runtime_turn();
    var _institutional = _base.institutional_loyalty;
    if (struct_exists(_data, "institutional_loyalty")) {
        _institutional = npc_loyalty_normalize_authority_map(_data.institutional_loyalty, _base.institutional_loyalty, "loyalty.institutional_loyalty");
    }
    var _suspicion = _base.suspicion;
    if (struct_exists(_data, "suspicion")) {
        _suspicion = npc_loyalty_normalize_authority_map(_data.suspicion, _base.suspicion, "loyalty.suspicion");
    }
    var _prestige = _base.prestige;
    if (struct_exists(_data, "prestige")) {
        _prestige = npc_loyalty_score(_data.prestige, "loyalty.prestige");
    }
    var _honor_traits = _base.honor_traits;
    if (struct_exists(_data, "honor_traits")) {
        _honor_traits = npc_loyalty_string_array(_data.honor_traits, "loyalty.honor_traits");
    }
    var _honor_constraints = _base.honor_constraints;
    if (struct_exists(_data, "honor_constraints")) {
        _honor_constraints = npc_loyalty_string_array(_data.honor_constraints, "loyalty.honor_constraints");
    }
    var _causes = [];
    var _existing_causes = _base.causes;
    for (var i = 0; i < array_length(_existing_causes); i++) {
        array_push(_causes, political_state_clone_plain(_existing_causes[i], $"loyalty.causes[{i}]"));
    }
    if (struct_exists(_data, "causes")) {
        if (!is_array(_data.causes)) {
            throw "[NPC Loyalty] loyalty.causes: expected an array of structs";
        }
        for (var i = 0; i < array_length(_data.causes); i++) {
            array_push(_causes, npc_loyalty_normalize_cause(_data.causes[i], _actor_id, _turn));
        }
    }
    var _last_updated = _base.last_updated_turn;
    if (struct_exists(_data, "last_updated_turn")) {
        if (!is_real(_data.last_updated_turn)) {
            throw "[NPC Loyalty] loyalty.last_updated_turn: expected a real";
        }
        _last_updated = _data.last_updated_turn;
    }
    return {
        institutional_loyalty: _institutional,
        suspicion: _suspicion,
        prestige: _prestige,
        honor_traits: _honor_traits,
        honor_constraints: _honor_constraints,
        causes: _causes,
        last_updated_turn: _last_updated,
    };
}

/// @desc Validates a normalized aggregate loyalty record.
/// @param {Struct} _loyalty The loyalty record.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function npc_loyalty_validate(_loyalty, _context = "NPC Loyalty") {
    if (!is_struct(_loyalty)) {
        throw $"[NPC Loyalty] {_context}: expected a struct, got {typeof(_loyalty)}";
    }
    var _required = [
        "institutional_loyalty",
        "suspicion",
        "prestige",
        "honor_traits",
        "honor_constraints",
        "causes",
        "last_updated_turn",
    ];
    for (var i = 0; i < array_length(_required); i++) {
        if (!struct_exists(_loyalty, _required[i])) {
            throw $"[NPC Loyalty] {_context}: missing field '{_required[i]}'";
        }
    }
    var _authorities = npc_loyalty_authorities();
    var _maps = ["institutional_loyalty", "suspicion"];
    for (var m = 0; m < array_length(_maps); m++) {
        var _map_name = _maps[m];
        var _map = _loyalty[$ _map_name];
        if (!is_struct(_map)) {
            throw $"[NPC Loyalty] {_context}.{_map_name}: expected a struct";
        }
        var _map_names = struct_get_names(_map);
        if (array_length(_map_names) != array_length(_authorities)) {
            throw $"[NPC Loyalty] {_context}.{_map_name}: expected exactly the authority keys";
        }
        for (var a = 0; a < array_length(_authorities); a++) {
            var _authority = _authorities[a];
            if (!struct_exists(_map, _authority) || !is_real(_map[$ _authority])) {
                throw $"[NPC Loyalty] {_context}.{_map_name}.{_authority}: expected a real";
            }
            var _value = _map[$ _authority];
            if (_value < 0 || _value > 100) {
                throw $"[NPC Loyalty] {_context}.{_map_name}.{_authority}: {_value} is outside 0..100";
            }
        }
    }
    if (!is_real(_loyalty.prestige) || _loyalty.prestige < 0 || _loyalty.prestige > 100) {
        throw $"[NPC Loyalty] {_context}.prestige: expected a real in 0..100";
    }
    if (!is_array(_loyalty.honor_traits) || !is_array(_loyalty.honor_constraints) || !is_array(_loyalty.causes)) {
        throw $"[NPC Loyalty] {_context}: honor_traits, honor_constraints, and causes must be arrays";
    }
    var _string_lists = ["honor_traits", "honor_constraints"];
    for (var s = 0; s < array_length(_string_lists); s++) {
        var _list = _loyalty[$ _string_lists[s]];
        for (var j = 0; j < array_length(_list); j++) {
            if (!is_string(_list[j])) {
                throw $"[NPC Loyalty] {_context}.{_string_lists[s]}[{j}]: expected a string";
            }
        }
    }
    for (var c = 0; c < array_length(_loyalty.causes); c++) {
        var _cause = _loyalty.causes[c];
        var _cause_path = $"{_context}.causes[{c}]";
        if (!is_struct(_cause)) {
            throw $"[NPC Loyalty] {_cause_path}: expected a struct";
        }
        if (!struct_exists(_cause, "cause_id") || !is_string(_cause.cause_id) || _cause.cause_id == "") {
            throw $"[NPC Loyalty] {_cause_path}.cause_id: expected a non-empty string";
        }
        if (!struct_exists(_cause, "category") || !is_string(_cause.category) || _cause.category == "") {
            throw $"[NPC Loyalty] {_cause_path}.category: expected a non-empty string";
        }
        if (!struct_exists(_cause, "intensity") || !is_real(_cause.intensity)
            || _cause.intensity < -100 || _cause.intensity > 100) {
            throw $"[NPC Loyalty] {_cause_path}.intensity: expected a real in -100..100";
        }
        if (!struct_exists(_cause, "duration") || !is_real(_cause.duration) || _cause.duration < 0) {
            throw $"[NPC Loyalty] {_cause_path}.duration: expected a real >= 0";
        }
        if (!struct_exists(_cause, "source_actor") || !is_string(_cause.source_actor)) {
            throw $"[NPC Loyalty] {_cause_path}.source_actor: expected a string";
        }
        if (!struct_exists(_cause, "affected_scope") || !is_string(_cause.affected_scope) || _cause.affected_scope == "") {
            throw $"[NPC Loyalty] {_cause_path}.affected_scope: expected a non-empty string";
        }
        if (!struct_exists(_cause, "visible") || !is_bool(_cause.visible)) {
            throw $"[NPC Loyalty] {_cause_path}.visible: expected a bool";
        }
        if (!struct_exists(_cause, "target_authority") || !array_contains(_authorities, _cause.target_authority)) {
            throw $"[NPC Loyalty] {_cause_path}.target_authority: invalid authority";
        }
        if (!struct_exists(_cause, "created_turn") || !is_real(_cause.created_turn)) {
            throw $"[NPC Loyalty] {_cause_path}.created_turn: expected a real";
        }
    }
    if (!is_real(_loyalty.last_updated_turn)) {
        throw $"[NPC Loyalty] {_context}.last_updated_turn: expected a real";
    }
    return true;
}

/// @desc Returns the loyalty record of an NPC Chapter.
/// @param {String} _actor_id The Chapter actor ID.
/// @returns {Struct|Undefined}
function npc_loyalty_get(_actor_id) {
    var _chapter = npc_chapter_registry_get(_actor_id);
    if (is_undefined(_chapter)) {
        return undefined;
    }
    return political_state_clone_plain(_chapter.loyalty, "NPC Loyalty query");
}

/// @desc Adds a named cause, applies its immediate institutional effect, and records it.
/// @param {String} _actor_id The Chapter actor ID.
/// @param {Struct} _cause_data Cause fields: category, intensity, duration, source_actor, target_authority, visible.
/// @returns {String} The new cause ID.
function npc_loyalty_add_cause(_actor_id, _cause_data) {
    var _chapter = npc_chapter_registry_get(_actor_id);
    if (is_undefined(_chapter)) {
        throw $"[NPC Loyalty] Unknown NPC Chapter '{_actor_id}'";
    }
    if (!is_struct(_cause_data)) {
        throw $"[NPC Loyalty] Cause must be a struct, got {typeof(_cause_data)}";
    }
    npc_chapter_registry_assert_mutable(_actor_id, "Loyalty cause");
    var _turn = political_runtime_turn();
    var _cause = npc_loyalty_normalize_cause(_cause_data, _actor_id, _turn);
    if (_cause.cause_id == "") {
        var _base_id = $"cause_{_actor_id}_{_cause.category}";
        var _candidate = _base_id;
        var _suffix = 2;
        while (npc_loyalty_find_cause_index(_chapter.loyalty.causes, _candidate) >= 0) {
            _candidate = _base_id + "_" + string(_suffix);
            _suffix++;
        }
        _cause.cause_id = _candidate;
    } else if (npc_loyalty_find_cause_index(_chapter.loyalty.causes, _cause.cause_id) >= 0) {
        throw $"[NPC Loyalty] Duplicate cause_id '{_cause.cause_id}'";
    }
    var _cause_copy = political_state_clone_plain(_cause, "NPC Loyalty cause");
    var _candidate = political_state_clone_plain(_chapter, "NPC Loyalty cause candidate");
    array_push(_candidate.loyalty.causes, _cause_copy);
    var _authority = _cause_copy.target_authority;
    _candidate.loyalty.institutional_loyalty[$ _authority] = clamp(
        _candidate.loyalty.institutional_loyalty[$ _authority] + _cause_copy.intensity,
        0,
        100
    );
    if (_cause_copy.intensity < 0 && (_cause_copy.category == "heresy_exposure" || _cause_copy.category == "corruption" || _cause_copy.category == "xeno_contact")) {
        _candidate.loyalty.suspicion[$ _authority] = clamp(
            _candidate.loyalty.suspicion[$ _authority] + abs(_cause_copy.intensity) * 0.5,
            0,
            100
        );
    }
    _candidate.loyalty.last_updated_turn = _turn;
    _candidate.autonomy = npc_autonomy_derive(_candidate, _turn);
    _candidate.updated_turn = _turn;
    npc_chapter_definition_validate(_candidate, $"NPC Chapter '{_actor_id}'");
    npc_chapter_registry_commit(_candidate);
    return _cause_copy.cause_id;
}

/// @desc Finds a cause index by stable cause_id in an array.
/// @param {Array<Struct>} _causes The cause array.
/// @param {String} _cause_id The cause ID.
/// @returns {Real}
function npc_loyalty_find_cause_index(_causes, _cause_id) {
    for (var i = 0; i < array_length(_causes); i++) {
        if (_causes[i].cause_id == _cause_id) {
            return i;
        }
    }
    return -1;
}

/// @desc Applies a named loyalty cause. Alias for npc_loyalty_add_cause().
/// @param {String} _actor_id The Chapter actor ID.
/// @param {Struct} _cause_data The cause payload.
/// @returns {String} The new cause ID.
function npc_loyalty_apply_cause(_actor_id, _cause_data) {
    return npc_loyalty_add_cause(_actor_id, _cause_data);
}

/// @desc Advances duration-limited causes and removes expired entries.
/// @param {String} _actor_id The Chapter actor ID.
/// @param {Real} _turns Number of turns to advance.
/// @returns {Array<String>} IDs of causes removed as expired.
function npc_loyalty_decay_causes(_actor_id, _turns = 1) {
    var _chapter = npc_chapter_registry_get(_actor_id);
    if (is_undefined(_chapter)) {
        throw $"[NPC Loyalty] Unknown NPC Chapter '{_actor_id}'";
    }
    npc_chapter_registry_assert_mutable(_actor_id, "Loyalty cause decay");
    if (!is_real(_turns) || _turns < 0) {
        throw "[NPC Loyalty] _turns must be a non-negative real";
    }
    var _candidate = political_state_clone_plain(_chapter, "NPC Loyalty decay candidate");
    var _remaining = [];
    var _expired = [];
    var _changed = false;
    var _causes = _candidate.loyalty.causes;
    for (var i = 0; i < array_length(_causes); i++) {
        var _cause = _causes[i];
        if (_cause.duration > 0) {
            _cause.duration = max(0, _cause.duration - _turns);
            _changed = true;
            if (_cause.duration <= 0) {
                array_push(_expired, _cause.cause_id);
                continue;
            }
        }
        array_push(_remaining, _cause);
    }
    if (!_changed) {
        return _expired;
    }
    var _turn = political_runtime_turn();
    _candidate.loyalty.causes = _remaining;
    _candidate.loyalty.last_updated_turn = _turn;
    _candidate.autonomy = npc_autonomy_derive(_candidate, _turn);
    _candidate.updated_turn = _turn;
    npc_chapter_definition_validate(_candidate, $"NPC Chapter '{_actor_id}'");
    npc_chapter_registry_commit(_candidate);
    return _expired;
}

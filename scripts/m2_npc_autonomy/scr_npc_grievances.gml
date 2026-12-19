/// M2: persistent NPC Chapter grievances and inspectable escalation policy.
/// Every grievance is an object in an array; actor pairs are never used as map keys.

/// @desc Returns valid grievance lifecycle statuses.
/// @returns {Array<String>}
function npc_grievance_statuses() {
    static _statuses = [
        POLITICAL_STATUS_ACTIVE,
        POLITICAL_STATUS_INACTIVE,
        POLITICAL_STATUS_DESTROYED,
        POLITICAL_STATUS_SUCCEEDED,
    ];
    return _statuses;
}

/// @desc Returns the escalation trigger for a derived level.
/// @param {Real} _level Escalation level in 0..3.
/// @returns {String}
function npc_grievance_escalation_trigger(_level) {
    switch (_level) {
        case 1:
            return "reform_pressure";
        case 2:
            return "secession_pressure";
        case 3:
            return "autonomy_crisis";
        default:
            return "none";
    }
}

/// @desc Validates one normalized grievance record.
/// @param {Struct} _grievance The grievance record.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function npc_grievance_validate(_grievance, _context = "NPC Grievance") {
    if (!is_struct(_grievance)) {
        throw $"[NPC Grievance] {_context}: expected a struct, got {typeof(_grievance)}";
    }
    var _strings = [
        "grievance_id",
        "actor_id",
        "against_actor_id",
        "cause",
        "status",
        "resolution",
        "notes",
    ];
    for (var i = 0; i < array_length(_strings); i++) {
        var _field = _strings[i];
        if (!struct_exists(_grievance, _field) || !is_string(_grievance[$ _field])) {
            throw $"[NPC Grievance] {_context}.{_field}: expected a string";
        }
    }
    if (_grievance.grievance_id == "" || _grievance.actor_id == "" || _grievance.cause == "") {
        throw $"[NPC Grievance] {_context}: grievance_id, actor_id, and cause must be non-empty";
    }
    if (!array_contains(npc_grievance_statuses(), _grievance.status)) {
        throw $"[NPC Grievance] {_context}.status: invalid status '{_grievance.status}'";
    }
    var _numbers = [
        "severity",
        "legitimacy",
        "confidence",
        "age_turns",
        "escalation_level",
        "created_turn",
        "updated_turn",
        "resolved_turn",
        "last_escalation_turn",
    ];
    for (var n = 0; n < array_length(_numbers); n++) {
        var _field = _numbers[n];
        if (!struct_exists(_grievance, _field) || !is_real(_grievance[$ _field])) {
            throw $"[NPC Grievance] {_context}.{_field}: expected a real";
        }
    }
    var _bounded = ["severity", "legitimacy", "confidence"];
    for (var b = 0; b < array_length(_bounded); b++) {
        var _field = _bounded[b];
        var _value = _grievance[$ _field];
        if (_value < 0 || _value > 100) {
            throw $"[NPC Grievance] {_context}.{_field}: {_value} is outside 0..100";
        }
    }
    if (_grievance.age_turns < 0 || _grievance.escalation_level < 0 || _grievance.escalation_level > 3) {
        throw $"[NPC Grievance] {_context}: age_turns must be >= 0 and escalation_level must be in 0..3";
    }
    if (!struct_exists(_grievance, "public") || !is_bool(_grievance.public)
        || !struct_exists(_grievance, "resolved") || !is_bool(_grievance.resolved)) {
        throw $"[NPC Grievance] {_context}: public and resolved must be bools";
    }
    if (_grievance.status == POLITICAL_STATUS_ACTIVE && _grievance.resolved) {
        throw $"[NPC Grievance] {_context}.resolved: an active grievance cannot be resolved";
    }
    if ((_grievance.status == POLITICAL_STATUS_INACTIVE || _grievance.status == POLITICAL_STATUS_SUCCEEDED)
        && !_grievance.resolved) {
        throw $"[NPC Grievance] {_context}.resolved: terminal resolution requires resolved = true";
    }
    if (!struct_exists(_grievance, "escalations") || !is_array(_grievance.escalations)) {
        throw $"[NPC Grievance] {_context}.escalations: expected an array";
    }
    for (var e = 0; e < array_length(_grievance.escalations); e++) {
        npc_grievance_escalation_validate(_grievance.escalations[e], $"{_context}.escalations[{e}]");
    }
    return true;
}

/// @desc Validates one recorded escalation transition.
/// @param {Struct} _escalation The escalation record.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function npc_grievance_escalation_validate(_escalation, _context = "NPC Grievance Escalation") {
    if (!is_struct(_escalation)) {
        throw $"[NPC Grievance] {_context}: expected a struct";
    }
    var _strings = ["escalation_id", "grievance_id", "actor_id", "against_actor_id", "trigger", "reason"];
    for (var i = 0; i < array_length(_strings); i++) {
        var _field = _strings[i];
        if (!struct_exists(_escalation, _field) || !is_string(_escalation[$ _field])) {
            throw $"[NPC Grievance] {_context}.{_field}: expected a string";
        }
    }
    if (!struct_exists(_escalation, "level") || !is_real(_escalation.level)
        || _escalation.level < 1 || _escalation.level > 3) {
        throw $"[NPC Grievance] {_context}.level: expected a real in 1..3";
    }
    if (!struct_exists(_escalation, "turn") || !is_real(_escalation.turn)) {
        throw $"[NPC Grievance] {_context}.turn: expected a real";
    }
    return true;
}

/// @desc Finds a grievance array index by ID.
/// @param {String} _grievance_id The grievance ID.
/// @returns {Real} Index, or -1 when absent.
function npc_grievance_find_index(_grievance_id) {
    var _grievances = npc_chapter_collection_read("npc_grievances");
    for (var i = 0; i < array_length(_grievances); i++) {
        if (_grievances[i].grievance_id == _grievance_id) {
            return i;
        }
    }
    return -1;
}

/// @desc Returns a detached grievance by ID.
/// @param {String} _grievance_id The grievance ID.
/// @returns {Struct|Undefined}
function npc_grievance_get(_grievance_id) {
    var _index = npc_grievance_find_index(_grievance_id);
    if (_index < 0) {
        return undefined;
    }
    return political_state_clone_plain(
        npc_chapter_collection_read("npc_grievances")[_index],
        $"NPC Grievance '{_grievance_id}' query"
    );
}

/// @desc Returns true when a grievance exists.
/// @param {String} _grievance_id The grievance ID.
/// @returns {Bool}
function npc_grievance_exists(_grievance_id) {
    return npc_grievance_find_index(_grievance_id) >= 0;
}

/// @desc Commits a validated grievance at an existing index.
/// @param {Struct} _grievance The validated grievance candidate.
/// @param {Real} _index Existing grievance index.
/// @returns {Struct} The committed grievance.
function npc_grievance_store(_grievance, _index) {
    npc_chapter_state_ensure().npc_grievances[@ _index] = _grievance;
    return _grievance;
}

/// @desc Generates a unique grievance ID for an actor and cause.
/// @param {String} _actor_id The holding Chapter actor ID.
/// @param {String} _cause The grievance cause.
/// @returns {String}
function npc_grievance_generate_id(_actor_id, _cause) {
    var _base = $"grievance_{_actor_id}_{actor_definition_slug(_cause)}";
    var _candidate = _base;
    var _suffix = 2;
    while (npc_grievance_exists(_candidate)) {
        _candidate = _base + "_" + string(_suffix);
        _suffix++;
    }
    return _candidate;
}

/// @desc Creates a persistent grievance held by an NPC Chapter.
/// Accepts npc_grievance_create(_actor_id, _data) or
/// npc_grievance_create(_actor_id, _against_actor_id, _cause, _severity, _legitimacy, _public).
/// @param {String} _actor_id The holding Chapter actor ID.
/// @param {Struct|String} _data_or_against Payload struct or target actor ID.
/// @param {String|Undefined} _cause Cause for flat calls.
/// @param {Real|Undefined} _severity Severity for flat calls.
/// @param {Real|Undefined} _legitimacy Legitimacy for flat calls.
/// @param {Bool|Undefined} _public Publicness for flat calls.
/// @returns {String} The new grievance ID.
function npc_grievance_create(_actor_id, _data_or_against, _cause = undefined, _severity = undefined, _legitimacy = undefined, _public = undefined) {
    if (!npc_chapter_registry_exists(_actor_id)) {
        throw $"[NPC Grievance] Unknown NPC Chapter '{_actor_id}'";
    }
    npc_chapter_registry_assert_mutable(_actor_id, "Grievance create");
    var _data = undefined;
    if (is_struct(_data_or_against)) {
        _data = political_state_clone_plain(_data_or_against, "NPC Grievance create payload");
    } else if (is_string(_data_or_against)) {
        _data = { against_actor_id: _data_or_against };
        if (!is_undefined(_cause)) {
            _data.cause = _cause;
        }
        if (!is_undefined(_severity)) {
            _data.severity = _severity;
        }
        if (!is_undefined(_legitimacy)) {
            _data.legitimacy = _legitimacy;
        }
        if (!is_undefined(_public)) {
            _data.public = _public;
        }
    } else {
        throw $"[NPC Grievance] Create expected a struct or target actor ID, got {typeof(_data_or_against)}";
    }
    if (!struct_exists(_data, "cause") || !is_string(_data.cause) || _data.cause == "") {
        throw "[NPC Grievance] cause must be a non-empty string";
    }
    var _against = struct_exists(_data, "against_actor_id") ? _data.against_actor_id : "";
    if (!is_string(_against)) {
        throw "[NPC Grievance] against_actor_id must be a string";
    }
    if (_against != "" && !actor_registry_exists(_against)) {
        throw $"[NPC Grievance] Unknown target actor '{_against}'";
    }
    var _severity_value = struct_exists(_data, "severity") ? _data.severity : 25;
    var _legitimacy_value = struct_exists(_data, "legitimacy") ? _data.legitimacy : 50;
    var _confidence = struct_exists(_data, "confidence") ? _data.confidence : 100;
    var _scores = [_severity_value, _legitimacy_value, _confidence];
    for (var i = 0; i < array_length(_scores); i++) {
        if (!is_real(_scores[i]) || _scores[i] < 0 || _scores[i] > 100) {
            throw "[NPC Grievance] severity, legitimacy, and confidence must be reals in 0..100";
        }
    }
    var _is_public = struct_exists(_data, "public") ? _data.public : true;
    if (struct_exists(_data, "is_public")) {
        _is_public = _data.is_public;
    }
    if (!is_bool(_is_public)) {
        throw "[NPC Grievance] public must be a bool";
    }
    var _grievance_id = struct_exists(_data, "grievance_id") ? _data.grievance_id : npc_grievance_generate_id(_actor_id, _data.cause);
    if (!is_string(_grievance_id) || _grievance_id == "") {
        throw "[NPC Grievance] grievance_id must be a non-empty string";
    }
    if (npc_grievance_exists(_grievance_id)) {
        throw $"[NPC Grievance] Duplicate grievance_id '{_grievance_id}'";
    }
    var _turn = political_runtime_turn();
    var _status = struct_exists(_data, "status") ? _data.status : POLITICAL_STATUS_ACTIVE;
    if (!is_string(_status) || !array_contains(npc_grievance_statuses(), _status)) {
        throw $"[NPC Grievance] Invalid status '{_status}'";
    }
    var _notes = struct_exists(_data, "notes") ? _data.notes : "";
    var _resolution = struct_exists(_data, "resolution") ? _data.resolution : "";
    if (!is_string(_notes) || !is_string(_resolution)) {
        throw "[NPC Grievance] notes and resolution must be strings";
    }
    var _resolved = _status == POLITICAL_STATUS_SUCCEEDED || _status == POLITICAL_STATUS_INACTIVE;
    var _grievance = {
        grievance_id: _grievance_id,
        actor_id: _actor_id,
        against_actor_id: _against,
        cause: _data.cause,
        severity: _severity_value,
        legitimacy: _legitimacy_value,
        confidence: _confidence,
        public: _is_public,
        age_turns: 0,
        escalation_level: 0,
        escalations: [],
        status: _status,
        resolved: _resolved,
        resolution: _resolution,
        notes: _notes,
        created_turn: _turn,
        updated_turn: _turn,
        resolved_turn: _resolved ? _turn : -1,
        last_escalation_turn: -1,
    };
    npc_grievance_validate(_grievance, "NPC Grievance create");
    var _chapter = npc_chapter_registry_get(_actor_id);
    var _chapter_candidate = political_state_clone_plain(_chapter, "NPC Grievance create Chapter candidate");
    if (!array_contains(_chapter_candidate.grievance_ids, _grievance_id)) {
        array_push(_chapter_candidate.grievance_ids, _grievance_id);
    }
    var _grievance_candidate_list = political_state_clone_plain(
        npc_chapter_collection_read("npc_grievances"),
        "NPC Grievance create candidate list"
    );
    array_push(_grievance_candidate_list, _grievance);
    _chapter_candidate.autonomy = npc_autonomy_derive(_chapter_candidate, _turn, _grievance_candidate_list);
    _chapter_candidate.updated_turn = _turn;
    npc_chapter_definition_validate(_chapter_candidate, $"NPC Chapter '{_actor_id}' grievance create");
    array_push(npc_chapter_state_ensure().npc_grievances, _grievance);
    npc_chapter_registry_commit(_chapter_candidate);
    npc_grievance_link_relation(_grievance);
    return _grievance_id;
}

/// @desc Adds the grievance ID to an existing directed relation.
/// @param {Struct} _grievance The grievance record.
/// @returns {Bool} False when there is no target or directed relation.
function npc_grievance_link_relation(_grievance) {
    if (_grievance.against_actor_id == "") {
        return false;
    }
    var _relation = actor_registry_get_relation(_grievance.actor_id, _grievance.against_actor_id);
    if (is_undefined(_relation)) {
        return false;
    }
    if (!array_contains(_relation.grievance_ids, _grievance.grievance_id)) {
        var _ids = _relation.grievance_ids;
        array_push(_ids, _grievance.grievance_id);
        _relation.grievance_ids = _ids;
    }
    return true;
}

/// @desc Returns grievance IDs held by a Chapter in deterministic order.
/// @param {String} _actor_id The holding Chapter actor ID.
/// @param {Bool} _active_only When true, excludes resolved and inactive grievances.
/// @returns {Array<String>}
function npc_grievance_list(_actor_id, _active_only = false) {
    var _grievances = npc_chapter_collection_read("npc_grievances");
    var _ids = [];
    for (var i = 0; i < array_length(_grievances); i++) {
        var _grievance = _grievances[i];
        if (_grievance.actor_id != _actor_id) {
            continue;
        }
        if (_active_only && (_grievance.resolved || _grievance.status != POLITICAL_STATUS_ACTIVE)) {
            continue;
        }
        array_push(_ids, _grievance.grievance_id);
    }
    array_sort(_ids, npc_query_compare_strings);
    return _ids;
}

/// @desc Finds grievance IDs matching every supplied filter field.
/// @param {Struct} _filter Supported fields: actor_id, against_actor_id, cause, status, public, resolved.
/// @returns {Array<String>}
function npc_grievance_find(_filter) {
    if (!is_struct(_filter)) {
        throw $"[NPC Grievance] Find filter must be a struct, got {typeof(_filter)}";
    }
    var _allowed = ["actor_id", "against_actor_id", "cause", "status", "public", "resolved"];
    var _names = struct_get_names(_filter);
    for (var i = 0; i < array_length(_names); i++) {
        if (!array_contains(_allowed, _names[i])) {
            throw $"[NPC Grievance] Unknown query filter field '{_names[i]}'";
        }
    }
    var _grievances = npc_chapter_collection_read("npc_grievances");
    var _matches = [];
    for (var g = 0; g < array_length(_grievances); g++) {
        var _grievance = _grievances[g];
        var _match = true;
        for (var f = 0; f < array_length(_names); f++) {
            var _field = _names[f];
            if (_grievance[$ _field] != _filter[$ _field]) {
                _match = false;
                break;
            }
        }
        if (_match) {
            array_push(_matches, _grievance.grievance_id);
        }
    }
    array_sort(_matches, npc_query_compare_strings);
    return _matches;
}

/// @desc Updates mutable grievance fields without changing its identity.
/// @param {String} _grievance_id The grievance ID.
/// @param {Struct} _data Fields: severity, legitimacy, confidence, public, notes.
/// @returns {Bool} False when the grievance does not exist.
function npc_grievance_update(_grievance_id, _data) {
    var _index = npc_grievance_find_index(_grievance_id);
    if (_index < 0) {
        return false;
    }
    if (!is_struct(_data)) {
        throw $"[NPC Grievance] Update expected a struct, got {typeof(_data)}";
    }
    var _grievance = political_state_clone_plain(
        npc_chapter_collection_read("npc_grievances")[_index],
        "NPC Grievance update candidate"
    );
    npc_chapter_registry_assert_mutable(_grievance.actor_id, "Grievance update");
    var _allowed = ["severity", "legitimacy", "confidence", "public", "notes"];
    var _names = struct_get_names(_data);
    for (var i = 0; i < array_length(_names); i++) {
        if (!array_contains(_allowed, _names[i])) {
            throw $"[NPC Grievance] Unknown or immutable update field '{_names[i]}'";
        }
    }
    var _scores = ["severity", "legitimacy", "confidence"];
    for (var s = 0; s < array_length(_scores); s++) {
        var _field = _scores[s];
        if (!struct_exists(_data, _field)) {
            continue;
        }
        if (!is_real(_data[$ _field]) || _data[$ _field] < 0 || _data[$ _field] > 100) {
            throw $"[NPC Grievance] {_field} must be a real in 0..100";
        }
        _grievance[$ _field] = _data[$ _field];
    }
    if (struct_exists(_data, "public")) {
        if (!is_bool(_data.public)) {
            throw "[NPC Grievance] public must be a bool";
        }
        _grievance.public = _data.public;
    }
    if (struct_exists(_data, "notes")) {
        if (!is_string(_data.notes)) {
            throw "[NPC Grievance] notes must be a string";
        }
        _grievance.notes = _data.notes;
    }
    _grievance.updated_turn = political_runtime_turn();
    npc_grievance_validate(_grievance, $"NPC Grievance '{_grievance_id}'");
    npc_grievance_store(_grievance, _index);
    npc_autonomy_calculate(_grievance.actor_id);
    return true;
}

/// @desc Resolves a grievance while preserving its record and history.
/// @param {String} _grievance_id The grievance ID.
/// @param {String} _resolution Resolution label.
/// @returns {Bool} False when missing or already resolved.
function npc_grievance_resolve(_grievance_id, _resolution = "resolved") {
    var _index = npc_grievance_find_index(_grievance_id);
    if (_index < 0) {
        return false;
    }
    var _grievance = political_state_clone_plain(
        npc_chapter_collection_read("npc_grievances")[_index],
        "NPC Grievance resolve candidate"
    );
    if (_grievance.resolved) {
        return false;
    }
    if (!is_string(_resolution) || _resolution == "") {
        throw "[NPC Grievance] resolution must be a non-empty string";
    }
    npc_chapter_registry_assert_mutable(_grievance.actor_id, "Grievance resolve");
    var _turn = political_runtime_turn();
    _grievance.resolved = true;
    _grievance.status = POLITICAL_STATUS_SUCCEEDED;
    _grievance.resolution = _resolution;
    _grievance.resolved_turn = _turn;
    _grievance.updated_turn = _turn;
    npc_grievance_validate(_grievance, $"NPC Grievance '{_grievance_id}'");
    npc_grievance_store(_grievance, _index);
    npc_autonomy_calculate(_grievance.actor_id);
    return true;
}

/// @desc Derives the escalation level from severity, legitimacy, confidence, and age.
/// @param {Struct} _grievance The grievance record.
/// @returns {Real} Level in 0..3.
function npc_grievance_derived_escalation_level(_grievance) {
    var _pressure = _grievance.severity * 0.60;
    _pressure += _grievance.legitimacy * 0.25;
    _pressure += min(_grievance.age_turns, 20) * 0.75;
    _pressure *= _grievance.confidence / 100;
    if (_pressure >= 85) {
        return 3;
    }
    if (_pressure >= 65) {
        return 2;
    }
    if (_pressure >= 40) {
        return 1;
    }
    return 0;
}

/// @desc Evaluates and records a grievance escalation when its derived level rises.
/// @param {String} _grievance_id The grievance ID.
/// @param {Real|Undefined} _turn Optional turn override.
/// @returns {Struct|Undefined} The new escalation, or undefined when no transition occurs.
function npc_grievance_escalate(_grievance_id, _turn = undefined) {
    var _index = npc_grievance_find_index(_grievance_id);
    if (_index < 0) {
        throw $"[NPC Grievance] Unknown grievance '{_grievance_id}'";
    }
    var _grievance = political_state_clone_plain(
        npc_chapter_collection_read("npc_grievances")[_index],
        "NPC Grievance escalation candidate"
    );
    if (_grievance.resolved || _grievance.status != POLITICAL_STATUS_ACTIVE) {
        return undefined;
    }
    npc_chapter_registry_assert_mutable(_grievance.actor_id, "Grievance escalation");
    var _current_turn = is_undefined(_turn) ? political_runtime_turn() : _turn;
    if (!is_real(_current_turn)) {
        throw "[NPC Grievance] _turn must be a real";
    }
    _grievance.age_turns = max(_grievance.age_turns, max(0, _current_turn - _grievance.created_turn));
    var _level = npc_grievance_derived_escalation_level(_grievance);
    if (_level <= _grievance.escalation_level) {
        _grievance.updated_turn = _current_turn;
        npc_grievance_validate(_grievance, $"NPC Grievance '{_grievance_id}'");
        npc_grievance_store(_grievance, _index);
        npc_autonomy_calculate(_grievance.actor_id);
        return undefined;
    }
    var _escalation = {
        escalation_id: $"escalation_{_grievance_id}_{_level}",
        grievance_id: _grievance_id,
        actor_id: _grievance.actor_id,
        against_actor_id: _grievance.against_actor_id,
        level: _level,
        trigger: npc_grievance_escalation_trigger(_level),
        reason: $"severity={_grievance.severity}, legitimacy={_grievance.legitimacy}, age={_grievance.age_turns}",
        turn: _current_turn,
    };
    array_push(_grievance.escalations, _escalation);
    _grievance.escalation_level = _level;
    _grievance.last_escalation_turn = _current_turn;
    _grievance.updated_turn = _current_turn;
    npc_grievance_validate(_grievance, $"NPC Grievance '{_grievance_id}'");
    var _chapter = npc_chapter_registry_get(_grievance.actor_id);
    var _chapter_candidate = political_state_clone_plain(_chapter, "NPC Grievance escalation Chapter candidate");
    var _group = _level == 1 ? "reformists" : "separatists";
    var _delta = _level == 1 ? 3 : 3 + (_level - 2) * 2;
    _chapter_candidate.internal_politics = npc_internal_politics_apply_shift(
        _chapter_candidate.internal_politics,
        _group,
        _delta
    );
    _chapter_candidate.internal_politics.last_updated_turn = _current_turn;
    npc_internal_politics_validate(
        _chapter_candidate.internal_politics,
        $"NPC Chapter '{_grievance.actor_id}'.internal_politics"
    );
    _chapter_candidate.autonomy = npc_autonomy_derive(_chapter_candidate, _current_turn);
    _chapter_candidate.updated_turn = _current_turn;
    npc_chapter_definition_validate(_chapter_candidate, $"NPC Chapter '{_grievance.actor_id}' escalation");
    npc_grievance_store(_grievance, _index);
    npc_chapter_registry_commit(_chapter_candidate);
    return _escalation;
}

/// @desc Checks escalation policy for one Chapter or every Chapter.
/// @param {String|Undefined} _actor_id Optional Chapter actor ID; undefined checks all grievances.
/// @param {Real|Undefined} _turn Optional turn override.
/// @returns {Array<Struct>} New escalation records in deterministic grievance order.
function npc_grievance_check_escalations(_actor_id = undefined, _turn = undefined) {
    var _ids = [];
    if (!is_undefined(_actor_id)) {
        if (!is_string(_actor_id) || !npc_chapter_registry_exists(_actor_id)) {
            throw $"[NPC Grievance] Unknown NPC Chapter '{_actor_id}'";
        }
        _ids = npc_grievance_list(_actor_id);
    } else {
        var _grievances = npc_chapter_collection_read("npc_grievances");
        for (var i = 0; i < array_length(_grievances); i++) {
            array_push(_ids, _grievances[i].grievance_id);
        }
        array_sort(_ids, npc_query_compare_strings);
    }
    var _new_escalations = [];
    for (var i = 0; i < array_length(_ids); i++) {
        var _escalation = npc_grievance_escalate(_ids[i], _turn);
        if (!is_undefined(_escalation)) {
            array_push(_new_escalations, _escalation);
        }
    }
    return _new_escalations;
}

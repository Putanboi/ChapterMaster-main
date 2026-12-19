/// M2: NPC Chapter leadership and deterministic succession challenges.
/// The Chapter keeps one active leader plus rival claimant IDs and leader history.

/// @desc Returns valid leader lifecycle statuses.
/// @returns {Array<String>}
function npc_leader_statuses() {
    static _statuses = [
        "active",
        "deposed",
        "dead",
        "missing",
        "retired",
        "rival",
        "destroyed",
    ];
    return _statuses;
}

/// @desc Builds a default leader record for a Chapter.
/// @param {String} _actor_id The owning Chapter actor ID.
/// @param {String} _display_name The Chapter display name.
/// @param {Real} _turn The starting turn.
/// @returns {Struct}
function npc_leader_default(_actor_id, _display_name, _turn) {
    return {
        leader_id: $"leader_{_actor_id}_01",
        actor_id: _actor_id,
        name: _display_name + " Chapter Master",
        role: "chapter_master",
        traits: [],
        legitimacy: 60,
        started_turn: _turn,
        tenure_turns: 0,
        status: "active",
        rival_claimant_ids: [],
        succession_rule: "challenge",
    };
}

/// @desc Normalizes a leader payload against defaults or an existing leader.
/// @param {Any|Undefined} _data Incoming leader fields.
/// @param {String} _actor_id The owning Chapter actor ID.
/// @param {String} _display_name The Chapter display name used for default naming.
/// @param {Real} _turn The current turn.
/// @param {Struct|Undefined} _existing Optional existing leader to preserve fields from.
/// @returns {Struct}
function npc_leader_normalize(_data, _actor_id, _display_name, _turn, _existing = undefined) {
    var _base = npc_leader_default(_actor_id, _display_name, _turn);
    if (!is_undefined(_existing)) {
        npc_leader_validate(_existing, "NPC Leader existing");
        _base = political_state_clone_plain(_existing, "NPC Leader existing");
    }
    if (is_undefined(_data)) {
        return political_state_clone_plain(_base, "NPC Leader");
    }
    if (!is_struct(_data)) {
        throw $"[NPC Leader] Normalize expected a struct, got {typeof(_data)}";
    }
    var _leader_id = _base.leader_id;
    if (struct_exists(_data, "leader_id")) {
        if (!is_string(_data.leader_id) || _data.leader_id == "") {
            throw "[NPC Leader] leader_id must be a non-empty string";
        }
        _leader_id = _data.leader_id;
    }
    var _name = _base.name;
    if (struct_exists(_data, "name")) {
        if (!is_string(_data.name) || _data.name == "") {
            throw "[NPC Leader] name must be a non-empty string";
        }
        _name = _data.name;
    }
    var _role = _base.role;
    if (struct_exists(_data, "role")) {
        if (!is_string(_data.role) || _data.role == "") {
            throw "[NPC Leader] role must be a non-empty string";
        }
        _role = _data.role;
    }
    var _traits = _base.traits;
    if (struct_exists(_data, "traits")) {
        if (!is_array(_data.traits)) {
            throw "[NPC Leader] traits must be an array of strings";
        }
        _traits = [];
        for (var i = 0; i < array_length(_data.traits); i++) {
            if (!is_string(_data.traits[i])) {
                throw $"[NPC Leader] traits[{i}] must be a string";
            }
            array_push(_traits, _data.traits[i]);
        }
    }
    var _legitimacy = _base.legitimacy;
    if (struct_exists(_data, "legitimacy")) {
        if (!is_real(_data.legitimacy) || _data.legitimacy < 0 || _data.legitimacy > 100) {
            throw "[NPC Leader] legitimacy must be a real in 0..100";
        }
        _legitimacy = _data.legitimacy;
    }
    var _started_turn = _base.started_turn;
    if (struct_exists(_data, "started_turn")) {
        if (!is_real(_data.started_turn)) {
            throw "[NPC Leader] started_turn must be a real";
        }
        _started_turn = _data.started_turn;
    }
    var _tenure = _base.tenure_turns;
    if (struct_exists(_data, "tenure_turns")) {
        if (!is_real(_data.tenure_turns) || _data.tenure_turns < 0) {
            throw "[NPC Leader] tenure_turns must be a real >= 0";
        }
        _tenure = _data.tenure_turns;
    } else {
        _tenure = max(0, _turn - _started_turn);
    }
    var _status = _base.status;
    if (struct_exists(_data, "status")) {
        if (!is_string(_data.status) || !array_contains(npc_leader_statuses(), _data.status)) {
            throw $"[NPC Leader] Invalid leader status '{_data.status}'";
        }
        _status = _data.status;
    }
    var _rivals = _base.rival_claimant_ids;
    if (struct_exists(_data, "rival_claimant_ids")) {
        if (!is_array(_data.rival_claimant_ids)) {
            throw "[NPC Leader] rival_claimant_ids must be an array of strings";
        }
        _rivals = [];
        for (var i = 0; i < array_length(_data.rival_claimant_ids); i++) {
            if (!is_string(_data.rival_claimant_ids[i])) {
                throw $"[NPC Leader] rival_claimant_ids[{i}] must be a string";
            }
            array_push(_rivals, _data.rival_claimant_ids[i]);
        }
    }
    var _rule = _base.succession_rule;
    if (struct_exists(_data, "succession_rule")) {
        if (!is_string(_data.succession_rule) || !array_contains(npc_chapter_definition_succession_rules(), _data.succession_rule)) {
            throw $"[NPC Leader] Invalid succession_rule '{_data.succession_rule}'";
        }
        _rule = _data.succession_rule;
    }
    return {
        leader_id: _leader_id,
        actor_id: _actor_id,
        name: _name,
        role: _role,
        traits: _traits,
        legitimacy: _legitimacy,
        started_turn: _started_turn,
        tenure_turns: _tenure,
        status: _status,
        rival_claimant_ids: _rivals,
        succession_rule: _rule,
    };
}

/// @desc Validates a normalized leader record.
/// @param {Struct} _leader The leader record.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function npc_leader_validate(_leader, _context = "NPC Leader") {
    if (!is_struct(_leader)) {
        throw $"[NPC Leader] {_context}: expected a struct, got {typeof(_leader)}";
    }
    var _strings = ["leader_id", "actor_id", "name", "role", "status", "succession_rule"];
    for (var i = 0; i < array_length(_strings); i++) {
        var _field = _strings[i];
        if (!struct_exists(_leader, _field) || !is_string(_leader[$ _field]) || _leader[$ _field] == "") {
            throw $"[NPC Leader] {_context}.{_field}: expected a non-empty string";
        }
    }
    if (!array_contains(npc_leader_statuses(), _leader.status)) {
        throw $"[NPC Leader] {_context}.status: invalid leader status '{_leader.status}'";
    }
    if (!array_contains(npc_chapter_definition_succession_rules(), _leader.succession_rule)) {
        throw $"[NPC Leader] {_context}.succession_rule: invalid rule '{_leader.succession_rule}'";
    }
    if (!struct_exists(_leader, "legitimacy") || !is_real(_leader.legitimacy)
        || _leader.legitimacy < 0 || _leader.legitimacy > 100) {
        throw $"[NPC Leader] {_context}.legitimacy: expected a real in 0..100";
    }
    if (!struct_exists(_leader, "started_turn") || !is_real(_leader.started_turn)) {
        throw $"[NPC Leader] {_context}.started_turn: expected a real";
    }
    if (!struct_exists(_leader, "tenure_turns") || !is_real(_leader.tenure_turns) || _leader.tenure_turns < 0) {
        throw $"[NPC Leader] {_context}.tenure_turns: expected a real >= 0";
    }
    if (!struct_exists(_leader, "traits") || !is_array(_leader.traits)) {
        throw $"[NPC Leader] {_context}.traits: expected an array of strings";
    }
    for (var t = 0; t < array_length(_leader.traits); t++) {
        if (!is_string(_leader.traits[t])) {
            throw $"[NPC Leader] {_context}.traits[{t}]: expected a string";
        }
    }
    if (!struct_exists(_leader, "rival_claimant_ids") || !is_array(_leader.rival_claimant_ids)) {
        throw $"[NPC Leader] {_context}.rival_claimant_ids: expected an array of strings";
    }
    for (var r = 0; r < array_length(_leader.rival_claimant_ids); r++) {
        if (!is_string(_leader.rival_claimant_ids[r])) {
            throw $"[NPC Leader] {_context}.rival_claimant_ids[{r}]: expected a string";
        }
    }
    return true;
}

/// @desc Returns the current leader record for a Chapter.
/// @param {String} _actor_id The Chapter actor ID.
/// @returns {Struct|Undefined}
function npc_leader_get(_actor_id) {
    var _chapter = npc_chapter_registry_get(_actor_id);
    if (is_undefined(_chapter)) {
        return undefined;
    }
    return political_state_clone_plain(_chapter.leader, "NPC Leader query");
}

/// @desc Changes the succession rule of a Chapter's leader.
/// @param {String} _actor_id The Chapter actor ID.
/// @param {String} _succession_rule A value from npc_chapter_definition_succession_rules().
/// @returns {Struct} The updated leader.
function npc_leader_set_succession_rule(_actor_id, _succession_rule) {
    var _chapter = npc_chapter_registry_get(_actor_id);
    if (is_undefined(_chapter)) {
        throw $"[NPC Leader] Unknown NPC Chapter '{_actor_id}'";
    }
    npc_chapter_registry_assert_mutable(_actor_id, "Leader succession rule");
    if (!is_string(_succession_rule) || !array_contains(npc_chapter_definition_succession_rules(), _succession_rule)) {
        throw $"[NPC Leader] Invalid succession_rule '{_succession_rule}'";
    }
    var _candidate = political_state_clone_plain(_chapter, "NPC Leader rule candidate");
    _candidate.leader.succession_rule = _succession_rule;
    _candidate.updated_turn = political_runtime_turn();
    npc_chapter_definition_validate(_candidate, $"NPC Chapter '{_actor_id}' succession rule");
    npc_chapter_registry_commit(_candidate);
    return npc_leader_get(_actor_id);
}

/// @desc Builds the next unused leader ID for a Chapter.
/// @param {Struct} _chapter The Chapter profile.
/// @returns {String}
function npc_leader_next_id(_chapter) {
    var _actor_id = _chapter.actor_id;
    var _index = array_length(_chapter.leader_history) + 2;
    var _candidate = $"leader_{_actor_id}_{_index}";
    var _suffix = _index;
    while (_candidate == _chapter.leader.leader_id || npc_leader_history_has_id(_chapter.leader_history, _candidate)) {
        _suffix++;
        _candidate = $"leader_{_actor_id}_{_suffix}";
    }
    return _candidate;
}

/// @desc Returns true when history already contains a leader ID.
/// @param {Array<Struct>} _history The history array.
/// @param {String} _leader_id The ID to test.
/// @returns {Bool}
function npc_leader_history_has_id(_history, _leader_id) {
    for (var i = 0; i < array_length(_history); i++) {
        if (_history[i].leader_id == _leader_id) {
            return true;
        }
    }
    return false;
}

/// @desc Runs a succession challenge against the active leader.
/// A challenger with strictly higher legitimacy replaces the leader; otherwise the
/// challenger becomes a recorded rival claimant. The active succession_rule must
/// permit challenges, and an optional override can be supplied.
/// @param {String} _actor_id The Chapter actor ID.
/// @param {Struct|String|Undefined} _challenger Either a challenger struct or a name.
/// @param {Real|Undefined} _legitimacy Challenger legitimacy when a name string is used.
/// @param {String|Undefined} _succession_rule Optional rule override.
/// @returns {Struct} Transition result with success, changed, outcome, leader_id, challenger_id.
function npc_leader_challenge(_actor_id, _challenger = undefined, _legitimacy = undefined, _succession_rule = undefined) {
    var _chapter = npc_chapter_registry_get(_actor_id);
    if (is_undefined(_chapter)) {
        throw $"[NPC Leader] Unknown NPC Chapter '{_actor_id}'";
    }
    npc_chapter_registry_assert_mutable(_actor_id, "Leader challenge");
    var _candidate = political_state_clone_plain(_chapter, "NPC Leader challenge candidate");
    var _leader = _candidate.leader;
    if (_leader.status != "active") {
        throw $"[NPC Leader] Chapter '{_actor_id}' has no active leader to challenge";
    }
    var _rule = _leader.succession_rule;
    if (!is_undefined(_succession_rule)) {
        if (!is_string(_succession_rule) || !array_contains(npc_chapter_definition_succession_rules(), _succession_rule)) {
            throw $"[NPC Leader] Invalid succession_rule '{_succession_rule}'";
        }
        _rule = _succession_rule;
    }
    var _challenge_rules = [
        "challenge",
        "trial_by_combat",
        "trial_by_challenge",
        "election",
        "merit",
        "seniority",
    ];
    if (!array_contains(_challenge_rules, _rule)) {
        throw $"[NPC Leader] Succession rule '{_rule}' does not permit a challenge transition";
    }
    var _turn = political_runtime_turn();
    var _challenger_name = "Challenger";
    var _challenger_legitimacy = 50;
    var _challenger_traits = [];
    if (is_struct(_challenger)) {
        if (struct_exists(_challenger, "name")) {
            if (!is_string(_challenger.name) || _challenger.name == "") {
                throw "[NPC Leader] challenger.name must be a non-empty string";
            }
            _challenger_name = _challenger.name;
        }
        if (struct_exists(_challenger, "legitimacy")) {
            if (!is_real(_challenger.legitimacy) || _challenger.legitimacy < 0 || _challenger.legitimacy > 100) {
                throw "[NPC Leader] challenger.legitimacy must be a real in 0..100";
            }
            _challenger_legitimacy = _challenger.legitimacy;
        }
        if (struct_exists(_challenger, "traits")) {
            if (!is_array(_challenger.traits)) {
                throw "[NPC Leader] challenger.traits must be an array of strings";
            }
            for (var i = 0; i < array_length(_challenger.traits); i++) {
                if (!is_string(_challenger.traits[i])) {
                    throw "[NPC Leader] challenger.traits must contain only strings";
                }
                array_push(_challenger_traits, _challenger.traits[i]);
            }
        }
    } else if (is_string(_challenger) && _challenger != "") {
        _challenger_name = _challenger;
    } else if (!is_undefined(_challenger)) {
        throw $"[NPC Leader] challenger must be a struct, string, or undefined, got {typeof(_challenger)}";
    }
    if (!is_undefined(_legitimacy)) {
        if (!is_real(_legitimacy) || _legitimacy < 0 || _legitimacy > 100) {
            throw "[NPC Leader] Challenger legitimacy must be a real in 0..100";
        }
        if (is_string(_challenger) || is_undefined(_challenger)) {
            _challenger_legitimacy = _legitimacy;
        }
    }

    var _challenger_id = $"leader_{_actor_id}_claimant_{array_length(_leader.rival_claimant_ids) + 1}";
    var _result = {
        success: true,
        changed: false,
        outcome: "rejected",
        rule: _rule,
        leader_id: _leader.leader_id,
        previous_leader_id: _leader.leader_id,
        challenger_id: _challenger_id,
        turn: _turn,
    };
    if (_challenger_legitimacy > _leader.legitimacy) {
        var _new_id = npc_leader_next_id(_candidate);
        var _old_leader = political_state_clone_plain(_leader, "NPC Leader history");
        _old_leader.status = "deposed";
        _old_leader.tenure_turns = max(_old_leader.tenure_turns, max(0, _turn - _old_leader.started_turn));
        array_push(_candidate.leader_history, _old_leader);

        var _new_leader = {
            leader_id: _new_id,
            actor_id: _actor_id,
            name: _challenger_name,
            role: _leader.role,
            traits: _challenger_traits,
            legitimacy: _challenger_legitimacy,
            started_turn: _turn,
            tenure_turns: 0,
            status: "active",
            rival_claimant_ids: [],
            succession_rule: _rule,
        };
        _candidate.leader = _new_leader;
        _result.changed = true;
        _result.outcome = "succeeded";
        _result.leader_id = _new_id;
        _result.challenger_id = _new_id;
    } else {
        var _rivals = _leader.rival_claimant_ids;
        if (!array_contains(_rivals, _challenger_id)) {
            array_push(_rivals, _challenger_id);
            _leader.rival_claimant_ids = _rivals;
        }
        _leader.legitimacy = clamp(_leader.legitimacy - 2, 0, 100);
    }
    _candidate.updated_turn = _turn;
    npc_chapter_definition_validate(_candidate, $"NPC Chapter '{_actor_id}'");
    npc_chapter_registry_commit(_candidate);
    return _result;
}

/// @desc Alias used by succession callers naming the transition explicitly.
/// @param {String} _actor_id The Chapter actor ID.
/// @param {Struct|String|Undefined} _challenger The challenger payload or name.
/// @param {Real|Undefined} _legitimacy Optional challenger legitimacy.
/// @param {String|Undefined} _succession_rule Optional rule override.
/// @returns {Struct}
function npc_leader_succession_challenge(_actor_id, _challenger = undefined, _legitimacy = undefined, _succession_rule = undefined) {
    return npc_leader_challenge(_actor_id, _challenger, _legitimacy, _succession_rule);
}

/// @desc Advances a leader's tenure to the current or supplied turn.
/// @param {String} _actor_id The Chapter actor ID.
/// @param {Real|Undefined} _turn Optional turn override.
/// @returns {Struct} The updated leader.
function npc_leader_update_tenure(_actor_id, _turn = undefined) {
    var _chapter = npc_chapter_registry_get(_actor_id);
    if (is_undefined(_chapter)) {
        throw $"[NPC Leader] Unknown NPC Chapter '{_actor_id}'";
    }
    var _current_turn = is_undefined(_turn) ? political_runtime_turn() : _turn;
    if (!is_real(_current_turn)) {
        throw "[NPC Leader] _turn must be a real";
    }
    npc_chapter_registry_assert_mutable(_actor_id, "Leader tenure update");
    var _candidate = political_state_clone_plain(_chapter, "NPC Leader tenure candidate");
    _candidate.leader.tenure_turns = max(0, _current_turn - _candidate.leader.started_turn);
    npc_chapter_definition_validate(_candidate, $"NPC Chapter '{_actor_id}' tenure update");
    npc_chapter_registry_commit(_candidate);
    return npc_leader_get(_actor_id);
}

/// M2: derived autonomy projections for NPC Chapters.
/// Autonomy is always computed from seven authoritative factors; direct values are ignored.

/// @desc Returns the seven autonomy factor names in canonical order.
/// @returns {Array<String>}
function npc_autonomy_factor_names() {
    static _factors = [
        "grievance_pressure",
        "obligation_strain",
        "institutional_loyalty",
        "recognition",
        "internal_support",
        "military_confidence",
        "economic_self_sufficiency",
    ];
    return _factors;
}

/// @desc Builds a zeroed factor struct.
/// @returns {Struct}
function npc_autonomy_zero_factors() {
    var _factors = {};
    var _names = npc_autonomy_factor_names();
    for (var i = 0; i < array_length(_names); i++) {
        _factors[$ _names[i]] = 0;
    }
    return _factors;
}

/// @desc Returns the default derived autonomy state.
/// @returns {Struct}
function npc_autonomy_default_state() {
    return {
        declared: false,
        effective_autonomy: 0,
        secession_risk: 0,
        reform_risk: 0,
        obedience_cost: 0,
        independence_capacity: 0,
        factors: npc_autonomy_zero_factors(),
        calculated_turn: political_runtime_turn(),
    };
}

/// @desc Validates a derived autonomy struct.
/// @param {Struct} _autonomy The autonomy state.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function npc_autonomy_validate(_autonomy, _context = "NPC Autonomy") {
    if (!is_struct(_autonomy)) {
        throw $"[NPC Autonomy] {_context}: expected a struct, got {typeof(_autonomy)}";
    }
    var _numeric_fields = [
        "effective_autonomy",
        "secession_risk",
        "reform_risk",
        "obedience_cost",
        "independence_capacity",
        "calculated_turn",
    ];
    for (var i = 0; i < array_length(_numeric_fields); i++) {
        var _field = _numeric_fields[i];
        if (!struct_exists(_autonomy, _field) || !is_real(_autonomy[$ _field])) {
            throw $"[NPC Autonomy] {_context}.{_field}: expected a real";
        }
    }
    var _bounded = [
        "effective_autonomy",
        "secession_risk",
        "reform_risk",
        "obedience_cost",
        "independence_capacity",
    ];
    for (var i = 0; i < array_length(_bounded); i++) {
        var _field = _bounded[i];
        var _value = _autonomy[$ _field];
        if (_value < 0 || _value > 100) {
            throw $"[NPC Autonomy] {_context}.{_field}: {_value} is outside 0..100";
        }
    }
    if (!struct_exists(_autonomy, "declared") || !is_bool(_autonomy.declared)) {
        throw $"[NPC Autonomy] {_context}.declared: expected a bool";
    }
    if (!struct_exists(_autonomy, "factors") || !is_struct(_autonomy.factors)) {
        throw $"[NPC Autonomy] {_context}.factors: expected a struct";
    }
    var _factor_names = npc_autonomy_factor_names();
    var _actual_names = struct_get_names(_autonomy.factors);
    if (array_length(_actual_names) != array_length(_factor_names)) {
        throw $"[NPC Autonomy] {_context}.factors: expected exactly {array_length(_factor_names)} factors";
    }
    for (var f = 0; f < array_length(_factor_names); f++) {
        var _factor = _factor_names[f];
        if (!struct_exists(_autonomy.factors, _factor) || !is_real(_autonomy.factors[$ _factor])) {
            throw $"[NPC Autonomy] {_context}.factors.{_factor}: expected a real";
        }
        var _factor_value = _autonomy.factors[$ _factor];
        if (_factor_value < 0 || _factor_value > 100) {
            throw $"[NPC Autonomy] {_context}.factors.{_factor}: {_factor_value} is outside 0..100";
        }
    }
    return true;
}

/// @desc Returns the autonomy state of an NPC Chapter.
/// @param {String} _actor_id The Chapter actor ID.
/// @returns {Struct|Undefined}
function npc_autonomy_get(_actor_id) {
    var _chapter = npc_chapter_registry_get(_actor_id);
    if (is_undefined(_chapter)) {
        return undefined;
    }
    return political_state_clone_plain(_chapter.autonomy, "NPC Autonomy query");
}

/// @desc Computes grievance pressure from active grievances held by a Chapter.
/// @param {String} _actor_id The Chapter actor ID.
/// @param {Real} _current_turn The current turn.
/// @param {Array<Struct>|Undefined} _grievances Optional candidate grievance collection.
/// @returns {Real} Pressure in 0..100.
function npc_autonomy_grievance_pressure(_actor_id, _current_turn, _grievances = undefined) {
    if (is_undefined(_grievances)) {
        _grievances = npc_chapter_collection_read("npc_grievances");
    }
    var _highest = 0;
    var _weighted_sum = 0;
    var _count = 0;
    for (var i = 0; i < array_length(_grievances); i++) {
        var _grievance = _grievances[i];
        if (_grievance.actor_id != _actor_id || _grievance.resolved || _grievance.status != POLITICAL_STATUS_ACTIVE) {
            continue;
        }
        var _age = max(_grievance.age_turns, max(0, _current_turn - _grievance.created_turn));
        var _pressure = clamp(_grievance.severity * 0.65 + _grievance.legitimacy * 0.25 + min(_age, 20) * 0.5, 0, 100);
        if (_pressure > _highest) {
            _highest = _pressure;
        }
        _weighted_sum += _pressure;
        _count++;
    }
    if (_count == 0) {
        return 0;
    }
    var _average = _weighted_sum / _count;
    return clamp(round(_highest * 0.75 + _average * 0.25), 0, 100);
}

/// @desc Computes obligation strain from active or unpaid obligation records.
/// @param {Struct} _chapter The Chapter profile.
/// @returns {Real} Strain in 0..100.
function npc_autonomy_obligation_strain(_chapter) {
    var _obligations = _chapter.obligations;
    var _strain = 0;
    var _count = 0;
    for (var i = 0; i < array_length(_obligations); i++) {
        var _obligation = _obligations[i];
        if (!is_struct(_obligation)) {
            continue;
        }
        var _status = struct_exists(_obligation, "status") ? string_lower(string(_obligation.status)) : "active";
        if (_status == "paid" || _status == "resolved" || _status == "completed" || _status == "succeeded" || _status == "inactive") {
            continue;
        }
        if (struct_exists(_obligation, "paid") && _obligation.paid == true) {
            continue;
        }
        if (struct_exists(_obligation, "resolved") && _obligation.resolved == true) {
            continue;
        }
        var _value = 50;
        if (struct_exists(_obligation, "severity") && is_real(_obligation.severity)) {
            _value = clamp(_obligation.severity, 0, 100);
        } else if (struct_exists(_obligation, "strain") && is_real(_obligation.strain)) {
            _value = clamp(_obligation.strain, 0, 100);
        } else if (struct_exists(_obligation, "amount") && is_real(_obligation.amount)) {
            _value = clamp(_obligation.amount, 0, 100);
        } else if (struct_exists(_obligation, "value") && is_real(_obligation.value)) {
            _value = clamp(_obligation.value, 0, 100);
        }
        _strain += _value;
        _count++;
    }
    if (_count == 0) {
        return 0;
    }
    return clamp(round(_strain / _count), 0, 100);
}

/// @desc Maps legal status to recognition of the Chapter's autonomy claim.
/// @param {String} _legal_status The Chapter legal status.
/// @returns {Real}
function npc_autonomy_recognition_from_status(_legal_status) {
    switch (_legal_status) {
        case "autonomous_recognized":
            return 80;
        case "autonomous_unrecognized":
            return 40;
        case "provisional_charter":
            return 30;
        case "secessionist":
            return 20;
        case "imperial_subject":
            return 10;
        case "successor_pending":
            return 10;
        case "excommunicate":
            return 0;
        case "destroyed":
            return 0;
        default:
            return 0;
    }
}

/// @desc Computes aggregate military and economic capability scores from strategic_capability.
/// @param {Struct} _capabilities The capability struct.
/// @param {String} _mode Either "military" or "economic".
/// @returns {Real} Score in 0..100.
function npc_autonomy_capability_score(_capabilities, _mode) {
    var _keys = [];
    if (_mode == "economic") {
        _keys = ["industrial_capacity", "logistics_capacity", "production", "resources"];
    } else {
        _keys = ["home_defence", "manpower", "battle_companies", "veteran_companies", "capital_ships", "cruisers", "escorts", "military"];
    }
    var _sum = 0;
    var _count = 0;
    for (var i = 0; i < array_length(_keys); i++) {
        var _key = _keys[i];
        if (!struct_exists(_capabilities, _key) || !is_real(_capabilities[$ _key])) {
            continue;
        }
        var _value = _capabilities[$ _key];
        if (_value < 0) {
            _value = 0;
        }
        if (_key == "manpower" || _key == "battle_companies" || _key == "veteran_companies") {
            _value = clamp(_value, 0, 100);
        } else if (_key == "capital_ships" || _key == "cruisers" || _key == "escorts") {
            _value = clamp(_value * 10, 0, 100);
        } else {
            _value = clamp(_value, 0, 100);
        }
        _sum += _value;
        _count++;
    }
    if (_count == 0) {
        if (_mode == "economic") {
            return 30;
        }
        return 50;
    }
    return clamp(round(_sum / _count), 0, 100);
}

/// @desc Derives all seven factors and autonomy projections for a profile candidate.
/// @param {Struct} _chapter The Chapter profile candidate.
/// @param {Real} _turn The calculation turn.
/// @param {Array<Struct>|Undefined} _grievances Optional candidate grievance collection.
/// @returns {Struct} The validated derived autonomy state.
function npc_autonomy_derive(_chapter, _turn, _grievances = undefined) {
    var _politics = npc_internal_politics_normalize(undefined, _chapter.internal_politics);
    var _loyalty = _chapter.loyalty;
    var _factors = npc_autonomy_zero_factors();
    _factors.grievance_pressure = npc_autonomy_grievance_pressure(_chapter.actor_id, _turn, _grievances);
    _factors.obligation_strain = npc_autonomy_obligation_strain(_chapter);
    _factors.institutional_loyalty = clamp(_loyalty.institutional_loyalty.imperium, 0, 100);
    _factors.recognition = npc_autonomy_recognition_from_status(_chapter.legal_status);
    _factors.internal_support = clamp(round(_politics.reformists + _politics.separatists), 0, 100);
    _factors.military_confidence = npc_autonomy_capability_score(_chapter.strategic_capability, "military");
    _factors.economic_self_sufficiency = npc_autonomy_capability_score(_chapter.strategic_capability, "economic");

    var _effective = round(clamp(
        _factors.grievance_pressure * 0.25
        + _factors.obligation_strain * 0.15
        + (100 - _factors.institutional_loyalty) * 0.20
        + _factors.recognition * 0.10
        + _factors.internal_support * 0.10
        + _factors.military_confidence * 0.10
        + _factors.economic_self_sufficiency * 0.10,
        0,
        100
    ));
    var _independence = round(clamp(
        _factors.economic_self_sufficiency * 0.45
        + _factors.military_confidence * 0.35
        + _politics.cohesion * 0.20,
        0,
        100
    ));
    var _obedience_cost = round(clamp(
        _factors.grievance_pressure * 0.40
        + _factors.obligation_strain * 0.30
        + (100 - _factors.institutional_loyalty) * 0.30,
        0,
        100
    ));
    var _secession_risk = round(clamp(
        _effective * 0.40
        + _politics.separatists * 0.30
        + _factors.grievance_pressure * 0.15
        - _factors.recognition * 0.20
        - _politics.cohesion * 0.10
        - _factors.institutional_loyalty * 0.05,
        0,
        100
    ));
    var _reform_risk = round(clamp(
        _effective * 0.35
        + _politics.reformists * 0.35
        + _factors.grievance_pressure * 0.15
        - _politics.cohesion * 0.15
        - _factors.recognition * 0.10,
        0,
        100
    ));
    var _autonomy = {
        declared: _chapter.autonomy.declared,
        effective_autonomy: _effective,
        secession_risk: _secession_risk,
        reform_risk: _reform_risk,
        obedience_cost: _obedience_cost,
        independence_capacity: _independence,
        factors: _factors,
        calculated_turn: _turn,
    };
    npc_autonomy_validate(_autonomy, $"NPC Chapter '{_chapter.actor_id}'.autonomy");
    return _autonomy;
}

/// @desc Recomputes and commits derived autonomy through a validated profile candidate.
/// @param {String} _actor_id The Chapter actor ID.
/// @returns {Struct} A detached copy of the updated autonomy state.
function npc_autonomy_calculate(_actor_id) {
    var _chapter = npc_chapter_registry_get(_actor_id);
    if (is_undefined(_chapter)) {
        throw $"[NPC Autonomy] Unknown NPC Chapter '{_actor_id}'";
    }
    npc_chapter_registry_assert_mutable(_actor_id, "Autonomy calculation");
    var _turn = political_runtime_turn();
    var _candidate = political_state_clone_plain(_chapter, "NPC Autonomy candidate");
    _candidate.autonomy = npc_autonomy_derive(_candidate, _turn);
    _candidate.updated_turn = _turn;
    npc_chapter_definition_validate(_candidate, $"NPC Chapter '{_actor_id}'");
    npc_chapter_registry_commit(_candidate);
    return npc_autonomy_get(_actor_id);
}

/// @desc Marks a Chapter as having declared autonomy and adjusts legal status when still Imperial.
/// @param {String} _actor_id The Chapter actor ID.
/// @returns {Bool}
function npc_autonomy_declare(_actor_id) {
    var _chapter = npc_chapter_registry_get(_actor_id);
    if (is_undefined(_chapter)) {
        throw $"[NPC Autonomy] Unknown NPC Chapter '{_actor_id}'";
    }
    npc_chapter_registry_assert_mutable(_actor_id, "Autonomy declaration");
    var _turn = political_runtime_turn();
    var _candidate = political_state_clone_plain(_chapter, "NPC Autonomy declaration candidate");
    _candidate.autonomy.declared = true;
    if (_candidate.legal_status == "imperial_subject" || _candidate.legal_status == "provisional_charter") {
        _candidate.legal_status = "autonomous_unrecognized";
        _candidate.legal_status_summary = "autonomous_unrecognized";
    }
    _candidate.autonomy = npc_autonomy_derive(_candidate, _turn);
    _candidate.updated_turn = _turn;
    npc_chapter_definition_validate(_candidate, $"NPC Chapter '{_actor_id}'");
    npc_chapter_registry_commit(_candidate);
    return true;
}

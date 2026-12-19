/// M2: aggregate internal politics for NPC Chapters.
/// The four percentages always sum to 100, and dominant_faction is derived.

/// @desc Returns the four aggregate internal politics groups in tie-break order.
/// @returns {Array<String>}
function npc_internal_politics_groups() {
    static _groups = [
        "loyalists",
        "reformists",
        "separatists",
        "uncommitted",
    ];
    return _groups;
}

/// @desc Returns the default internal politics record.
/// @returns {Struct}
function npc_internal_politics_default() {
    return {
        loyalists: 60,
        reformists: 25,
        separatists: 15,
        uncommitted: 0,
        cohesion: 80,
        dominant_faction: "loyalists",
        dominant_support: 60,
        last_updated_turn: political_runtime_turn(),
    };
}

/// @desc Reads a numeric group value from a payload with an optional alias.
/// @param {Struct} _data The source payload.
/// @param {Array<String>} _keys Accepted field names in precedence order.
/// @param {Real} _fallback Value used when no alias exists.
/// @param {String} _path Error context prefix.
/// @returns {Real}
function npc_internal_politics_read_number(_data, _keys, _fallback, _path) {
    for (var i = 0; i < array_length(_keys); i++) {
        if (struct_exists(_data, _keys[i])) {
            var _value = _data[$ _keys[i]];
            if (!is_real(_value)) {
                throw $"[NPC Politics] {_path}.{_keys[i]}: expected a real";
            }
            return _value;
        }
    }
    return _fallback;
}

/// @desc Computes the dominant group from normalized percentages.
/// @param {Struct} _politics The internal politics record.
/// @returns {String}
function npc_internal_politics_dominant_from(_politics) {
    var _groups = npc_internal_politics_groups();
    var _leader = _groups[0];
    var _best = _politics[$ _leader];
    for (var i = 1; i < array_length(_groups); i++) {
        var _group = _groups[i];
        if (_politics[$ _group] > _best) {
            _leader = _group;
            _best = _politics[$ _group];
        }
    }
    return _leader;
}

/// @desc Recomputes derived fields after percentages or cohesion change.
/// @param {Struct} _politics The normalized record to update in place.
/// @returns {Struct}
function npc_internal_politics_recompute(_politics) {
    var _total = _politics.loyalists + _politics.reformists + _politics.separatists + _politics.uncommitted;
    if (abs(_total - 100) > 0.01) {
        if (_total <= 0) {
            _politics.loyalists = 100;
            _politics.reformists = 0;
            _politics.separatists = 0;
            _politics.uncommitted = 0;
        } else {
            var _factor = 100 / _total;
            _politics.loyalists = round(_politics.loyalists * _factor);
            _politics.reformists = round(_politics.reformists * _factor);
            _politics.separatists = round(_politics.separatists * _factor);
            _politics.uncommitted = 100 - _politics.loyalists - _politics.reformists - _politics.separatists;
            if (_politics.uncommitted < 0) {
                _politics.separatists = max(0, _politics.separatists + _politics.uncommitted);
                _politics.uncommitted = 0;
            }
        }
    }
    var _dominant = npc_internal_politics_dominant_from(_politics);
    _politics.dominant_faction = _dominant;
    _politics.dominant_support = _politics[$ _dominant];
    return _politics;
}

/// @desc Normalizes a partial internal politics payload against optional existing state.
/// Missing percentage groups are preserved from existing state. When only the three
/// ideological groups are supplied, uncommitted absorbs the remaining percentage.
/// @param {Any|Undefined} _data Incoming internal politics fields.
/// @param {Struct|Undefined} _existing Existing normalized record.
/// @returns {Struct}
function npc_internal_politics_normalize(_data, _existing = undefined) {
    var _base = npc_internal_politics_default();
    if (!is_undefined(_existing)) {
        npc_internal_politics_validate(_existing, "NPC Politics existing");
        _base = _existing;
    }
    if (is_undefined(_data)) {
        return npc_internal_politics_recompute({
            loyalists: _base.loyalists,
            reformists: _base.reformists,
            separatists: _base.separatists,
            uncommitted: _base.uncommitted,
            cohesion: _base.cohesion,
            dominant_faction: _base.dominant_faction,
            dominant_support: _base.dominant_support,
            last_updated_turn: _base.last_updated_turn,
        });
    }
    if (!is_struct(_data)) {
        throw $"[NPC Politics] Normalize expected a struct, got {typeof(_data)}";
    }
    var _loyalists = npc_internal_politics_read_number(_data, ["loyalists", "loyalist"], _base.loyalists, "internal_politics");
    var _reformists = npc_internal_politics_read_number(_data, ["reformists", "reformist"], _base.reformists, "internal_politics");
    var _separatists = npc_internal_politics_read_number(_data, ["separatists", "separatist"], _base.separatists, "internal_politics");
    var _has_uncommitted = struct_exists(_data, "uncommitted") || struct_exists(_data, "unknown");
    var _uncommitted = npc_internal_politics_read_number(_data, ["uncommitted", "unknown"], _base.uncommitted, "internal_politics");
    var _has_three = struct_exists(_data, "loyalists") || struct_exists(_data, "loyalist")
        || struct_exists(_data, "reformists") || struct_exists(_data, "reformist")
        || struct_exists(_data, "separatists") || struct_exists(_data, "separatist");
    if (_has_three && !_has_uncommitted) {
        var _sum_three = _loyalists + _reformists + _separatists;
        _uncommitted = max(0, 100 - _sum_three);
    }
    var _values = [_loyalists, _reformists, _separatists, _uncommitted];
    for (var i = 0; i < array_length(_values); i++) {
        if (_values[i] < 0) {
            throw "[NPC Politics] Internal group percentages must be >= 0";
        }
    }
    var _cohesion = npc_internal_politics_read_number(_data, ["cohesion"], _base.cohesion, "internal_politics");
    if (_cohesion < 0 || _cohesion > 100) {
        throw $"[NPC Politics] internal_politics.cohesion: {_cohesion} is outside 0..100";
    }
    var _last_updated = _base.last_updated_turn;
    if (struct_exists(_data, "last_updated_turn")) {
        if (!is_real(_data.last_updated_turn)) {
            throw "[NPC Politics] internal_politics.last_updated_turn: expected a real";
        }
        _last_updated = _data.last_updated_turn;
    }
    var _politics = {
        loyalists: _loyalists,
        reformists: _reformists,
        separatists: _separatists,
        uncommitted: _uncommitted,
        cohesion: _cohesion,
        dominant_faction: _base.dominant_faction,
        dominant_support: _base.dominant_support,
        last_updated_turn: _last_updated,
    };
    return npc_internal_politics_recompute(_politics);
}

/// @desc Validates internal politics ranges, percentages, and dominant group.
/// @param {Struct} _politics The internal politics record.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function npc_internal_politics_validate(_politics, _context = "NPC Politics") {
    if (!is_struct(_politics)) {
        throw $"[NPC Politics] {_context}: expected a struct, got {typeof(_politics)}";
    }
    var _groups = npc_internal_politics_groups();
    var _total = 0;
    for (var i = 0; i < array_length(_groups); i++) {
        var _group = _groups[i];
        if (!struct_exists(_politics, _group) || !is_real(_politics[$ _group])) {
            throw $"[NPC Politics] {_context}.{_group}: expected a real";
        }
        var _value = _politics[$ _group];
        if (_value < 0 || _value > 100) {
            throw $"[NPC Politics] {_context}.{_group}: {_value} is outside 0..100";
        }
        _total += _value;
    }
    if (abs(_total - 100) > 0.01) {
        throw $"[NPC Politics] {_context}: percentages must sum to 100, got {_total}";
    }
    if (!struct_exists(_politics, "cohesion") || !is_real(_politics.cohesion)
        || _politics.cohesion < 0 || _politics.cohesion > 100) {
        throw $"[NPC Politics] {_context}.cohesion: expected a real in 0..100";
    }
    if (!struct_exists(_politics, "dominant_faction") || !is_string(_politics.dominant_faction)
        || !array_contains(_groups, _politics.dominant_faction)) {
        throw $"[NPC Politics] {_context}.dominant_faction: invalid group";
    }
    var _expected_dominant = npc_internal_politics_dominant_from(_politics);
    if (_politics.dominant_faction != _expected_dominant) {
        throw $"[NPC Politics] {_context}.dominant_faction: expected '{_expected_dominant}', got '{_politics.dominant_faction}'";
    }
    if (!struct_exists(_politics, "dominant_support") || !is_real(_politics.dominant_support)
        || _politics.dominant_support != _politics[$ _expected_dominant]) {
        throw $"[NPC Politics] {_context}.dominant_support: must equal dominant group support";
    }
    if (!struct_exists(_politics, "last_updated_turn") || !is_real(_politics.last_updated_turn)) {
        throw $"[NPC Politics] {_context}.last_updated_turn: expected a real";
    }
    return true;
}

/// @desc Returns the internal politics record for an NPC Chapter.
/// @param {String} _actor_id The Chapter actor ID.
/// @returns {Struct|Undefined}
function npc_internal_politics_get(_actor_id) {
    var _chapter = npc_chapter_registry_get(_actor_id);
    if (is_undefined(_chapter)) {
        return undefined;
    }
    return political_state_clone_plain(_chapter.internal_politics, "NPC Politics query");
}

/// @desc Updates internal politics for an NPC Chapter.
/// Supports either a field struct or flat group percentages in the order
/// loyalists, reformists, separatists, uncommitted, cohesion.
/// @param {String} _actor_id The Chapter actor ID.
/// @param {Struct|Real|Undefined} _data_or_loyalists The update payload or loyalist percentage.
/// @param {Real|Undefined} _reformists Reformist percentage for flat calls.
/// @param {Real|Undefined} _separatists Separatist percentage for flat calls.
/// @param {Real|Undefined} _uncommitted Uncommitted percentage for flat calls.
/// @param {Real|Undefined} _cohesion Cohesion value for flat calls.
/// @returns {Struct} The updated internal politics record.
function npc_internal_politics_update(_actor_id, _data_or_loyalists = undefined, _reformists = undefined, _separatists = undefined, _uncommitted = undefined, _cohesion = undefined) {
    var _chapter = npc_chapter_registry_get(_actor_id);
    if (is_undefined(_chapter)) {
        throw $"[NPC Politics] Unknown NPC Chapter '{_actor_id}'";
    }
    npc_chapter_registry_assert_mutable(_actor_id, "Internal politics update");
    var _payload = _data_or_loyalists;
    if (is_real(_data_or_loyalists)) {
        _payload = { loyalists: _data_or_loyalists };
        if (!is_undefined(_reformists)) {
            _payload.reformists = _reformists;
        }
        if (!is_undefined(_separatists)) {
            _payload.separatists = _separatists;
        }
        if (!is_undefined(_uncommitted)) {
            _payload.uncommitted = _uncommitted;
        }
        if (!is_undefined(_cohesion)) {
            _payload.cohesion = _cohesion;
        }
    }
    if (is_undefined(_payload)) {
        _payload = {};
    }
    if (!is_struct(_payload)) {
        throw $"[NPC Politics] Update expected a struct or numeric percentages, got {typeof(_payload)}";
    }
    var _turn = political_runtime_turn();
    var _candidate = political_state_clone_plain(_chapter, "NPC Politics update candidate");
    _candidate.internal_politics = npc_internal_politics_normalize(_payload, _candidate.internal_politics);
    _candidate.internal_politics.last_updated_turn = _turn;
    npc_internal_politics_validate(_candidate.internal_politics, $"NPC Chapter '{_actor_id}'.internal_politics");
    _candidate.autonomy = npc_autonomy_derive(_candidate, _turn);
    _candidate.updated_turn = _turn;
    npc_chapter_definition_validate(_candidate, $"NPC Chapter '{_actor_id}'");
    npc_chapter_registry_commit(_candidate);
    return npc_internal_politics_get(_actor_id);
}

/// @desc Applies one support shift to an internal politics candidate.
/// @param {Struct} _politics The normalized internal politics record to shift.
/// @param {String} _group Target group in npc_internal_politics_groups().
/// @param {Real} _delta Positive points added to the target group.
/// @returns {Struct} The shifted and recomputed record.
function npc_internal_politics_apply_shift(_politics, _group, _delta) {
    var _target = clamp(_politics[$ _group] + _delta, 0, 100);
    var _actual_delta = _target - _politics[$ _group];
    _politics[$ _group] = _target;
    var _others = [];
    var _groups = npc_internal_politics_groups();
    var _other_total = 0;
    for (var i = 0; i < array_length(_groups); i++) {
        if (_groups[i] == _group) {
            continue;
        }
        array_push(_others, _groups[i]);
        _other_total += _politics[$ _groups[i]];
    }
    if (_other_total > 0) {
        var _remaining = _other_total - _actual_delta;
        for (var i = 0; i < array_length(_others); i++) {
            var _other = _others[i];
            var _share = _politics[$ _other] / _other_total;
            _politics[$ _other] = round(_remaining * _share);
        }
        var _sum = _politics[$ _group];
        for (var i = 0; i < array_length(_others); i++) {
            _sum += _politics[$ _others[i]];
        }
        if (_sum != 100) {
            var _adjust_group = _others[array_length(_others) - 1];
            _politics[$ _adjust_group] = max(0, _politics[$ _adjust_group] + (100 - _sum));
        }
    }
    return npc_internal_politics_recompute(_politics);
}

/// @desc Shifts support toward one internal group by taking percentage points from others.
/// @param {String} _actor_id The Chapter actor ID.
/// @param {String} _group Target group in npc_internal_politics_groups().
/// @param {Real} _delta Positive points added to the target group.
/// @returns {Struct} The updated internal politics record.
function npc_internal_politics_shift(_actor_id, _group, _delta) {
    if (!is_string(_group) || !array_contains(npc_internal_politics_groups(), _group)) {
        throw $"[NPC Politics] Unknown internal group '{_group}'";
    }
    if (!is_real(_delta)) {
        throw "[NPC Politics] _delta must be a real";
    }
    var _chapter = npc_chapter_registry_get(_actor_id);
    if (is_undefined(_chapter)) {
        throw $"[NPC Politics] Unknown NPC Chapter '{_actor_id}'";
    }
    npc_chapter_registry_assert_mutable(_actor_id, "Internal politics shift");
    var _turn = political_runtime_turn();
    var _candidate = political_state_clone_plain(_chapter, "NPC Politics shift candidate");
    var _current = npc_internal_politics_normalize(undefined, _candidate.internal_politics);
    _candidate.internal_politics = npc_internal_politics_apply_shift(_current, _group, _delta);
    _candidate.internal_politics.last_updated_turn = _turn;
    npc_internal_politics_validate(_candidate.internal_politics, $"NPC Chapter '{_actor_id}'.internal_politics");
    _candidate.autonomy = npc_autonomy_derive(_candidate, _turn);
    _candidate.updated_turn = _turn;
    npc_chapter_definition_validate(_candidate, $"NPC Chapter '{_actor_id}'");
    npc_chapter_registry_commit(_candidate);
    return npc_internal_politics_get(_actor_id);
}

/// @desc Returns the derived dominant faction name for a Chapter.
/// @param {String} _actor_id The Chapter actor ID.
/// @returns {String}
function npc_internal_politics_dominant_faction(_actor_id) {
    var _politics = npc_internal_politics_get(_actor_id);
    if (is_undefined(_politics)) {
        throw $"[NPC Politics] Unknown NPC Chapter '{_actor_id}'";
    }
    return _politics.dominant_faction;
}

/// M2: read-only NPC Chapter queries.
/// Destroyed Chapter profiles remain queryable as tombstones.

/// @desc Compares two strings in ascending ordinal order.
/// @param {String} _a Left value.
/// @param {String} _b Right value.
/// @returns {Real}
function npc_query_compare_strings(_a, _b) {
    if (_a < _b) {
        return -1;
    }
    if (_a > _b) {
        return 1;
    }
    return 0;
}

/// @desc Returns all NPC Chapter actor IDs in deterministic order.
/// @param {Bool} _active_only When true, returns only active Chapters.
/// @returns {Array<String>}
function npc_chapter_query_list(_active_only = false) {
    var _chapters = npc_chapter_collection_read("npc_chapters");
    var _actor_ids = struct_get_names(_chapters);
    var _matches = [];
    for (var i = 0; i < array_length(_actor_ids); i++) {
        var _actor_id = _actor_ids[i];
        var _chapter = _chapters[$ _actor_id];
        if (_active_only && _chapter.status != POLITICAL_STATUS_ACTIVE) {
            continue;
        }
        array_push(_matches, _actor_id);
    }
    array_sort(_matches, npc_query_compare_strings);
    return _matches;
}

/// @desc Returns an NPC Chapter profile, including tombstones.
/// @param {String} _actor_id The Chapter actor ID.
/// @returns {Struct|Undefined}
function npc_chapter_query_get(_actor_id) {
    return npc_chapter_registry_get(_actor_id);
}

/// @desc Finds Chapter IDs matching every supported filter.
/// @param {Struct} _filter String fields plus declared_autonomy and minimum derived scores.
/// @returns {Array<String>}
function npc_chapter_query_find(_filter) {
    if (!is_struct(_filter)) {
        throw $"[NPC Query] Chapter filter must be a struct, got {typeof(_filter)}";
    }
    var _string_fields = ["status", "legal_status", "doctrine", "posture", "home_system_id", "dominant_faction", "progenitor"];
    var _number_fields = ["min_effective_autonomy", "min_secession_risk", "min_reform_risk", "min_cohesion"];
    var _bool_fields = ["declared_autonomy"];
    var _names = struct_get_names(_filter);
    for (var i = 0; i < array_length(_names); i++) {
        var _field = _names[i];
        if (!array_contains(_string_fields, _field) && !array_contains(_number_fields, _field) && !array_contains(_bool_fields, _field)) {
            throw $"[NPC Query] Unknown Chapter filter field '{_field}'";
        }
        if (array_contains(_string_fields, _field) && !is_string(_filter[$ _field])) {
            throw $"[NPC Query] Chapter filter '{_field}' must be a string";
        }
        if (array_contains(_number_fields, _field) && !is_real(_filter[$ _field])) {
            throw $"[NPC Query] Chapter filter '{_field}' must be a real";
        }
        if (array_contains(_bool_fields, _field) && !is_bool(_filter[$ _field])) {
            throw $"[NPC Query] Chapter filter '{_field}' must be a bool";
        }
    }
    var _actor_ids = npc_chapter_query_list();
    var _matches = [];
    for (var i = 0; i < array_length(_actor_ids); i++) {
        var _actor_id = _actor_ids[i];
        var _chapter = npc_chapter_registry_get(_actor_id);
        var _match = true;
        for (var f = 0; f < array_length(_names); f++) {
            var _field = _names[f];
            var _expected = _filter[$ _field];
            if (_field == "posture") {
                _match = _chapter.posture == _expected;
            } else if (_field == "dominant_faction") {
                _match = _chapter.internal_politics.dominant_faction == _expected;
            } else if (_field == "declared_autonomy") {
                _match = _chapter.autonomy.declared == _expected;
            } else if (_field == "min_effective_autonomy") {
                _match = _chapter.autonomy.effective_autonomy >= _expected;
            } else if (_field == "min_secession_risk") {
                _match = _chapter.autonomy.secession_risk >= _expected;
            } else if (_field == "min_reform_risk") {
                _match = _chapter.autonomy.reform_risk >= _expected;
            } else if (_field == "min_cohesion") {
                _match = _chapter.internal_politics.cohesion >= _expected;
            } else {
                _match = _chapter[$ _field] == _expected;
            }
            if (!_match) {
                break;
            }
        }
        if (_match) {
            array_push(_matches, _actor_id);
        }
    }
    return _matches;
}

/// @desc Alias for npc_chapter_query_list().
/// @param {Bool} _active_only When true, returns only active Chapters.
/// @returns {Array<String>}
function npc_chapter_list(_active_only = false) {
    return npc_chapter_query_list(_active_only);
}

/// @desc Alias for npc_chapter_query_find().
/// @param {Struct} _filter The Chapter query filter.
/// @returns {Array<String>}
function npc_chapter_find(_filter) {
    return npc_chapter_query_find(_filter);
}

/// @desc Builds a read-only plain-data summary of an NPC Chapter.
/// @param {String} _actor_id The Chapter actor ID.
/// @returns {Struct|Undefined}
function npc_chapter_query_summary(_actor_id) {
    var _chapter = npc_chapter_registry_get(_actor_id);
    if (is_undefined(_chapter)) {
        return undefined;
    }
    return {
        actor_id: _chapter.actor_id,
        display_name: _chapter.display_name,
        status: _chapter.status,
        doctrine: _chapter.doctrine,
        posture: _chapter.posture,
        legal_status: _chapter.legal_status,
        home_system_id: _chapter.home_system_id,
        dominant_faction: _chapter.internal_politics.dominant_faction,
        cohesion: _chapter.internal_politics.cohesion,
        effective_autonomy: _chapter.autonomy.effective_autonomy,
        declared_autonomy: _chapter.autonomy.declared,
        secession_risk: _chapter.autonomy.secession_risk,
        reform_risk: _chapter.autonomy.reform_risk,
        leader_id: _chapter.leader.leader_id,
        leader_name: _chapter.leader.name,
        goal_count: array_length(_chapter.goal_ids),
        grievance_count: array_length(_chapter.grievance_ids),
        fleet_order_count: array_length(_chapter.fleet_order_ids),
        updated_turn: _chapter.updated_turn,
    };
}

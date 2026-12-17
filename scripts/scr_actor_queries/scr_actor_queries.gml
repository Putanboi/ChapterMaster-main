/// M1-B: read-only actor queries. Tombstones stay queryable so relation, fact, and
/// ownership references resolve; restrict status in the filter when live actors are needed.

/// @desc Returns an actor by ID, including destroyed tombstones.
/// @param {String} _actor_id The actor ID.
/// @returns {Struct|Undefined}
function actor_registry_get(_actor_id) {
    var _actors = political_state_get().actors;
    for (var i = 0; i < array_length(_actors); i++) {
        if (_actors[i].actor_id == _actor_id) {
            return _actors[i];
        }
    }
    return undefined;
}

/// @desc Returns true when the registry holds the ID, including tombstoned actors.
/// @param {String} _actor_id The actor ID.
/// @returns {Bool}
function actor_registry_exists(_actor_id) {
    return !is_undefined(actor_registry_get(_actor_id));
}

/// @desc Returns a directed relation, or undefined when the pair has no relation.
/// @param {String} _from_actor_id The source actor ID.
/// @param {String} _to_actor_id The target actor ID.
/// @returns {Struct|Undefined}
function actor_registry_get_relation(_from_actor_id, _to_actor_id) {
    var _relations = political_state_get().relations;
    for (var i = 0; i < array_length(_relations); i++) {
        var _relation = _relations[i];
        if (_relation.from_actor_id == _from_actor_id && _relation.to_actor_id == _to_actor_id) {
            return _relation;
        }
    }
    return undefined;
}

/// @desc Returns the opinion dimension of a directed relation, or 0 when absent.
/// @param {String} _from_actor_id The source actor ID.
/// @param {String} _to_actor_id The target actor ID.
/// @returns {Real}
function actor_registry_get_relation_opinion(_from_actor_id, _to_actor_id) {
    var _relation = actor_registry_get_relation(_from_actor_id, _to_actor_id);
    if (is_undefined(_relation)) {
        return 0;
    }
    return _relation.dimensions.opinion;
}

/// @desc Returns the IDs of actors matching every filter field, ordered by actor_id.
/// @param {Struct} _filter Supported keys: actor_id, actor_type, faction_ref, status,
/// home_system_id, display_name, tags.
/// @returns {Array<String>}
function actor_registry_find(_filter) {
    actor_query_validate_filter(_filter);

    var _actors = political_state_get().actors;
    var _matches = [];
    for (var i = 0; i < array_length(_actors); i++) {
        if (actor_query_matches(_actors[i], _filter)) {
            array_push(_matches, _actors[i].actor_id);
        }
    }
    array_sort(_matches, actor_registry_compare_ids);
    return _matches;
}

/// @desc Returns the IDs of every actor of one type, ordered by actor_id.
/// @param {String} _actor_type A valid actor type.
/// @returns {Array<String>}
function actor_registry_get_by_type(_actor_type) {
    return actor_registry_find({ actor_type: _actor_type });
}

/// @desc Returns the IDs of every actor whose legacy faction reference matches.
/// @param {Real} _faction_ref An eFACTION value.
/// @returns {Array<String>}
function actor_registry_get_by_faction(_faction_ref) {
    return actor_registry_find({ faction_ref: _faction_ref });
}

/// @desc Returns the filter keys accepted by actor_registry_find().
/// @returns {Array<String>}
function actor_query_fields() {
    static _fields = [
        "actor_id",
        "actor_type",
        "faction_ref",
        "status",
        "home_system_id",
        "display_name",
        "tags",
    ];
    return _fields;
}

/// @desc Validates filter keys and values so typos fail loudly instead of matching nothing.
/// @param {Struct} _filter The query filter.
/// @returns {Bool}
function actor_query_validate_filter(_filter) {
    if (!is_struct(_filter)) {
        throw $"[Actor] Query filter must be a struct, got {typeof(_filter)}";
    }

    var _names = struct_get_names(_filter);
    for (var i = 0; i < array_length(_names); i++) {
        var _field = _names[i];
        var _value = _filter[$ _field];
        switch (_field) {
            case "actor_id":
            case "display_name":
            case "home_system_id":
                if (!is_string(_value)) {
                    throw $"[Actor] Query filter '{_field}' must be a string";
                }
                break;
            case "actor_type":
                if (!actor_definition_type_is_valid(_value)) {
                    throw $"[Actor] Query filter actor_type '{_value}' is not a supported type";
                }
                break;
            case "status":
                if (!array_contains(political_actor_statuses(), _value)) {
                    throw $"[Actor] Query filter status '{_value}' is not a lifecycle state";
                }
                break;
            case "faction_ref":
                if (!is_numeric(_value) || _value < 0 || _value >= eFACTION._COUNT) {
                    throw $"[Actor] Query filter faction_ref '{_value}' is outside eFACTION range";
                }
                break;
            case "tags":
                if (!is_array(_value)) {
                    throw "[Actor] Query filter tags must be an array of strings";
                }
                for (var t = 0; t < array_length(_value); t++) {
                    if (!is_string(_value[t])) {
                        throw $"[Actor] Query filter tags[{t}] must be a string";
                    }
                }
                break;
            default:
                throw $"[Actor] Unknown query filter '{_field}'";
        }
    }
    return true;
}

/// @desc Returns true when an actor satisfies every field of a validated filter.
/// A tags filter requires all listed tags to be present.
/// @param {Struct} _actor The actor to test.
/// @param {Struct} _filter A filter already accepted by actor_query_validate_filter().
/// @returns {Bool}
function actor_query_matches(_actor, _filter) {
    var _names = struct_get_names(_filter);
    for (var i = 0; i < array_length(_names); i++) {
        var _field = _names[i];
        if (_field == "tags") {
            var _tags = _filter.tags;
            for (var t = 0; t < array_length(_tags); t++) {
                if (!array_contains(_actor.tags, _tags[t])) {
                    return false;
                }
            }
            continue;
        }
        if (_actor[$ _field] != _filter[$ _field]) {
            return false;
        }
    }
    return true;
}

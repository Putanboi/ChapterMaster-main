/// M1-A: political state schema, versioning, and structural validation.
/// The runtime state is plain data so it can be serialized without reflection.

#macro POLITICAL_SCHEMA_VERSION 1
#macro POLITICAL_SECTION_KEY "Political"
#macro POLITICAL_SCHEMA_VERSION_KEY "schema_version"
#macro POLITICAL_LEGACY_VERSION_KEY "political_schema_version"
#macro POLITICAL_PLAYER_ACTOR_ID "player_chapter"
#macro POLITICAL_COMPAT_ACTOR_PREFIX "compat_"

#macro POLITICAL_STATUS_ACTIVE "active"
#macro POLITICAL_STATUS_INACTIVE "inactive"
#macro POLITICAL_STATUS_DESTROYED "destroyed"
#macro POLITICAL_STATUS_SUCCEEDED "succeeded"

#macro POLITICAL_STANCE_FRIENDLY "friendly"
#macro POLITICAL_STANCE_NEUTRAL "neutral"
#macro POLITICAL_STANCE_STRAINED "strained"
#macro POLITICAL_STANCE_HOSTILE "hostile"

#macro POLITICAL_MIGRATION_MIGRABLE "MIGRABLE"
#macro POLITICAL_MIGRATION_TRANSFORMED "TRANSFORMADO"
#macro POLITICAL_MIGRATION_UNSUPPORTED "NO_SOPORTADO"
#macro POLITICAL_MIGRATION_EMPTY "EMPTY"

/// @desc Returns the seven directed relation dimensions in canonical order.
/// @returns {Array<String>}
function political_relation_dimensions() {
    static _dimensions = [
        "opinion",
        "trust",
        "fear",
        "respect",
        "affinity",
        "hostility",
        "tension",
    ];
    return _dimensions;
}

/// @desc Returns the valid actor lifecycle states.
/// @returns {Array<String>}
function political_actor_statuses() {
    static _statuses = [
        POLITICAL_STATUS_ACTIVE,
        POLITICAL_STATUS_INACTIVE,
        POLITICAL_STATUS_DESTROYED,
        POLITICAL_STATUS_SUCCEEDED,
    ];
    return _statuses;
}

/// @desc Returns true when any optional M2 collection is present.
/// This M1-local probe keeps M1-only initialization independent of M2 script lookup.
/// @param {Struct} _state The political state or payload.
/// @returns {Bool}
function political_state_has_npc_data(_state) {
    var _fields = ["npc_chapters", "npc_goals", "npc_grievances", "npc_fleet_orders", "npc_offscreen_log"];
    for (var i = 0; i < array_length(_fields); i++) {
        if (struct_exists(_state, _fields[i])) {
            return true;
        }
    }
    return false;
}

/// @desc Returns the valid fact scopes.
/// @returns {Array<String>}
function political_fact_scopes() {
    static _scopes = [
        "global",
        "actor",
        "relation",
        "location",
        "conflict",
        "front",
        "campaign",
    ];
    return _scopes;
}

/// @desc Returns the valid derived relation stances.
/// @returns {Array<String>}
function political_relation_stances() {
    static _stances = [
        POLITICAL_STANCE_FRIENDLY,
        POLITICAL_STANCE_NEUTRAL,
        POLITICAL_STANCE_STRAINED,
        POLITICAL_STANCE_HOSTILE,
    ];
    return _stances;
}

/// @desc Creates an empty political state at the current schema version.
/// @param {Real} _turn The turn number stored as the state timestamp.
/// @returns {Struct}
function political_state_create_empty(_turn = 0) {
    return {
        schema_version: POLITICAL_SCHEMA_VERSION,
        saved_at_turn: _turn,
        migration_history: [],
        actors: [],
        relations: [],
        facts: [],
        knowledge: [],
        ownership: {},
    };
}

/// @desc Returns the current turn from global or controller.
/// @returns {Real}
function political_runtime_turn() {
    if (variable_global_exists("turn")) {
        return global.turn;
    }
    if (instance_exists(obj_controller)) {
        return obj_controller.turn;
    }
    return 0;
}

/// @desc Returns a zeroed relation dimensions struct.
/// @returns {Struct}
function political_relation_default_dimensions() {
    var _dimensions = {};
    var _names = political_relation_dimensions();
    for (var i = 0; i < array_length(_names); i++) {
        _dimensions[$ _names[i]] = 0;
    }
    return _dimensions;
}

/// @desc Returns a zeroed relation confidence struct.
/// @returns {Struct}
function political_relation_default_confidence() {
    var _confidence = {};
    var _names = political_relation_dimensions();
    for (var i = 0; i < array_length(_names); i++) {
        _confidence[$ _names[i]] = 0;
    }
    return _confidence;
}

/// @desc Reads the schema version from either the canonical or legacy key.
/// @param {Struct|Undefined} _state The political state.
/// @returns {Real}
function political_state_get_version(_state) {
    if (is_undefined(_state)) {
        return 0;
    }
    if (!is_struct(_state)) {
        throw $"[Political] Expected a state struct, got {typeof(_state)}";
    }
    if (struct_exists(_state, POLITICAL_SCHEMA_VERSION_KEY)) {
        var _version = _state[$ POLITICAL_SCHEMA_VERSION_KEY];
        if (!is_real(_version)) {
            throw $"[Political] schema_version must be a real, got {typeof(_version)}";
        }
        return _version;
    }
    if (struct_exists(_state, POLITICAL_LEGACY_VERSION_KEY)) {
        var _legacy_version = _state[$ POLITICAL_LEGACY_VERSION_KEY];
        if (!is_real(_legacy_version)) {
            throw $"[Political] political_schema_version must be a real, got {typeof(_legacy_version)}";
        }
        return _legacy_version;
    }
    return 0;
}

/// @desc Returns the initialized global political state, creating it if needed.
/// @param {Real|Undefined} _turn Optional turn for a newly created state.
/// @returns {Struct}
function political_state_ensure(_turn = undefined) {
    if (!variable_global_exists("political_state")) {
        if (is_undefined(_turn)) {
            _turn = political_runtime_turn();
        }
        global.political_state = political_state_create_empty(_turn);
    }
    return global.political_state;
}

/// @desc Returns the initialized global political state and fails loudly if missing.
/// @returns {Struct}
function political_state_get() {
    if (!variable_global_exists("political_state")) {
        throw "[Political] State has not been initialized";
    }
    return global.political_state;
}

/// @desc Replaces the global political state with a fresh empty state.
/// @param {Real} _turn The turn number stored as the state timestamp.
/// @returns {Struct}
function political_state_reset(_turn = 0) {
    global.political_state = political_state_create_empty(_turn);
    return global.political_state;
}

/// @desc Finds an actor index by stable ID.
/// @param {Struct} _state The political state.
/// @param {String} _actor_id The actor ID to find.
/// @returns {Real} Index, or -1 when absent.
function political_state_find_actor_index(_state, _actor_id) {
    var _actors = _state.actors;
    for (var i = 0; i < array_length(_actors); i++) {
        if (_actors[i].actor_id == _actor_id) {
            return i;
        }
    }
    return -1;
}

/// @desc Finds an actor by stable ID.
/// @param {Struct} _state The political state.
/// @param {String} _actor_id The actor ID to find.
/// @returns {Struct|Undefined}
function political_state_get_actor(_state, _actor_id) {
    var _index = political_state_find_actor_index(_state, _actor_id);
    if (_index < 0) {
        return undefined;
    }
    return _state.actors[_index];
}

/// @desc Validates the current schema shape, uniqueness constraints, and plain-data contract.
/// @param {Struct} _state The political state.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function political_state_validate(_state, _context = "Political state") {
    political_state_validate_root(_state, _context);
    political_state_assert_plain_data(_state, _context);
    return true;
}

/// @desc Validates top-level fields and delegates collection validation.
/// @param {Struct} _state The political state.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function political_state_validate_root(_state, _context) {
    if (!is_struct(_state)) {
        throw $"[Political] {_context}: expected a struct, got {typeof(_state)}";
    }

    var _required = [
        POLITICAL_SCHEMA_VERSION_KEY,
        "saved_at_turn",
        "migration_history",
        "actors",
        "relations",
        "facts",
        "knowledge",
        "ownership",
    ];
    for (var i = 0; i < array_length(_required); i++) {
        if (!struct_exists(_state, _required[i])) {
            throw $"[Political] {_context}: missing required field '{_required[i]}'";
        }
    }

    var _version = political_state_get_version(_state);
    if (_version != POLITICAL_SCHEMA_VERSION) {
        throw "[Political] " + _context + ": unsupported schema version " + string(_version) + " (expected " + string(POLITICAL_SCHEMA_VERSION) + ")";
    }
    if (!is_real(_state.saved_at_turn)) {
        throw $"[Political] {_context}: saved_at_turn must be a real";
    }
    if (!is_array(_state.migration_history)) {
        throw $"[Political] {_context}: migration_history must be an array";
    }
    if (!is_array(_state.actors)) {
        throw $"[Political] {_context}: actors must be an array";
    }
    if (!is_array(_state.relations)) {
        throw $"[Political] {_context}: relations must be an array";
    }
    if (!is_array(_state.facts)) {
        throw $"[Political] {_context}: facts must be an array";
    }
    if (!is_array(_state.knowledge)) {
        throw $"[Political] {_context}: knowledge must be an array";
    }
    if (!is_struct(_state.ownership)) {
        throw $"[Political] {_context}: ownership must be a struct";
    }

    political_state_validate_migration_history(_state.migration_history, _context);
    political_state_validate_actors(_state.actors, _context);
    political_state_validate_relations(_state.relations, _context);
    political_state_validate_facts(_state.facts, _context);
    political_state_validate_knowledge(_state.knowledge, _context);
    political_state_validate_ownership(_state.ownership, _context);
    if (political_state_has_npc_data(_state)) {
        npc_state_validate_collections(_state, _context);
    }
    return true;
}

/// @desc Validates migration history entries.
/// @param {Array<Struct>} _history The migration history.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function political_state_validate_migration_history(_history, _context) {
    for (var i = 0; i < array_length(_history); i++) {
        var _entry = _history[i];
        var _path = $"{_context}.migration_history[{i}]";
        if (!is_struct(_entry)) {
            throw $"[Political] {_path}: expected a struct";
        }
        if (!struct_exists(_entry, "from_version") || !is_real(_entry.from_version)) {
            throw $"[Political] {_path}: from_version must be a real";
        }
        if (!struct_exists(_entry, "to_version") || !is_real(_entry.to_version)) {
            throw $"[Political] {_path}: to_version must be a real";
        }
        if (!struct_exists(_entry, "classification") || !is_string(_entry.classification) || _entry.classification == "") {
            throw $"[Political] {_path}: classification must be a non-empty string";
        }
        if (!struct_exists(_entry, "source") || !is_string(_entry.source) || _entry.source == "") {
            throw $"[Political] {_path}: source must be a non-empty string";
        }
        if (!struct_exists(_entry, "turn") || !is_real(_entry.turn)) {
            throw $"[Political] {_path}: turn must be a real";
        }
        if (!struct_exists(_entry, "notes") || !is_array(_entry.notes)) {
            throw $"[Political] {_path}: notes must be an array";
        }
        for (var n = 0; n < array_length(_entry.notes); n++) {
            if (!is_string(_entry.notes[n])) {
                throw $"[Political] {_path}.notes[{n}]: expected a string";
            }
        }
    }
    return true;
}

/// @desc Validates actor records and unique actor IDs.
/// @param {Array<Struct>} _actors The actor array.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function political_state_validate_actors(_actors, _context) {
    var _seen_ids = {};
    for (var i = 0; i < array_length(_actors); i++) {
        var _actor = _actors[i];
        var _path = $"{_context}.actors[{i}]";
        if (!is_struct(_actor)) {
            throw $"[Political] {_path}: expected a struct";
        }
        if (!struct_exists(_actor, "actor_id") || !is_string(_actor.actor_id) || _actor.actor_id == "") {
            throw $"[Political] {_path}: actor_id must be a non-empty string";
        }
        if (struct_exists(_seen_ids, _actor.actor_id)) {
            throw $"[Political] {_path}: duplicate actor_id '{_actor.actor_id}'";
        }
        _seen_ids[$ _actor.actor_id] = true;

        if (!struct_exists(_actor, "actor_type") || !is_string(_actor.actor_type) || _actor.actor_type == "") {
            throw $"[Political] {_path}: actor_type must be a non-empty string";
        }
        // Enum constants are int64 in GML and come back as reals after a JSON round-trip.
        if (!struct_exists(_actor, "faction_ref") || !is_numeric(_actor.faction_ref)) {
            throw $"[Political] {_path}: faction_ref must be numeric";
        }
        if (_actor.faction_ref < 0 || _actor.faction_ref >= eFACTION._COUNT) {
            throw $"[Political] {_path}: faction_ref {_actor.faction_ref} is outside eFACTION range";
        }
        if (!struct_exists(_actor, "display_name") || !is_string(_actor.display_name) || _actor.display_name == "") {
            throw $"[Political] {_path}: display_name must be a non-empty string";
        }
        if (!struct_exists(_actor, "status") || !is_string(_actor.status) || !array_contains(political_actor_statuses(), _actor.status)) {
            throw $"[Political] {_path}: invalid status '{_actor.status}'";
        }
        if (!struct_exists(_actor, "home_system_id") || !is_string(_actor.home_system_id)) {
            throw $"[Political] {_path}: home_system_id must be a string";
        }
        political_state_validate_string_array(_actor, "relations", _path);
        political_state_validate_string_array(_actor, "memory_fact_ids", _path);
        political_state_validate_string_array(_actor, "goals", _path);
        political_state_validate_string_array(_actor, "tags", _path);

        if (!struct_exists(_actor, "capabilities") || !is_struct(_actor.capabilities)) {
            throw $"[Political] {_path}: capabilities must be a struct";
        }
        var _capability_names = struct_get_names(_actor.capabilities);
        for (var c = 0; c < array_length(_capability_names); c++) {
            if (!is_real(_actor.capabilities[$ _capability_names[c]])) {
                throw $"[Political] {_path}.capabilities.{_capability_names[c]}: expected a real";
            }
        }
        if (struct_exists(_actor, "economy") && !is_struct(_actor.economy)) {
            throw $"[Political] {_path}: economy must be a struct when present";
        }
        if (struct_exists(_actor, "destroyed_turn") && !is_real(_actor.destroyed_turn)) {
            throw $"[Political] {_path}: destroyed_turn must be a real when present";
        }
    }
    return true;
}

/// @desc Validates that a struct field is an array of strings.
/// @param {Struct} _struct The containing struct.
/// @param {String} _field The field name.
/// @param {String} _path Error context prefix.
/// @returns {Bool}
function political_state_validate_string_array(_struct, _field, _path) {
    if (!struct_exists(_struct, _field) || !is_array(_struct[$ _field])) {
        throw $"[Political] {_path}.{_field}: expected an array of strings";
    }
    var _values = _struct[$ _field];
    for (var i = 0; i < array_length(_values); i++) {
        if (!is_string(_values[i])) {
            throw $"[Political] {_path}.{_field}[{i}]: expected a string";
        }
    }
    return true;
}

/// @desc Validates relation records, dimensions, confidence, and unique directed pairs.
/// @param {Array<Struct>} _relations The relation array.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function political_state_validate_relations(_relations, _context) {
    var _dimension_names = political_relation_dimensions();
    var _seen_pairs = {};
    for (var i = 0; i < array_length(_relations); i++) {
        var _relation = _relations[i];
        var _path = $"{_context}.relations[{i}]";
        if (!is_struct(_relation)) {
            throw $"[Political] {_path}: expected a struct";
        }
        if (!struct_exists(_relation, "from_actor_id") || !is_string(_relation.from_actor_id) || _relation.from_actor_id == "") {
            throw $"[Political] {_path}: from_actor_id must be a non-empty string";
        }
        if (!struct_exists(_relation, "to_actor_id") || !is_string(_relation.to_actor_id) || _relation.to_actor_id == "") {
            throw $"[Political] {_path}: to_actor_id must be a non-empty string";
        }
        var _pair_key = _relation.from_actor_id + "|" + _relation.to_actor_id;
        if (struct_exists(_seen_pairs, _pair_key)) {
            throw $"[Political] {_path}: duplicate directed relation '{_pair_key}'";
        }
        _seen_pairs[$ _pair_key] = true;

        if (!struct_exists(_relation, "dimensions") || !is_struct(_relation.dimensions)) {
            throw $"[Political] {_path}: dimensions must be a struct";
        }
        if (!struct_exists(_relation, "confidence") || !is_struct(_relation.confidence)) {
            throw $"[Political] {_path}: confidence must be a struct";
        }
        for (var d = 0; d < array_length(_dimension_names); d++) {
            var _dimension = _dimension_names[d];
            if (!struct_exists(_relation.dimensions, _dimension) || !is_real(_relation.dimensions[$ _dimension])) {
                throw $"[Political] {_path}.dimensions.{_dimension}: expected a real";
            }
            if (!struct_exists(_relation.confidence, _dimension) || !is_real(_relation.confidence[$ _dimension])) {
                throw $"[Political] {_path}.confidence.{_dimension}: expected a real";
            }
            var _confidence = _relation.confidence[$ _dimension];
            if (_confidence < 0 || _confidence > 100) {
                throw $"[Political] {_path}.confidence.{_dimension}: {_confidence} is outside 0..100";
            }
        }
        if (!struct_exists(_relation, "stance") || !is_string(_relation.stance) || !array_contains(political_relation_stances(), _relation.stance)) {
            throw $"[Political] {_path}: invalid stance '{_relation.stance}'";
        }
        if (struct_exists(_relation, "legal_status")
            && (!is_string(_relation.legal_status) || !array_contains(relation_legal_statuses(), _relation.legal_status))) {
            throw $"[Political] {_path}: invalid legal_status '{_relation.legal_status}'";
        }
        political_state_validate_string_array(_relation, "treaty_ids", _path);
        political_state_validate_string_array(_relation, "grievance_ids", _path);
        if (!struct_exists(_relation, "last_interaction_turn") || !is_real(_relation.last_interaction_turn)) {
            throw $"[Political] {_path}: last_interaction_turn must be a real";
        }
    }
    return true;
}

/// @desc Validates fact records and unique fact IDs.
/// @param {Array<Struct>} _facts The fact array.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function political_state_validate_facts(_facts, _context) {
    var _seen_ids = {};
    for (var i = 0; i < array_length(_facts); i++) {
        var _fact = _facts[i];
        var _path = $"{_context}.facts[{i}]";
        if (!is_struct(_fact)) {
            throw $"[Political] {_path}: expected a struct";
        }
        if (!struct_exists(_fact, "fact_id") || !is_string(_fact.fact_id) || _fact.fact_id == "") {
            throw $"[Political] {_path}: fact_id must be a non-empty string";
        }
        if (struct_exists(_seen_ids, _fact.fact_id)) {
            throw $"[Political] {_path}: duplicate fact_id '{_fact.fact_id}'";
        }
        _seen_ids[$ _fact.fact_id] = true;

        if (!struct_exists(_fact, "scope") || !is_string(_fact.scope) || !array_contains(political_fact_scopes(), _fact.scope)) {
            throw $"[Political] {_path}: invalid scope '{_fact.scope}'";
        }
        if (!struct_exists(_fact, "subject_id") || !is_string(_fact.subject_id)) {
            throw $"[Political] {_path}: subject_id must be a string";
        }
        if (!struct_exists(_fact, "confirmed") || !is_bool(_fact.confirmed)) {
            throw $"[Political] {_path}: confirmed must be a bool";
        }
        if (!struct_exists(_fact, "content") || !is_struct(_fact.content)) {
            throw $"[Political] {_path}: content must be a struct";
        }
        if (!struct_exists(_fact, "source_turn") || !is_real(_fact.source_turn)) {
            throw $"[Political] {_path}: source_turn must be a real";
        }
        if (!struct_exists(_fact, "source_actor") || !is_string(_fact.source_actor)) {
            throw $"[Political] {_path}: source_actor must be a string";
        }
    }
    return true;
}

/// @desc Validates knowledge records and unique observer/fact pairs.
/// @param {Array<Struct>} _knowledge The knowledge array.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function political_state_validate_knowledge(_knowledge, _context) {
    var _seen_pairs = {};
    for (var i = 0; i < array_length(_knowledge); i++) {
        var _entry = _knowledge[i];
        var _path = $"{_context}.knowledge[{i}]";
        if (!is_struct(_entry)) {
            throw $"[Political] {_path}: expected a struct";
        }
        if (!struct_exists(_entry, "observer_id") || !is_string(_entry.observer_id) || _entry.observer_id == "") {
            throw $"[Political] {_path}: observer_id must be a non-empty string";
        }
        if (!struct_exists(_entry, "fact_id") || !is_string(_entry.fact_id) || _entry.fact_id == "") {
            throw $"[Political] {_path}: fact_id must be a non-empty string";
        }
        var _pair_key = _entry.observer_id + "|" + _entry.fact_id;
        if (struct_exists(_seen_pairs, _pair_key)) {
            throw $"[Political] {_path}: duplicate knowledge entry '{_pair_key}'";
        }
        _seen_pairs[$ _pair_key] = true;

        if (!struct_exists(_entry, "confidence") || !is_real(_entry.confidence)) {
            throw $"[Political] {_path}: confidence must be a real";
        }
        if (_entry.confidence < 0 || _entry.confidence > 100) {
            throw $"[Political] {_path}: confidence {_entry.confidence} is outside 0..100";
        }
        if (!struct_exists(_entry, "interpretation") || !is_string(_entry.interpretation)) {
            throw $"[Political] {_path}: interpretation must be a string";
        }
        if (!struct_exists(_entry, "last_updated") || !is_real(_entry.last_updated)) {
            throw $"[Political] {_path}: last_updated must be a real";
        }
    }
    return true;
}

/// @desc Validates ownership records structurally, without cross-reference checks.
/// @param {Struct} _ownership Ownership keyed by durable system ID.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function political_state_validate_ownership(_ownership, _context) {
    var _system_ids = struct_get_names(_ownership);
    for (var i = 0; i < array_length(_system_ids); i++) {
        var _system_id = _system_ids[i];
        var _entry = _ownership[$ _system_id];
        var _path = $"{_context}.ownership.{_system_id}";
        if (!is_struct(_entry)) {
            throw $"[Political] {_path}: expected a struct";
        }
        if (!struct_exists(_entry, "system_id") || !is_string(_entry.system_id) || _entry.system_id != _system_id) {
            throw $"[Political] {_path}: system_id must match the ownership key";
        }
        political_state_validate_owner_id(_entry, "system_owner_actor_id", _path);
        political_state_validate_planet_owner_map(_entry, "planet_owner_actor_id", _path);
        political_state_validate_planet_owner_map(_entry, "planet_controller_actor_id", _path);
        political_state_validate_planet_owner_map(_entry, "planet_occupant_actor_id", _path);
        political_state_validate_string_array(_entry, "recognized_by", _path);
        if (!struct_exists(_entry, "contested") || !is_bool(_entry.contested)) {
            throw $"[Political] {_path}: contested must be a bool";
        }
        if (!struct_exists(_entry, "last_transfer_turn") || !is_real(_entry.last_transfer_turn)) {
            throw $"[Political] {_path}: last_transfer_turn must be a real";
        }
    }
    return true;
}

/// @desc Validates an optional actor ID field.
/// @param {Struct} _entry The containing struct.
/// @param {String} _field The field name.
/// @param {String} _path Error context prefix.
/// @returns {Bool}
function political_state_validate_owner_id(_entry, _field, _path) {
    if (!struct_exists(_entry, _field) || !is_string(_entry[$ _field])) {
        throw $"[Political] {_path}.{_field}: expected an actor ID string";
    }
    return true;
}

/// @desc Validates a planet-to-actor map.
/// @param {Struct} _entry The containing struct.
/// @param {String} _field The field name.
/// @param {String} _path Error context prefix.
/// @returns {Bool}
function political_state_validate_planet_owner_map(_entry, _field, _path) {
    if (!struct_exists(_entry, _field) || !is_struct(_entry[$ _field])) {
        throw $"[Political] {_path}.{_field}: expected a struct keyed by planet";
    }
    var _planet_map = _entry[$ _field];
    var _planet_keys = struct_get_names(_planet_map);
    for (var i = 0; i < array_length(_planet_keys); i++) {
        var _planet_key = _planet_keys[i];
        if (_planet_key == "") {
            throw $"[Political] {_path}.{_field}: planet key must not be empty";
        }
        if (!is_string(_planet_map[$ _planet_key])) {
            throw $"[Political] {_path}.{_field}.{_planet_key}: expected an actor ID string";
        }
    }
    return true;
}

/// @desc Recursively rejects methods, instances, undefined, and other non-plain values.
/// @param {Any} _value The value to inspect.
/// @param {String} _path Error context prefix.
/// @returns {Bool}
function political_state_assert_plain_data(_value, _path) {
    if (is_undefined(_value)) {
        throw $"[Political] {_path}: undefined is not valid plain data";
    }
    if (is_numeric(_value) || is_string(_value)) {
        return true;
    }
    if (is_array(_value)) {
        for (var i = 0; i < array_length(_value); i++) {
            political_state_assert_plain_data(_value[i], $"{_path}[{i}]");
        }
        return true;
    }
    if (is_struct(_value)) {
        if (struct_exists(_value, "object_index")) {
            throw $"[Political] {_path}: instances cannot be serialized";
        }
        var _names = struct_get_names(_value);
        for (var n = 0; n < array_length(_names); n++) {
            political_state_assert_plain_data(_value[$ _names[n]], $"{_path}.{_names[n]}");
        }
        return true;
    }
    throw $"[Political] {_path}: non-plain data of type {typeof(_value)} cannot be serialized";
}

/// @desc Deep-clones only plain data. Throws on methods, instances, and undefined.
/// @param {Any} _value The value to clone.
/// @param {String} _path Error context prefix.
/// @returns {Any}
function political_state_clone_plain(_value, _path) {
    if (is_undefined(_value)) {
        throw $"[Political] {_path}: undefined is not valid plain data";
    }
    if (is_numeric(_value) || is_string(_value)) {
        return _value;
    }
    if (is_array(_value)) {
        var _array_copy = [];
        for (var i = 0; i < array_length(_value); i++) {
            array_push(_array_copy, political_state_clone_plain(_value[i], $"{_path}[{i}]"));
        }
        return _array_copy;
    }
    if (is_struct(_value)) {
        if (struct_exists(_value, "object_index")) {
            throw $"[Political] {_path}: instances cannot be serialized";
        }
        var _struct_copy = {};
        var _names = struct_get_names(_value);
        for (var n = 0; n < array_length(_names); n++) {
            _struct_copy[$ _names[n]] = political_state_clone_plain(_value[$ _names[n]], $"{_path}.{_names[n]}");
        }
        return _struct_copy;
    }
    throw $"[Political] {_path}: non-plain data of type {typeof(_value)} cannot be serialized";
}

/// M2: persistent strategic fleet orders for NPC Chapters.
/// M2 stores and projects orders only. Movement and combat execution belong to M4+.

/// @desc Returns the M1 strategic orders accepted by M2 storage.
/// @returns {Array<String>}
function npc_fleet_order_types() {
    return _compat_fleets_orders();
}

/// @desc Returns valid fleet order lifecycle statuses.
/// @returns {Array<String>}
function npc_fleet_order_statuses() {
    static _statuses = [
        POLITICAL_STATUS_ACTIVE,
        POLITICAL_STATUS_INACTIVE,
        POLITICAL_STATUS_DESTROYED,
        POLITICAL_STATUS_SUCCEEDED,
    ];
    return _statuses;
}

/// @desc Validates one normalized fleet order record.
/// @param {Struct} _order The fleet order record.
/// @param {String} _context Error context prefix.
/// @returns {Bool}
function npc_fleet_order_validate(_order, _context = "NPC Fleet Order") {
    if (!is_struct(_order)) {
        throw $"[NPC Fleet] {_context}: expected a struct, got {typeof(_order)}";
    }
    var _strings = [
        "order_id",
        "actor_id",
        "fleet_key",
        "order",
        "target_actor_id",
        "target_system_id",
        "target_fleet_key",
        "status",
        "reason",
        "execution_status",
    ];
    for (var i = 0; i < array_length(_strings); i++) {
        var _field = _strings[i];
        if (!struct_exists(_order, _field) || !is_string(_order[$ _field])) {
            throw $"[NPC Fleet] {_context}.{_field}: expected a string";
        }
    }
    if (_order.order_id == "" || _order.actor_id == "") {
        throw $"[NPC Fleet] {_context}: order_id and actor_id must be non-empty";
    }
    if (!array_contains(npc_fleet_order_types(), _order.order)) {
        throw $"[NPC Fleet] {_context}.order: invalid strategic order '{_order.order}'";
    }
    if (!array_contains(npc_fleet_order_statuses(), _order.status)) {
        throw $"[NPC Fleet] {_context}.status: invalid status '{_order.status}'";
    }
    if (_order.execution_status != "deferred") {
        throw $"[NPC Fleet] {_context}.execution_status: M2 orders must remain deferred";
    }
    var _numbers = ["priority", "issued_turn", "updated_turn", "executed_turn"];
    for (var n = 0; n < array_length(_numbers); n++) {
        var _field = _numbers[n];
        if (!struct_exists(_order, _field) || !is_real(_order[$ _field])) {
            throw $"[NPC Fleet] {_context}.{_field}: expected a real";
        }
    }
    if (_order.priority < 0 || _order.priority > 100) {
        throw $"[NPC Fleet] {_context}.priority: expected a real in 0..100";
    }
    if (_order.executed_turn != -1) {
        throw $"[NPC Fleet] {_context}.executed_turn: execution is deferred to M4+";
    }
    return true;
}

/// @desc Finds a fleet order array index by ID.
/// @param {String} _order_id The fleet order ID.
/// @returns {Real} Index, or -1 when absent.
function npc_fleet_order_find_index(_order_id) {
    var _orders = npc_chapter_collection_read("npc_fleet_orders");
    for (var i = 0; i < array_length(_orders); i++) {
        if (_orders[i].order_id == _order_id) {
            return i;
        }
    }
    return -1;
}

/// @desc Returns a detached fleet order by ID.
/// @param {String} _order_id The fleet order ID.
/// @returns {Struct|Undefined}
function npc_fleet_order_get(_order_id) {
    var _index = npc_fleet_order_find_index(_order_id);
    if (_index < 0) {
        return undefined;
    }
    return political_state_clone_plain(
        npc_chapter_collection_read("npc_fleet_orders")[_index],
        $"NPC Fleet order '{_order_id}' query"
    );
}

/// @desc Commits a validated fleet order at an existing index.
/// @param {Struct} _record The validated order candidate.
/// @param {Real} _index Existing order index.
/// @returns {Struct} The committed order.
function npc_fleet_order_store(_record, _index) {
    npc_chapter_state_ensure().npc_fleet_orders[@ _index] = _record;
    return _record;
}

/// @desc Returns true when a fleet order exists.
/// @param {String} _order_id The fleet order ID.
/// @returns {Bool}
function npc_fleet_order_exists(_order_id) {
    return npc_fleet_order_find_index(_order_id) >= 0;
}

/// @desc Generates a unique order ID for an actor and strategic order.
/// @param {String} _actor_id The issuing Chapter actor ID.
/// @param {String} _order The strategic order.
/// @returns {String}
function npc_fleet_order_generate_id(_actor_id, _order) {
    var _base = $"fleet_order_{_actor_id}_{_order}";
    var _candidate = _base;
    var _suffix = 2;
    while (npc_fleet_order_exists(_candidate)) {
        _candidate = _base + "_" + string(_suffix);
        _suffix++;
    }
    return _candidate;
}

/// @desc Creates and stores a strategic order without executing it.
/// Accepts npc_fleet_order_create(_actor_id, _data) or
/// npc_fleet_order_create(_actor_id, _order, _fleet_key, _target_system_id, _target_actor_id).
/// @param {String} _actor_id The issuing Chapter actor ID.
/// @param {Struct|String} _data_or_order Payload struct or M1 strategic order.
/// @param {String|Undefined} _fleet_key Durable fleet reference for flat calls.
/// @param {String|Undefined} _target_system_id Target system for flat calls.
/// @param {String|Undefined} _target_actor_id Target actor for flat calls.
/// @returns {String} The new order ID.
function npc_fleet_order_create(_actor_id, _data_or_order, _fleet_key = undefined, _target_system_id = undefined, _target_actor_id = undefined) {
    if (!npc_chapter_registry_exists(_actor_id)) {
        throw $"[NPC Fleet] Unknown NPC Chapter '{_actor_id}'";
    }
    npc_chapter_registry_assert_mutable(_actor_id, "Fleet order create");
    var _data = undefined;
    if (is_struct(_data_or_order)) {
        _data = political_state_clone_plain(_data_or_order, "NPC Fleet order create payload");
    } else if (is_string(_data_or_order)) {
        _data = { order: _data_or_order };
        if (!is_undefined(_fleet_key)) {
            _data.fleet_key = _fleet_key;
        }
        if (!is_undefined(_target_system_id)) {
            _data.target_system_id = _target_system_id;
        }
        if (!is_undefined(_target_actor_id)) {
            _data.target_actor_id = _target_actor_id;
        }
    } else {
        throw $"[NPC Fleet] Create expected a struct or order string, got {typeof(_data_or_order)}";
    }
    if (!struct_exists(_data, "order") || !is_string(_data.order)
        || !array_contains(npc_fleet_order_types(), _data.order)) {
        throw $"[NPC Fleet] order must be one of the M1 strategic orders";
    }
    var _order_id = struct_exists(_data, "order_id") ? _data.order_id : npc_fleet_order_generate_id(_actor_id, _data.order);
    if (!is_string(_order_id) || _order_id == "") {
        throw "[NPC Fleet] order_id must be a non-empty string";
    }
    if (npc_fleet_order_exists(_order_id)) {
        throw $"[NPC Fleet] Duplicate order_id '{_order_id}'";
    }
    var _string_fields = ["fleet_key", "target_actor_id", "target_system_id", "target_fleet_key", "reason"];
    var _values = {};
    for (var i = 0; i < array_length(_string_fields); i++) {
        var _field = _string_fields[i];
        var _value = struct_exists(_data, _field) ? _data[$ _field] : "";
        if (!is_string(_value)) {
            throw $"[NPC Fleet] {_field} must be a string";
        }
        _values[$ _field] = _value;
    }
    if (_values.target_actor_id != "" && !actor_registry_exists(_values.target_actor_id)) {
        throw $"[NPC Fleet] Unknown target actor '{_values.target_actor_id}'";
    }
    var _priority = struct_exists(_data, "priority") ? _data.priority : 50;
    if (!is_real(_priority) || _priority < 0 || _priority > 100) {
        throw "[NPC Fleet] priority must be a real in 0..100";
    }
    var _status = struct_exists(_data, "status") ? _data.status : POLITICAL_STATUS_ACTIVE;
    if (!is_string(_status) || !array_contains(npc_fleet_order_statuses(), _status)) {
        throw $"[NPC Fleet] Invalid status '{_status}'";
    }
    var _turn = political_runtime_turn();
    var _record = {
        order_id: _order_id,
        actor_id: _actor_id,
        fleet_key: _values.fleet_key,
        order: _data.order,
        target_actor_id: _values.target_actor_id,
        target_system_id: _values.target_system_id,
        target_fleet_key: _values.target_fleet_key,
        priority: _priority,
        status: _status,
        reason: _values.reason,
        issued_turn: _turn,
        updated_turn: _turn,
        execution_status: "deferred",
        executed_turn: -1,
    };
    npc_fleet_order_validate(_record, "NPC Fleet order create");
    var _chapter = npc_chapter_registry_get(_actor_id);
    var _chapter_candidate = political_state_clone_plain(_chapter, "NPC Fleet order create Chapter candidate");
    array_push(_chapter_candidate.fleet_order_ids, _order_id);
    _chapter_candidate.updated_turn = _turn;
    npc_chapter_definition_validate(_chapter_candidate, $"NPC Chapter '{_actor_id}' fleet order create");
    array_push(npc_chapter_state_ensure().npc_fleet_orders, _record);
    npc_chapter_registry_commit(_chapter_candidate);
    return _order_id;
}

/// @desc Alias for npc_fleet_order_create().
/// @param {String} _actor_id The issuing Chapter actor ID.
/// @param {Struct|String} _data_or_order Payload struct or M1 strategic order.
/// @param {String|Undefined} _fleet_key Durable fleet reference for flat calls.
/// @param {String|Undefined} _target_system_id Target system for flat calls.
/// @param {String|Undefined} _target_actor_id Target actor for flat calls.
/// @returns {String}
function npc_fleet_order_issue(_actor_id, _data_or_order, _fleet_key = undefined, _target_system_id = undefined, _target_actor_id = undefined) {
    return npc_fleet_order_create(_actor_id, _data_or_order, _fleet_key, _target_system_id, _target_actor_id);
}

/// @desc Returns fleet order IDs for a Chapter in deterministic order.
/// @param {String} _actor_id The Chapter actor ID.
/// @param {Bool} _active_only When true, returns only active orders.
/// @returns {Array<String>}
function npc_fleet_order_list(_actor_id, _active_only = false) {
    var _orders = npc_chapter_collection_read("npc_fleet_orders");
    var _ids = [];
    for (var i = 0; i < array_length(_orders); i++) {
        var _order = _orders[i];
        if (_order.actor_id != _actor_id) {
            continue;
        }
        if (_active_only && _order.status != POLITICAL_STATUS_ACTIVE) {
            continue;
        }
        array_push(_ids, _order.order_id);
    }
    array_sort(_ids, npc_query_compare_strings);
    return _ids;
}

/// @desc Finds fleet order IDs matching every supplied filter field.
/// @param {Struct} _filter Supported fields: actor_id, fleet_key, order, status, target_actor_id, target_system_id.
/// @returns {Array<String>}
function npc_fleet_order_find(_filter) {
    if (!is_struct(_filter)) {
        throw $"[NPC Fleet] Find filter must be a struct, got {typeof(_filter)}";
    }
    var _allowed = ["actor_id", "fleet_key", "order", "status", "target_actor_id", "target_system_id"];
    var _names = struct_get_names(_filter);
    for (var i = 0; i < array_length(_names); i++) {
        if (!array_contains(_allowed, _names[i])) {
            throw $"[NPC Fleet] Unknown query filter field '{_names[i]}'";
        }
    }
    var _orders = npc_chapter_collection_read("npc_fleet_orders");
    var _matches = [];
    for (var o = 0; o < array_length(_orders); o++) {
        var _order = _orders[o];
        var _match = true;
        for (var f = 0; f < array_length(_names); f++) {
            var _field = _names[f];
            if (_order[$ _field] != _filter[$ _field]) {
                _match = false;
                break;
            }
        }
        if (_match) {
            array_push(_matches, _order.order_id);
        }
    }
    array_sort(_matches, npc_query_compare_strings);
    return _matches;
}

/// @desc Updates mutable fields on a stored fleet order.
/// @param {String} _order_id The order ID.
/// @param {Struct} _data Fields: order, priority, targets, reason, fleet_key.
/// @returns {Bool} False when the order does not exist.
function npc_fleet_order_update(_order_id, _data) {
    var _index = npc_fleet_order_find_index(_order_id);
    if (_index < 0) {
        return false;
    }
    var _record = political_state_clone_plain(
        npc_chapter_collection_read("npc_fleet_orders")[_index],
        "NPC Fleet order update candidate"
    );
    npc_chapter_registry_assert_mutable(_record.actor_id, "Fleet order update");
    if (!is_struct(_data)) {
        throw $"[NPC Fleet] Update expected a struct, got {typeof(_data)}";
    }
    var _allowed = ["order", "priority", "target_actor_id", "target_system_id", "target_fleet_key", "reason", "fleet_key"];
    var _names = struct_get_names(_data);
    for (var i = 0; i < array_length(_names); i++) {
        if (!array_contains(_allowed, _names[i])) {
            throw $"[NPC Fleet] Unknown or immutable update field '{_names[i]}'";
        }
    }
    if (struct_exists(_data, "order")) {
        if (!is_string(_data.order) || !array_contains(npc_fleet_order_types(), _data.order)) {
            throw $"[NPC Fleet] Invalid strategic order '{_data.order}'";
        }
        _record.order = _data.order;
    }
    if (struct_exists(_data, "priority")) {
        if (!is_real(_data.priority) || _data.priority < 0 || _data.priority > 100) {
            throw "[NPC Fleet] priority must be a real in 0..100";
        }
        _record.priority = _data.priority;
    }
    var _string_fields = ["target_actor_id", "target_system_id", "target_fleet_key", "reason", "fleet_key"];
    for (var s = 0; s < array_length(_string_fields); s++) {
        var _field = _string_fields[s];
        if (!struct_exists(_data, _field)) {
            continue;
        }
        if (!is_string(_data[$ _field])) {
            throw $"[NPC Fleet] {_field} must be a string";
        }
        _record[$ _field] = _data[$ _field];
    }
    if (_record.target_actor_id != "" && !actor_registry_exists(_record.target_actor_id)) {
        throw $"[NPC Fleet] Unknown target actor '{_record.target_actor_id}'";
    }
    _record.updated_turn = political_runtime_turn();
    npc_fleet_order_validate(_record, $"NPC Fleet order '{_order_id}'");
    npc_fleet_order_store(_record, _index);
    return true;
}

/// @desc Cancels a stored order while preserving it for save/load and audit queries.
/// @param {String} _order_id The order ID.
/// @param {String} _reason Cancellation reason.
/// @returns {Bool} False when missing or no longer active.
function npc_fleet_order_cancel(_order_id, _reason = "cancelled") {
    var _index = npc_fleet_order_find_index(_order_id);
    if (_index < 0) {
        return false;
    }
    var _record = political_state_clone_plain(
        npc_chapter_collection_read("npc_fleet_orders")[_index],
        "NPC Fleet order cancel candidate"
    );
    if (_record.status != POLITICAL_STATUS_ACTIVE) {
        return false;
    }
    if (!is_string(_reason)) {
        throw "[NPC Fleet] Cancellation reason must be a string";
    }
    npc_chapter_registry_assert_mutable(_record.actor_id, "Fleet order cancel");
    _record.status = POLITICAL_STATUS_INACTIVE;
    _record.reason = _reason;
    _record.updated_turn = political_runtime_turn();
    npc_fleet_order_validate(_record, $"NPC Fleet order '{_order_id}'");
    npc_fleet_order_store(_record, _index);
    return true;
}

/// @desc Marks a stored order as succeeded without claiming fleet execution.
/// @param {String} _order_id The order ID.
/// @param {String} _reason Completion reason.
/// @returns {Bool} False when missing or no longer active.
function npc_fleet_order_complete(_order_id, _reason = "completed_offscreen") {
    var _index = npc_fleet_order_find_index(_order_id);
    if (_index < 0) {
        return false;
    }
    var _record = political_state_clone_plain(
        npc_chapter_collection_read("npc_fleet_orders")[_index],
        "NPC Fleet order complete candidate"
    );
    if (_record.status != POLITICAL_STATUS_ACTIVE) {
        return false;
    }
    if (!is_string(_reason)) {
        throw "[NPC Fleet] Completion reason must be a string";
    }
    npc_chapter_registry_assert_mutable(_record.actor_id, "Fleet order complete");
    _record.status = POLITICAL_STATUS_SUCCEEDED;
    _record.reason = _reason;
    _record.updated_turn = political_runtime_turn();
    npc_fleet_order_validate(_record, $"NPC Fleet order '{_order_id}'");
    npc_fleet_order_store(_record, _index);
    return true;
}

/// @desc Projects a stored order onto a legacy fleet through the M1 compatibility API.
/// This writes identity and strategic_order only; it never moves or fights the fleet.
/// @param {String} _order_id The order ID.
/// @param {Id.Instance} _fleet_obj A legacy player or enemy fleet instance.
/// @returns {Bool} False when the order is missing, inactive, or its actor cannot be assigned.
function npc_fleet_order_project_legacy(_order_id, _fleet_obj) {
    var _record = npc_fleet_order_get(_order_id);
    if (is_undefined(_record) || _record.status != POLITICAL_STATUS_ACTIVE) {
        return false;
    }
    if (!compat_fleets_set_actor(_fleet_obj, _record.actor_id)) {
        return false;
    }
    compat_fleets_set_order(_fleet_obj, _record.order);
    return true;
}

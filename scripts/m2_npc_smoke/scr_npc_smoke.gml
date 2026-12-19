/// M2: isolated runtime smoke test for NPC Chapters, autonomy, politics, goals,
/// grievances, loyalty, succession, fleet orders, off-screen turns, persistence,
/// and JSON round trips.
/// Run from the GameMaker console after New Game with `m2_npc_smoke_run()`.
/// The current global.political_state is backed up and restored on success or failure.

/// @desc Asserts one smoke condition and throws with context when it fails.
/// @param {Any} _condition The condition to test.
/// @param {String} _message Failure description.
/// @returns {Bool}
function m2_npc_smoke_assert(_condition, _message) {
    if (!_condition) {
        throw $"[M2 Smoke] {_message}";
    }
    return true;
}

/// @desc Runs the isolated M2 runtime smoke test.
/// @returns {String} Completion marker.
function m2_npc_smoke_run() {
    if (!variable_global_exists("political_state")) {
        throw "[M2 Smoke] global.political_state is not initialized; start a game first";
    }
    var _saved_state = global.political_state;
    var _base_turn = political_runtime_turn();

    try {
        global.political_state = political_state_create_empty(_base_turn);
        var _state = political_state_get();

        // M1-only queries and serializers must not inject M2 collections.
        m2_npc_smoke_assert(array_length(npc_chapter_query_list()) == 0, "empty state listed Chapters");
        m2_npc_smoke_assert(array_length(npc_chapter_query_find({ status: "active" })) == 0, "empty state matched active Chapters");
        var _empty_counts = npc_query_counts();
        m2_npc_smoke_assert(_empty_counts.chapters == 0 && _empty_counts.goals == 0, "empty state counts were not zero");
        var _empty_chapter_payload = npc_chapter_persistence_serialize();
        var _empty_autonomy_payload = npc_autonomy_persistence_serialize();
        m2_npc_smoke_assert(struct_exists(_empty_chapter_payload, "npc_chapters"), "empty Chapter snapshot lacked npc_chapters");
        m2_npc_smoke_assert(array_length(_empty_autonomy_payload.npc_goals) == 0, "empty autonomy snapshot had goals");
        m2_npc_smoke_assert(!struct_exists(_state, "npc_chapters"), "query injected npc_chapters into M1-only state");
        m2_npc_smoke_assert(!struct_exists(_state, "npc_goals"), "serializer injected npc_goals into M1-only state");
        m2_npc_smoke_assert(political_state_validate(_state, "M2 smoke M1-only state"), "M1-only state failed validation");

        actor_registry_create({
            actor_id: "smoke_authority",
            actor_type: ACTOR_TYPE_IMPERIAL_AUTHORITY,
            faction_ref: eFACTION.IMPERIUM,
            display_name: "Smoke Authority",
            tags: [],
        });

        var _alpha = npc_chapter_registry_create({
            actor_id: "smoke_chapter_alpha",
            display_name: "Smoke Alpha",
            chapter_seed: "smoke_alpha_seed",
            progenitor: "Smoke Progenitors",
            origin: "Smoke",
            doctrine: "line",
            methods: ["honor_bound", "pragmatic"],
            posture: "homeworld",
            home_system_id: "system_smoke_alpha",
            legal_status: "imperial_subject",
            strategic_capability: {
                manpower: 60,
                home_defence: 50,
                industrial_capacity: 40,
                logistics_capacity: 45,
            },
            internal_politics: {
                loyalists: 50,
                reformists: 30,
                separatists: 20,
                cohesion: 70,
            },
            leader: {
                name: "Smoke Master",
                legitimacy: 60,
                succession_rule: "challenge",
            },
            loyalty: {
                institutional_loyalty: { imperium: 70 },
                prestige: 55,
            },
            obligations: [
                { status: "active", severity: 20 },
            ],
        });
        m2_npc_smoke_assert(_alpha == "smoke_chapter_alpha", "Chapter create returned unexpected ID");
        var _alpha_profile = npc_chapter_registry_get(_alpha);
        m2_npc_smoke_assert(_alpha_profile.display_name == "Smoke Alpha", "Chapter profile name mismatch");
        m2_npc_smoke_assert(_alpha_profile.status == POLITICAL_STATUS_ACTIVE, "Chapter was not created active");
        m2_npc_smoke_assert(array_length(struct_get_names(_alpha_profile.autonomy.factors)) == 7, "Chapter did not derive seven autonomy factors");
        m2_npc_smoke_assert(_alpha_profile.autonomy.effective_autonomy >= 0 && _alpha_profile.autonomy.effective_autonomy <= 100, "Initial autonomy outside 0..100");
        var _alpha_actor = actor_registry_get(_alpha);
        m2_npc_smoke_assert(!is_undefined(_alpha_actor), "Chapter actor was not registered");
        m2_npc_smoke_assert(_alpha_actor.actor_type == ACTOR_TYPE_NPC_CHAPTER, "Chapter actor type mismatch");
        m2_npc_smoke_assert(_alpha_actor.home_system_id == "system_smoke_alpha", "Chapter actor home system mismatch");

        _alpha_profile.display_name = "Mutated Clone";
        m2_npc_smoke_assert(npc_chapter_registry_get(_alpha).display_name == "Smoke Alpha", "Chapter get did not return a clone");

        m2_npc_smoke_assert(npc_chapter_registry_update(_alpha, {
            display_name: "Smoke Alpha Updated",
            home_system_id: "system_smoke_alpha_2",
            doctrine: "assault",
            posture: "fleet_based",
            strategic_capability: {
                manpower: 80,
                home_defence: 70,
                industrial_capacity: 55,
                logistics_capacity: 60,
            },
        }), "Chapter update failed");
        var _alpha_updated = npc_chapter_registry_get(_alpha);
        m2_npc_smoke_assert(_alpha_updated.display_name == "Smoke Alpha Updated", "Chapter update did not persist display_name");
        m2_npc_smoke_assert(_alpha_updated.home_system_id == "system_smoke_alpha_2", "Chapter update did not persist home_system_id");
        m2_npc_smoke_assert(_alpha_updated.doctrine == "assault" && _alpha_updated.posture == "fleet_based", "Chapter update did not persist doctrine or posture");
        _alpha_actor = actor_registry_get(_alpha);
        m2_npc_smoke_assert(_alpha_actor.home_system_id == "system_smoke_alpha_2", "Chapter update did not project actor home_system_id");
        m2_npc_smoke_assert(_alpha_actor.display_name == "Smoke Alpha Updated", "Chapter update did not project actor display_name");

        var _beta = npc_chapter_registry_create({
            actor_id: "smoke_chapter_beta",
            display_name: "Smoke Beta",
            chapter_seed: "smoke_beta_seed",
            doctrine: "siege",
            posture: "homeworld",
            home_system_id: "system_smoke_beta",
        });
        m2_npc_smoke_assert(_beta == "smoke_chapter_beta", "Beta Chapter create returned unexpected ID");
        var _chapter_ids = npc_chapter_query_list();
        m2_npc_smoke_assert(array_length(_chapter_ids) == 2 && _chapter_ids[0] == _alpha && _chapter_ids[1] == _beta, "Chapter query list was not sorted");
        m2_npc_smoke_assert(array_length(npc_chapter_query_list(true)) == 2, "Active Chapter query list count mismatch");
        var _beta_matches = npc_chapter_query_find({ home_system_id: "system_smoke_beta" });
        m2_npc_smoke_assert(array_length(_beta_matches) == 1 && _beta_matches[0] == _beta, "Chapter query filter did not isolate Beta");
        var _counts = npc_query_counts();
        m2_npc_smoke_assert(_counts.chapters == 2 && _counts.active_chapters == 2, "Chapter counts mismatch after create");

        var _politics = npc_internal_politics_get(_alpha);
        m2_npc_smoke_assert(_politics.loyalists + _politics.reformists + _politics.separatists + _politics.uncommitted == 100, "Initial internal politics did not sum to 100");
        m2_npc_smoke_assert(_politics.dominant_faction == "loyalists", "Initial dominant faction mismatch");
        _politics.cohesion = 1;
        m2_npc_smoke_assert(npc_internal_politics_get(_alpha).cohesion == 70, "Internal politics get did not return a clone");

        var _politics_updated = npc_internal_politics_update(_alpha, {
            loyalists: 40,
            reformists: 35,
            separatists: 15,
            uncommitted: 10,
            cohesion: 65,
        });
        m2_npc_smoke_assert(_politics_updated.loyalists + _politics_updated.reformists + _politics_updated.separatists + _politics_updated.uncommitted == 100, "Updated internal politics did not sum to 100");
        m2_npc_smoke_assert(_politics_updated.dominant_faction == "loyalists", "Internal politics dominant faction mismatch after update");
        var _politics_shifted = npc_internal_politics_shift(_alpha, "reformists", 20);
        m2_npc_smoke_assert(_politics_shifted.reformists > _politics_updated.reformists, "Internal politics shift did not raise reformists");
        m2_npc_smoke_assert(_politics_shifted.loyalists + _politics_shifted.reformists + _politics_shifted.separatists + _politics_shifted.uncommitted == 100, "Shifted internal politics did not sum to 100");
        m2_npc_smoke_assert(_politics_shifted.dominant_faction == "reformists", "Shift did not change dominant faction");
        m2_npc_smoke_assert(_politics_shifted.dominant_support == _politics_shifted.reformists, "Dominant support mismatch after shift");
        m2_npc_smoke_assert(npc_internal_politics_dominant_faction(_alpha) == "reformists", "Dominant faction query mismatch");

        var _autonomy = npc_autonomy_calculate(_alpha);
        m2_npc_smoke_assert(_autonomy.effective_autonomy >= 0 && _autonomy.effective_autonomy <= 100, "Calculated autonomy outside 0..100");
        m2_npc_smoke_assert(array_length(struct_get_names(_autonomy.factors)) == 7, "Calculated autonomy factor count mismatch");
        var _old_autonomy_value = _autonomy.effective_autonomy;
        _autonomy.effective_autonomy = -1;
        m2_npc_smoke_assert(npc_autonomy_get(_alpha).effective_autonomy == _old_autonomy_value, "Autonomy get did not return a clone");
        m2_npc_smoke_assert(npc_autonomy_declare(_alpha), "Autonomy declaration failed");
        var _declared_alpha = npc_chapter_registry_get(_alpha);
        m2_npc_smoke_assert(_declared_alpha.autonomy.declared == true, "Autonomy declaration was not stored");
        m2_npc_smoke_assert(_declared_alpha.legal_status == "autonomous_unrecognized", "Autonomy declaration did not update legal status");
        m2_npc_smoke_assert(_declared_alpha.autonomy.factors.recognition == 40, "Autonomy recognition factor did not follow legal status");

        var _goal_home = npc_goal_create(_alpha, {
            goal_type: "defend_home",
            priority: 80,
            target_system_id: "system_smoke_alpha_2",
            reason: "Hold home system",
        });
        var _goal_raid = npc_goal_create(_alpha, "raid", 20, "smoke_authority");
        var _goal_patrol = npc_goal_create(_alpha, "patrol", 10);
        var _goal_ids = npc_goal_list(_alpha);
        m2_npc_smoke_assert(array_length(_goal_ids) == 3, "Goal list count mismatch");
        m2_npc_smoke_assert(array_contains(_goal_ids, _goal_home) && array_contains(_goal_ids, _goal_raid) && array_contains(_goal_ids, _goal_patrol), "Goal list missed a created goal");
        var _goal_get = npc_goal_get(_goal_home);
        m2_npc_smoke_assert(_goal_get.actor_id == _alpha && _goal_get.priority == 80, "Goal get mismatch");
        _goal_get.priority = 1;
        m2_npc_smoke_assert(npc_goal_get(_goal_home).priority == 80, "Goal get did not return a clone");
        m2_npc_smoke_assert(npc_goal_select(_alpha) != undefined && npc_goal_select(_alpha).goal_id == _goal_home, "Goal select did not choose highest-priority goal");
        m2_npc_smoke_assert(npc_goal_update(_goal_home, { priority: 90, notes: "Smoke priority" }), "Goal update failed");
        m2_npc_smoke_assert(npc_goal_get(_goal_home).priority == 90, "Goal update did not persist priority");
        m2_npc_smoke_assert(npc_goal_progress(_goal_raid, 25) == 25, "Goal progress increment mismatch");
        m2_npc_smoke_assert(npc_goal_progress(_goal_raid, 10, true) == 10, "Goal absolute progress mismatch");
        m2_npc_smoke_assert(npc_goal_complete(_goal_raid, "smoke_completed"), "Goal complete failed");
        m2_npc_smoke_assert(!npc_goal_complete(_goal_raid, "again"), "Goal completed twice");
        var _completed_raid = npc_goal_get(_goal_raid);
        m2_npc_smoke_assert(_completed_raid.status == POLITICAL_STATUS_SUCCEEDED && _completed_raid.completed == true, "Completed goal state mismatch");
        m2_npc_smoke_assert(_completed_raid.progress == 100 && _completed_raid.outcome == "smoke_completed", "Completed goal progress or outcome mismatch");
        m2_npc_smoke_assert(npc_goal_fail(_goal_patrol, "smoke_failed"), "Goal fail failed");
        m2_npc_smoke_assert(!npc_goal_fail(_goal_patrol, "again"), "Failed goal failed twice");
        var _inactive_patrol = npc_goal_get(_goal_patrol);
        m2_npc_smoke_assert(_inactive_patrol.status == POLITICAL_STATUS_INACTIVE && _inactive_patrol.completed == false, "Failed goal state mismatch");
        var _active_goals = npc_goal_find({ actor_id: _alpha, status: POLITICAL_STATUS_ACTIVE });
        m2_npc_smoke_assert(array_length(_active_goals) == 1 && _active_goals[0] == _goal_home, "Active goal filter mismatch");

        relation_create(_alpha, "smoke_authority", -10, -20, 0, 0, -5, 30, 20, undefined, "hostile");
        var _grievance = npc_grievance_create(_alpha, {
            against_actor_id: "smoke_authority",
            cause: "refused_reinforcements",
            severity: 100,
            legitimacy: 100,
            confidence: 100,
            public: true,
            notes: "Smoke grievance",
        });
        var _linked_relation = actor_registry_get_relation(_alpha, "smoke_authority");
        m2_npc_smoke_assert(!is_undefined(_linked_relation), "Grievance target relation was missing");
        m2_npc_smoke_assert(array_contains(_linked_relation.grievance_ids, _grievance), "Grievance was not linked into directed relation");
        var _grievance_get = npc_grievance_get(_grievance);
        m2_npc_smoke_assert(_grievance_get.actor_id == _alpha && _grievance_get.against_actor_id == "smoke_authority", "Grievance get mismatch");
        _grievance_get.severity = 1;
        m2_npc_smoke_assert(npc_grievance_get(_grievance).severity == 100, "Grievance get did not return a clone");
        m2_npc_smoke_assert(npc_autonomy_get(_alpha).factors.grievance_pressure > 0, "Grievance did not raise grievance pressure");
        m2_npc_smoke_assert(npc_grievance_update(_grievance, { severity: 100, legitimacy: 100, confidence: 100, notes: "Smoke escalation" }), "Grievance update failed");
        var _separatists_before_escalation = npc_internal_politics_get(_alpha).separatists;
        var _escalation = npc_grievance_escalate(_grievance, _base_turn + 1);
        m2_npc_smoke_assert(!is_undefined(_escalation), "Grievance escalation did not trigger");
        m2_npc_smoke_assert(_escalation.level == 3 && _escalation.trigger == "autonomy_crisis", "Grievance escalation level or trigger mismatch");
        var _grievance_escalated = npc_grievance_get(_grievance);
        m2_npc_smoke_assert(_grievance_escalated.escalation_level == 3, "Grievance escalation level was not persisted");
        m2_npc_smoke_assert(array_length(_grievance_escalated.escalations) == 1, "Grievance escalation history count mismatch");
        m2_npc_smoke_assert(npc_internal_politics_get(_alpha).separatists > _separatists_before_escalation, "Escalation did not shift internal politics");
        m2_npc_smoke_assert(array_length(npc_grievance_check_escalations(_alpha, _base_turn + 2)) == 0, "Escalation check repeated a completed level");
        m2_npc_smoke_assert(npc_grievance_resolve(_grievance, "smoke_resolved"), "Grievance resolve failed");
        m2_npc_smoke_assert(!npc_grievance_resolve(_grievance, "again"), "Grievance resolved twice");
        var _resolved_grievance = npc_grievance_get(_grievance);
        m2_npc_smoke_assert(_resolved_grievance.resolved == true && _resolved_grievance.status == POLITICAL_STATUS_SUCCEEDED, "Resolved grievance state mismatch");
        m2_npc_smoke_assert(_resolved_grievance.resolution == "smoke_resolved", "Resolved grievance resolution mismatch");
        m2_npc_smoke_assert(array_length(npc_grievance_list(_alpha, true)) == 0, "Resolved grievance remained active");
        m2_npc_smoke_assert(npc_autonomy_get(_alpha).factors.grievance_pressure == 0, "Resolved grievance did not clear pressure");
        var _resolved_matches = npc_grievance_find({ actor_id: _alpha, resolved: true });
        m2_npc_smoke_assert(array_length(_resolved_matches) == 1 && _resolved_matches[0] == _grievance, "Resolved grievance filter mismatch");

        var _loyalty_before = npc_loyalty_get(_alpha);
        var _cause_heresy = npc_loyalty_add_cause(_alpha, {
            category: "heresy_exposure",
            intensity: -20,
            duration: 1,
            source_actor: "smoke_authority",
            target_authority: "imperium",
            visible: true,
        });
        var _loyalty_after_heresy = npc_loyalty_get(_alpha);
        m2_npc_smoke_assert(_loyalty_after_heresy.institutional_loyalty.imperium == _loyalty_before.institutional_loyalty.imperium - 20, "Negative loyalty cause did not reduce institutional loyalty");
        m2_npc_smoke_assert(_loyalty_after_heresy.suspicion.imperium == _loyalty_before.suspicion.imperium + 10, "Negative heresy cause did not raise suspicion");
        m2_npc_smoke_assert(array_length(_loyalty_after_heresy.causes) == 1, "Loyalty cause was not recorded");
        m2_npc_smoke_assert(_loyalty_after_heresy.causes[0].affected_scope == _alpha, "Loyalty cause default scope mismatch");
        var _cause_leadership = npc_loyalty_add_cause(_alpha, {
            category: "leadership",
            intensity: 10,
            duration: 2,
            source_actor: _alpha,
            target_authority: "imperium",
            visible: true,
        });
        m2_npc_smoke_assert(_cause_heresy != _cause_leadership, "Loyalty generated duplicate cause IDs");
        m2_npc_smoke_assert(npc_loyalty_get(_alpha).institutional_loyalty.imperium == _loyalty_before.institutional_loyalty.imperium - 10, "Positive loyalty cause did not apply");
        var _expired_one = npc_loyalty_decay_causes(_alpha, 1);
        m2_npc_smoke_assert(array_length(_expired_one) == 1 && _expired_one[0] == _cause_heresy, "Loyalty decay did not expire the duration-1 cause");
        var _causes_after_decay = npc_loyalty_get(_alpha).causes;
        m2_npc_smoke_assert(array_length(_causes_after_decay) == 1 && _causes_after_decay[0].cause_id == _cause_leadership, "Loyalty decay removed the wrong causes");
        m2_npc_smoke_assert(_causes_after_decay[0].duration == 1, "Loyalty decay did not advance the duration-2 cause by one turn");
        var _expired_two = npc_loyalty_decay_causes(_alpha, 1);
        m2_npc_smoke_assert(array_length(_expired_two) == 1 && _expired_two[0] == _cause_leadership, "Loyalty decay did not expire the duration-2 cause");
        m2_npc_smoke_assert(array_length(npc_loyalty_get(_alpha).causes) == 0, "Loyalty causes remained after decay");
        var _decay_noop = npc_loyalty_decay_causes(_alpha, 1);
        m2_npc_smoke_assert(array_length(_decay_noop) == 0, "Loyalty decay returned changes with no causes");
        var _cause_permanent = npc_loyalty_add_cause(_alpha, {
            category: "honor",
            intensity: 5,
            duration: 0,
            source_actor: _alpha,
            target_authority: "imperium",
            visible: true,
        });
        m2_npc_smoke_assert(array_length(npc_loyalty_decay_causes(_alpha, 2)) == 0, "Duration-less loyalty cause expired");
        m2_npc_smoke_assert(array_length(npc_loyalty_get(_alpha).causes) == 1 && npc_loyalty_get(_alpha).causes[0].cause_id == _cause_permanent, "Duration-less loyalty cause was removed");
        var _loyalty_snapshot = npc_loyalty_get(_alpha);
        _loyalty_snapshot.prestige = 1;
        m2_npc_smoke_assert(npc_loyalty_get(_alpha).prestige == _loyalty_before.prestige, "Loyalty get did not return a clone");

        var _leader_before = npc_leader_get(_alpha);
        m2_npc_smoke_assert(_leader_before.name == "Smoke Master" && _leader_before.legitimacy == 60, "Initial leader mismatch");
        m2_npc_smoke_assert(npc_leader_set_succession_rule(_alpha, "trial_by_combat").succession_rule == "trial_by_combat", "Succession rule update failed");
        var _challenge_result = npc_leader_challenge(_alpha, {
            name: "Smoke Challenger",
            legitimacy: 90,
            traits: ["veteran"],
        }, 90);
        m2_npc_smoke_assert(_challenge_result.changed == true && _challenge_result.outcome == "succeeded", "Leader challenge did not succeed");
        var _new_leader = npc_leader_get(_alpha);
        m2_npc_smoke_assert(_new_leader.name == "Smoke Challenger" && _new_leader.leader_id == _challenge_result.leader_id, "Leader was not replaced");
        m2_npc_smoke_assert(_new_leader.legitimacy == 90 && _new_leader.status == "active", "New leader legitimacy or status mismatch");
        var _leader_history = npc_chapter_registry_get(_alpha).leader_history;
        m2_npc_smoke_assert(array_length(_leader_history) == 1, "Deposed leader was not recorded in history");
        m2_npc_smoke_assert(_leader_history[0].leader_id == _leader_before.leader_id && _leader_history[0].status == "deposed", "Leader history record mismatch");
        var _rejected_challenge = npc_leader_challenge(_alpha, {
            name: "Smoke Rival",
            legitimacy: 10,
        }, 10);
        m2_npc_smoke_assert(_rejected_challenge.changed == false && _rejected_challenge.outcome == "rejected", "Rejected challenge outcome mismatch");
        var _leader_after_reject = npc_leader_get(_alpha);
        m2_npc_smoke_assert(_leader_after_reject.leader_id == _new_leader.leader_id, "Rejected challenge replaced the leader");
        m2_npc_smoke_assert(_leader_after_reject.legitimacy == 88, "Rejected challenge did not reduce legitimacy");
        m2_npc_smoke_assert(array_length(_leader_after_reject.rival_claimant_ids) == 1 && _leader_after_reject.rival_claimant_ids[0] == _rejected_challenge.challenger_id, "Rejected challenger was not recorded as rival");
        var _future_turn = _base_turn + 10;
        var _tenure_leader = npc_leader_update_tenure(_alpha, _future_turn);
        m2_npc_smoke_assert(_tenure_leader.tenure_turns == 10, "Leader tenure update mismatch");
        var _leader_clone = npc_leader_get(_alpha);
        _leader_clone.name = "Mutated Leader";
        m2_npc_smoke_assert(npc_leader_get(_alpha).name == "Smoke Challenger", "Leader get did not return a clone");

        var _ai_choice = npc_fleet_ai_choose_order(_alpha, "smoke_fleet_alpha", _base_turn);
        m2_npc_smoke_assert(_ai_choice.order == "defend", "Fleet AI did not map defend_home goal to defend");
        m2_npc_smoke_assert(_ai_choice.priority == 90 && _ai_choice.target_system_id == "system_smoke_alpha_2", "Fleet AI choice priority or target mismatch");
        var _order_one = npc_fleet_ai_issue_order(_alpha, "smoke_fleet_alpha", _base_turn);
        var _order_one_get = npc_fleet_order_get(_order_one);
        m2_npc_smoke_assert(!is_undefined(_order_one_get) && _order_one_get.status == POLITICAL_STATUS_ACTIVE, "First fleet order was not active");
        m2_npc_smoke_assert(_order_one_get.execution_status == "deferred" && _order_one_get.executed_turn == -1, "Fleet order was not deferred");
        m2_npc_smoke_assert(_order_one_get.fleet_key == "smoke_fleet_alpha" && _order_one_get.order == "defend", "Fleet order fields mismatch");
        m2_npc_smoke_assert(array_contains(npc_chapter_registry_get(_alpha).fleet_order_ids, _order_one), "Chapter did not reference fleet order");
        m2_npc_smoke_assert(npc_fleet_order_update(_order_one, { priority: 95, reason: "smoke_updated" }), "Fleet order update failed");
        var _order_one_updated = npc_fleet_order_get(_order_one);
        m2_npc_smoke_assert(_order_one_updated.priority == 95 && _order_one_updated.reason == "smoke_updated", "Fleet order update not persisted");
        _order_one_updated.priority = 1;
        m2_npc_smoke_assert(npc_fleet_order_get(_order_one).priority == 95, "Fleet order get did not return a clone");
        var _order_two = npc_fleet_ai_issue_order(_alpha, "smoke_fleet_alpha", _base_turn);
        m2_npc_smoke_assert(_order_two != _order_one, "Fleet AI reused an order ID");
        m2_npc_smoke_assert(npc_fleet_order_get(_order_one).status == POLITICAL_STATUS_INACTIVE, "Superseded fleet order stayed active");
        m2_npc_smoke_assert(npc_fleet_order_get(_order_one).reason == "superseded_by_ai", "Superseded fleet order reason mismatch");
        m2_npc_smoke_assert(npc_fleet_order_get(_order_two).status == POLITICAL_STATUS_ACTIVE, "Replacement fleet order was not active");
        var _ai_turn_orders = npc_fleet_ai_turn(_base_turn, _alpha);
        m2_npc_smoke_assert(array_length(_ai_turn_orders) == 1, "Fleet AI turn did not issue one order for the known fleet key");
        var _order_three = _ai_turn_orders[0];
        m2_npc_smoke_assert(npc_fleet_order_get(_order_two).status == POLITICAL_STATUS_INACTIVE, "Fleet AI turn did not supersede the active order");
        m2_npc_smoke_assert(npc_fleet_order_get(_order_three).status == POLITICAL_STATUS_ACTIVE, "Fleet AI turn order was not active");
        m2_npc_smoke_assert(npc_fleet_order_cancel(_order_three, "smoke_cancelled"), "Fleet order cancel failed");
        m2_npc_smoke_assert(!npc_fleet_order_cancel(_order_three, "again"), "Canceled fleet order canceled twice");
        var _order_four = npc_fleet_order_create(_alpha, "defend", "smoke_fleet_alpha");
        m2_npc_smoke_assert(npc_fleet_order_complete(_order_four, "smoke_completed"), "Fleet order complete failed");
        m2_npc_smoke_assert(!npc_fleet_order_complete(_order_four, "again"), "Completed fleet order completed twice");
        m2_npc_smoke_assert(npc_fleet_order_get(_order_four).status == POLITICAL_STATUS_SUCCEEDED, "Completed fleet order status mismatch");
        var _order_active = npc_fleet_order_create(_alpha, "escort", "smoke_fleet_alpha", "system_smoke_alpha_2", "smoke_authority");
        var _order_active_get = npc_fleet_order_get(_order_active);
        m2_npc_smoke_assert(_order_active_get.status == POLITICAL_STATUS_ACTIVE, "Active fleet order was not active");
        m2_npc_smoke_assert(_order_active_get.target_actor_id == "smoke_authority" && _order_active_get.target_system_id == "system_smoke_alpha_2", "Active fleet order targets mismatch");
        var _fleet_keys = npc_fleet_ai_fleet_keys(_alpha);
        m2_npc_smoke_assert(array_length(_fleet_keys) == 1 && _fleet_keys[0] == "smoke_fleet_alpha", "Fleet AI fleet keys mismatch");
        var _active_order_ids = npc_fleet_order_list(_alpha, true);
        m2_npc_smoke_assert(array_length(_active_order_ids) == 1 && _active_order_ids[0] == _order_active, "Active fleet order list mismatch");

        var _off_before = npc_goal_get(_goal_home).progress;
        var _log_before = array_length(npc_chapter_collection_read("npc_offscreen_log"));
        var _turn_one_actions = npc_offscreen_turn(_future_turn);
        m2_npc_smoke_assert(array_length(_turn_one_actions) == 2, "Off-screen turn did not process both active Chapters");
        m2_npc_smoke_assert(array_length(npc_chapter_collection_read("npc_offscreen_log")) == _log_before + 2, "Off-screen turn did not append one log record per active Chapter");
        m2_npc_smoke_assert(npc_goal_get(_goal_home).progress == _off_before + 5, "Off-screen turn did not advance the selected goal");
        var _alpha_actions = npc_offscreen_list(_alpha, _future_turn);
        var _beta_actions = npc_offscreen_list(_beta, _future_turn);
        m2_npc_smoke_assert(array_length(_alpha_actions) == 1 && array_length(_beta_actions) == 1, "Off-screen action lookup mismatch");
        var _alpha_action = npc_offscreen_get(_alpha_actions[0]);
        var _beta_action = npc_offscreen_get(_beta_actions[0]);
        m2_npc_smoke_assert(_alpha_action.action_type == "pursue_goal" && _alpha_action.goal_id == _goal_home, "Alpha off-screen action mismatch");
        m2_npc_smoke_assert(_beta_action.action_type == "readiness", "Beta off-screen action mismatch");
        _alpha_action.summary = "Mutated";
        m2_npc_smoke_assert(npc_offscreen_get(_alpha_actions[0]).summary != "Mutated", "Off-screen get did not return a clone");

        var _query_state = npc_query_chapter_state(_alpha);
        m2_npc_smoke_assert(_query_state.chapter.actor_id == _alpha, "NPC query chapter state profile mismatch");
        m2_npc_smoke_assert(array_length(_query_state.goals) == 3, "NPC query chapter state goals mismatch");
        m2_npc_smoke_assert(array_length(_query_state.grievances) == 1, "NPC query chapter state grievances mismatch");
        m2_npc_smoke_assert(array_length(_query_state.fleet_orders) == 5, "NPC query chapter state fleet orders mismatch");
        m2_npc_smoke_assert(array_length(_query_state.offscreen_actions) == 2, "NPC query chapter state off-screen actions mismatch");
        var _summary = npc_chapter_query_summary(_alpha);
        m2_npc_smoke_assert(_summary.goal_count == 3 && _summary.grievance_count == 1 && _summary.fleet_order_count == 5, "Chapter summary counts mismatch");
        m2_npc_smoke_assert(_summary.dominant_faction == "reformists", "Chapter summary dominant faction mismatch");
        var _ranking = npc_query_autonomy_ranking();
        m2_npc_smoke_assert(_ranking[0] == _alpha && _ranking[1] == _beta, "Autonomy ranking active list mismatch");
        var _ranking_all = npc_query_autonomy_ranking(false);
        m2_npc_smoke_assert(array_length(_ranking_all) == 2, "Autonomy ranking all list mismatch");

        m2_npc_smoke_assert(npc_chapter_registry_destroy(_beta), "Chapter destroy failed");
        m2_npc_smoke_assert(!npc_chapter_registry_destroy(_beta), "Chapter destroyed twice");
        var _beta_destroyed = npc_chapter_registry_get(_beta);
        m2_npc_smoke_assert(_beta_destroyed.status == POLITICAL_STATUS_DESTROYED && is_real(_beta_destroyed.destroyed_turn), "Destroyed profile tombstone mismatch");
        var _beta_actor = actor_registry_get(_beta);
        m2_npc_smoke_assert(_beta_actor.status == POLITICAL_STATUS_DESTROYED && is_real(_beta_actor.destroyed_turn), "Destroyed actor tombstone mismatch");
        m2_npc_smoke_assert(array_length(npc_chapter_query_list()) == 2, "Tombstoned Chapter disappeared from all query list");
        var _active_after_destroy = npc_chapter_query_list(true);
        m2_npc_smoke_assert(array_length(_active_after_destroy) == 1 && _active_after_destroy[0] == _alpha, "Active query list included tombstone");
        m2_npc_smoke_assert(npc_chapter_query_summary(_beta).status == POLITICAL_STATUS_DESTROYED, "Tombstone summary status mismatch");
        var _destroyed_rejected = false;
        try {
            npc_goal_create(_beta, "raid", 10);
        } catch (_error) {
            _destroyed_rejected = true;
        }
        m2_npc_smoke_assert(_destroyed_rejected, "Destroyed Chapter accepted a new goal");

        var _off_progress = npc_goal_get(_goal_home).progress;
        var _turn_two_actions = npc_offscreen_turn(_future_turn + 1);
        m2_npc_smoke_assert(array_length(_turn_two_actions) == 1, "Off-screen turn processed a destroyed Chapter");
        m2_npc_smoke_assert(npc_goal_get(_goal_home).progress == _off_progress + 5, "Second off-screen turn did not advance the active goal");
        m2_npc_smoke_assert(array_length(npc_offscreen_list(_beta, _future_turn + 1)) == 0, "Destroyed Chapter received a second off-screen action");
        m2_npc_smoke_assert(array_length(npc_offscreen_list(_alpha)) == 2, "Alpha off-screen list after two turns mismatch");

        var _chapter_payload = npc_chapter_persistence_serialize();
        var _chapter_keys = struct_get_names(_chapter_payload.npc_chapters);
        m2_npc_smoke_assert(array_length(_chapter_keys) == 2 && _chapter_keys[0] == _alpha && _chapter_keys[1] == _beta, "Chapter snapshot keys were not sorted");
        m2_npc_smoke_assert(array_length(_chapter_payload.npc_goals) == 3, "Chapter snapshot goals count mismatch");
        m2_npc_smoke_assert(array_length(_chapter_payload.npc_grievances) == 1, "Chapter snapshot grievances count mismatch");
        m2_npc_smoke_assert(array_length(_chapter_payload.npc_fleet_orders) == 5, "Chapter snapshot fleet orders count mismatch");
        m2_npc_smoke_assert(array_length(_chapter_payload.npc_offscreen_log) == 3, "Chapter snapshot off-screen log count mismatch");
        var _autonomy_payload = npc_autonomy_persistence_serialize();
        m2_npc_smoke_assert(struct_exists(_autonomy_payload, "npc_goals") && struct_exists(_autonomy_payload, "npc_grievances"), "Autonomy snapshot missing collections");
        m2_npc_smoke_assert(struct_exists(_autonomy_payload, "npc_fleet_orders") && struct_exists(_autonomy_payload, "npc_offscreen_log"), "Autonomy snapshot missing log collections");

        var _chapter_json = json_stringify(_chapter_payload);
        var _chapter_parsed = json_parse(_chapter_json);
        var _dest = political_state_clone_plain(political_state_get(), "M2 Smoke destination");
        _dest.npc_chapters = {};
        _dest.npc_goals = [];
        _dest.npc_grievances = [];
        _dest.npc_fleet_orders = [];
        _dest.npc_offscreen_log = [];
        var _restored = npc_chapter_persistence_deserialize(_chapter_parsed, _dest);
        m2_npc_smoke_assert(array_length(struct_get_names(_restored.npc_chapters)) == 2, "Chapter deserialize lost profiles");
        m2_npc_smoke_assert(_restored.npc_chapters.smoke_chapter_alpha.display_name == "Smoke Alpha Updated", "Chapter deserialize profile mismatch");
        m2_npc_smoke_assert(_restored.npc_chapters.smoke_chapter_alpha.internal_politics.dominant_faction == "reformists", "Chapter deserialize internal politics mismatch");
        m2_npc_smoke_assert(_restored.npc_chapters.smoke_chapter_alpha.leader.leader_id == _new_leader.leader_id, "Chapter deserialize leader mismatch");
        m2_npc_smoke_assert(_restored.npc_chapters.smoke_chapter_beta.status == POLITICAL_STATUS_DESTROYED, "Chapter deserialize tombstone mismatch");
        m2_npc_smoke_assert(array_length(_restored.npc_goals) == 3 && array_length(_restored.npc_grievances) == 1, "Chapter deserialize goal or grievance count mismatch");
        m2_npc_smoke_assert(array_length(_restored.npc_fleet_orders) == 5 && array_length(_restored.npc_offscreen_log) == 3, "Chapter deserialize order or log count mismatch");
        _restored.npc_chapters.smoke_chapter_alpha.display_name = "Mutated Restored";
        m2_npc_smoke_assert(npc_chapter_registry_get(_alpha).display_name == "Smoke Alpha Updated", "Chapter deserialize aliased the live state");
        m2_npc_smoke_assert(political_state_validate(_restored, "M2 smoke deserialized destination"), "Deserialized destination failed validation");

        var _cleared = political_state_clone_plain(political_state_get(), "M2 Smoke clear destination");
        npc_chapter_persistence_deserialize({}, _cleared);
        m2_npc_smoke_assert(array_length(struct_get_names(_cleared.npc_chapters)) == 0 && array_length(_cleared.npc_goals) == 0, "M1-only deserialize did not clear M2 collections");

        var _autonomy_json = json_stringify(_autonomy_payload);
        var _autonomy_parsed = json_parse(_autonomy_json);
        var _autonomy_dest = political_state_clone_plain(political_state_get(), "M2 Smoke autonomy destination");
        _autonomy_dest.npc_goals = [];
        _autonomy_dest.npc_grievances = [];
        _autonomy_dest.npc_fleet_orders = [];
        _autonomy_dest.npc_offscreen_log = [];
        npc_autonomy_persistence_deserialize(_autonomy_parsed, _autonomy_dest);
        m2_npc_smoke_assert(array_length(_autonomy_dest.npc_goals) == 3 && array_length(_autonomy_dest.npc_grievances) == 1, "Autonomy deserialize goal or grievance count mismatch");
        m2_npc_smoke_assert(array_length(_autonomy_dest.npc_fleet_orders) == 5 && array_length(_autonomy_dest.npc_offscreen_log) == 3, "Autonomy deserialize order or log count mismatch");

        var _save_snapshot = political_save_prepare(political_state_get(), _base_turn);
        var _save_json = json_stringify(_save_snapshot);
        var _save_parsed = json_parse(_save_json);
        political_load_from_game_save({ Political: _save_parsed });
        var _loaded = political_state_get();
        m2_npc_smoke_assert(array_length(struct_get_names(_loaded.npc_chapters)) == 2, "Full load lost NPC Chapters");
        m2_npc_smoke_assert(_loaded.npc_chapters.smoke_chapter_alpha.display_name == "Smoke Alpha Updated", "Full load Chapter profile mismatch");
        m2_npc_smoke_assert(_loaded.npc_chapters.smoke_chapter_alpha.internal_politics.dominant_faction == "reformists", "Full load internal politics mismatch");
        m2_npc_smoke_assert(_loaded.npc_chapters.smoke_chapter_beta.status == POLITICAL_STATUS_DESTROYED, "Full load tombstone mismatch");
        m2_npc_smoke_assert(array_get(npc_chapter_list(), 0) == _alpha, "Loaded Chapter query list mismatch");
        m2_npc_smoke_assert(array_length(npc_goal_list(_alpha)) == 3, "Loaded goal query mismatch");
        m2_npc_smoke_assert(array_length(npc_offscreen_list(_alpha)) == 2, "Loaded off-screen query mismatch");
        m2_npc_smoke_assert(political_state_validate(_loaded, "M2 smoke full JSON roundtrip"), "Full JSON roundtrip state failed validation");
    } catch (_error) {
        global.political_state = _saved_state;
        throw _error;
    }

    global.political_state = _saved_state;
    return "M2 NPC SMOKE: PASS";
}

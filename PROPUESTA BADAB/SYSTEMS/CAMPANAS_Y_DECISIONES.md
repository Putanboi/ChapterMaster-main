# Campaigns, Events, and Decisions

Status: `PROPOSED`
Scope: persistent narrative arcs, reusable event templates, deadlines, branching choices, and
consequences.

## 1. Problem

The current game has several event mechanisms with different purposes:

- `scripts/scr_random_event/scr_random_event.gml` selects weighted incidents and applies mostly
  hardcoded effects.
- `scripts/scr_event_code/scr_event_code.gml` stores timed structs and resolves them through a
  central chain of event IDs.
- `scripts/Problem/Problem.gml` and `scripts/PlanetProblem/PlanetProblem.gml` support local
  persistent problems with timers, stages, and resolution.
- `scripts/scr_quest/scr_quest.gml` stores a limited list of named missions with faction and expiry.
- `scripts/scr_audience/scr_audience.gml` and popup choices provide interaction, but do not own
  durable decision state.

These mechanisms are useful, but none can coordinate a multi-year crisis with conditions, phases,
multiple actors, persistent choices, delayed consequences, and deterministic recovery after a save.

## 2. Design goals

- Separate authored content from execution logic.
- Distinguish incidents, campaign events, and war arcs.
- Keep decisions persistent independently of their popup.
- Support deadlines, prerequisites, default outcomes, and branch conditions.
- Apply consequences exactly once.
- Allow local problems and random incidents to feed a larger campaign without becoming coupled to
  its implementation.
- Author a reusable crisis without writing a new central `switch` case.
- Make the same state, seed, and player choices reproduce the same campaign history.

## 3. Non-goals

- Replacing every current random event in one release.
- Allowing arbitrary code in serialized campaign definitions.
- A visual campaign editor in the first implementation.
- Generating campaign dialogue mechanically.
- Letting narrative events secretly override simulation results.
- One universal event structure for every scale of interaction.

## 4. Event hierarchy

| Level | Purpose | Example |
| --- | --- | --- |
| Fact | Durable, queryable statement about the world. | `astral_claws.withheld_tithe`. |
| Incident | Short, mostly local consequence or encounter. | A fleet raid or equipment failure. |
| Campaign event | A bounded political or military situation with phases. | A Chapter's refusal to obey an order. |
| Decision | One pending choice with deadline and outcomes. | Support, reject, or mediate a Chapter. |
| War arc | A multi-conflict campaign with changing participants and outcomes. | A sector-wide civil war. |
| Campaign instance | Runtime state of one activated arc. | The active Badab-like crisis in a save. |

The hierarchy separates content scale from runtime ownership. A war arc can contain several campaign
events and conflicts. A campaign event can create decisions and local problems. An incident can
produce a fact consumed by a campaign event.

## 5. Fact and flag store

Facts should use stable keys and simple values.

```gml
{
    key: "astral_claws.withheld_tithe",
    scope: "actor",
    actor_id: "astral_claws",
    value: true,
    turn: 84,
    public: true,
    source: "decision_17",
}
```

Fact scopes:

- Global.
- Actor.
- Relation.
- Conflict.
- Front.
- Planet or system.
- Campaign instance.

Facts should support queries by scope and key. A campaign definition should not need to know how
the fact was created beyond a stable contract.

## 6. Campaign definition

A campaign definition is immutable authored data.

```gml
{
    campaign_id: "chapter_schism",
    version: 1,
    display_name: "A Chapter Divided",
    start_conditions: [
        { condition: "actor_standing_at_least", actor_id: "player", dimension: "imperium", value: 40 },
    ],
    activation_policy: "single_instance",
    priority: 50,
    cooldown_turns: 0,
    phases: [
        {
            phase_id: "ultimatum",
            enter_effects: [
                { effect: "schedule_decision", decision_id: "ultimatum_response" },
            ],
            exit_conditions: [
                { condition: "decision_resolved", decision_id: "ultimatum_response" },
            ],
        },
    ],
    decisions: [],
}
```

Definitions must not contain functions, methods, object instances, or direct references to runtime
structs. They reference registered condition and effect IDs.

## 7. Campaign instance

```gml
{
    instance_id: "campaign_instance_17",
    campaign_id: "chapter_schism",
    status: "active",
    current_phase: "ultimatum",
    started_turn: 88,
    last_evaluated_turn: 88,
    facts: [],
    counters: {},
    decision_ids: [],
    conflict_ids: [],
    completed_turn: -1,
    outcome: "",
}
```

The instance owns mutable state. The definition remains immutable and reusable.

## 8. Campaign phases

A phase is a narrative or operational state within an instance.

Phase fields:

- `phase_id`.
- Entry conditions.
- Entry effects.
- Active conditions.
- Exit conditions.
- Triggers.
- Allowed decision IDs.
- Optional conflict or front bindings.
- Next-phase transitions.

A phase can have multiple exit conditions and explicit transitions. There should be no implicit
"next phase" unless the definition declares it.

### Phase outcomes

A campaign can end through explicitly declared outcomes:

- Resolution through player action.
- Resolution through actor action.
- Timeout.
- Actor or target destroyed.
- Conflict resolved.
- Required target no longer valid.
- Crisis superseded by another campaign.
- Unavoidable collapse.

## 9. Trigger model

Triggers should be data-driven and evaluated at a documented point in the turn.

Trigger kinds:

- `turn_started`.
- `turn_ended`.
- `phase_entered`.
- `decision_resolved`.
- `fact_set`.
- `relation_changed`.
- `actor_status_changed`.
- `conflict_event`.
- `front_resolved`.
- `obligation_due`.
- `shortage_started`.
- `random_roll`.

A trigger record:

```gml
{
    trigger_id: "tithe_refusal_pressure",
    event: "fact_set",
    every: 1,
    conditions: [
        { condition: "fact_is", key: "astral_claws.withheld_tithe", value: true },
    ],
    actions: [
        { effect: "add_grievance", actor_id: "astral_claws", target_id: "imperium", key: "tithe_dispute" },
    ],
}
```

`every` means evaluation cadence, not a random chance. If probabilistic content is needed, it
should use an explicit deterministic roll effect with a seed and operation ID.

## 10. Decision model

A decision is a persistent choice.

```gml
{
    decision_id: "ultimatum_response_01",
    instance_id: "campaign_instance_17",
    title: "The Chapter's Ultimatum",
    body_key: "decision.ultimatum.body",
    recipient_actor_id: "player",
    opened_turn: 88,
    deadline_turn: 91,
    status: "pending",
    blocking: true,
    options: [
        {
            option_id: "accept",
            label_key: "decision.ultimatum.accept",
            requirements: [
                { condition: "resource_at_least", resource: "requisition", value: 100 },
            ],
            effects: [
                { effect: "transfer_resource", from_actor: "player", to_actor: "chapter", resource: "requisition", amount: 100 },
                { effect: "alter_relation", from_actor: "chapter", to_actor: "player", dimension: "trust", value: 15 },
            ],
        },
        {
            option_id: "reject",
            label_key: "decision.ultimatum.reject",
            requirements: [],
            effects: [
                { effect: "add_grievance", actor_id: "chapter", target_id: "player", key: "refused_recognition" },
            ],
        },
    ],
    default_option: "reject",
    selected_option: "",
    resolved_turn: -1,
    operation_id: "",
}
```

Decision statuses:

- `pending`.
- `resolved`.
- `expired`.
- `cancelled`.
- `superseded`.

### Blocking decisions

A blocking decision should pause relevant simulation until resolved or expired. Non-blocking
decisions can resolve in the background.

The first implementation should allow only one blocking decision at a time to avoid a stack of
modal interruptions. Other urgent decisions can wait in an inbox with visible deadlines.

### Requirements

Options can be unavailable because of:

- Resources.
- Relation dimensions.
- Actor status.
- Previous decisions.
- Treaty or obligation state.
- Legal status.
- Required equipment or force.
- Knowledge or intelligence.

The UI should explain why an unavailable option cannot be selected without exposing hidden numeric
formulas.

### Default and expiry

When a decision expires, the configured default outcome applies. If no default is valid, the
decision must fail loudly during definition validation.

Expiration should occur at one documented point in the turn, before new random events or campaign
actions can alter the situation that the decision was meant to address.

## 11. Effect registry

Campaign definitions reference registered effects.

```gml
{
    effect: "alter_relation",
    from_actor: "player",
    to_actor: "chapter",
    dimension: "trust",
    value: 15,
}
```

Core effect categories:

- Set or clear a fact.
- Alter a relation dimension.
- Add, resolve, or escalate a grievance.
- Create, fulfill, dispute, or break an obligation.
- Transfer resources.
- Commit or release force.
- Change actor status or legal status.
- Start, suspend, or resolve a conflict.
- Create, modify, or resolve a front.
- Schedule a decision.
- Schedule a campaign event.
- Emit a log entry or rumor.
- Change campaign phase.
- Start, cancel, or complete a campaign.
- Apply a local `PlanetProblem` mission.
- Trigger a diplomatic negotiation.

Every effect must declare:

- A stable effect ID.
- Parameter schema.
- Whether it is idempotent.
- Whether it requires an actor, location, or conflict.
- What authoritative state it mutates.

Effects that can fire more than once need an operation ID or a durable applied-operation record.
Resource transfers, decisions, and treaty changes should always be idempotent by default.

## 12. Condition registry

Conditions should use registered IDs with typed parameters.

Core conditions:

- Fact equals, exists, or does not exist.
- Relation dimension at least, at most, or changed.
- Actor status equals.
- Actor legal status equals.
- Resource at least or below.
- Decision pending or resolved.
- Conflict active, suspended, or resolved.
- Front at a state or location.
- Obligation due, overdue, or disputed.
- Shortage active.
- Treaty active or broken.
- Goal progress or deadline.
- Random result.

Conditions should be side-effect free. A condition that changes state belongs in an effect.

## 13. Director

The campaign director orchestrates campaigns, decisions, conflicts, and fronts. It should not own
the detailed rules of those systems.

Recommended responsibilities:

- Evaluate campaign activation.
- Advance campaign phases.
- Evaluate triggers.
- Resolve expired decisions once.
- Dispatch effects to the owning system.
- Ask the conflict system to resolve fronts.
- Coordinate actor deliberation.
- Generate logs and rumors.
- Enforce the authoritative turn order.

The director may own a scheduler for periodic trigger evaluation, but it should not duplicate
campaign state inside the director.

## 14. Turn order

A documented order is part of the design.

1. Load or reconstruct state.
2. Resolve committed expirations, including expired decisions, and apply already-scheduled facts.
3. Evaluate campaign activation.
4. Let actors deliberate and commit actions.
5. Update conflict participation and commitments.
6. Resolve fronts.
7. Apply conflict and campaign consequences.
8. Evaluate campaign triggers and phase transitions.
9. Generate logs, rumors, and summaries.
10. Recalculate economy and loyalty consequences.
11. Run legacy event and problem systems according to their compatibility rules.
12. Complete the player turn.

The exact placement of legacy random events may vary when the approved target turn design requires
it. Any intentional difference must be documented, and the new system must not allow a random
event and a crisis to mutate the same state concurrently.

## 15. Incident compatibility

Existing random events can remain as incidents. A campaign can consume a legacy incident when it
produces a recognized fact or effect.

Examples:

- A legacy succession event sets `planet.sucession.started`.
- A campaign event triggers when that fact exists.
- The campaign owns the larger political consequences.
- The legacy event remains unaware of the campaign.

Conversely, a campaign can create a local `PlanetProblem` when a detailed mission is required.
The front or conflict owns strategic control; the problem owns the local mission experience.

## 16. Authoring workflow

Campaign content should be authored as data and validated before release.

Minimum tooling:

- Definition validator for missing IDs, invalid parameters, duplicate IDs, unreachable decisions,
  missing effects, and missing default options.
- Inspector showing active campaigns, phase, decisions, facts, and linked conflicts.
- Trigger debugger showing the evaluated condition and the reason it failed.
- Effect log showing operation ID, source, target, and mutations.
- Forced phase and forced decision tools in development builds.
- Seed and RNG state display.
- Export of a campaign's chronological state for regression comparison.

Content should use localization keys rather than embedded prose where practical.

## 17. Example reusable template: Chapter schism

A generic template could include:

### Start conditions

- A Chapter has unresolved grievances.
- Its institutional loyalty or legitimacy is below a threshold.
- A successor or dispute creates internal pressure.

### Phases

1. `grievance_accumulates`.
2. `imperial_ultimatum`.
3. `private_negotiation`.
4. `coalition_pressure`.
5. `secession_or_compromise`.

### Decisions

- Offer compensation or recognition.
- Demand obedience.
- Support a reformist faction.
- Support a separatist faction.
- Expose the Chapter's weaknesses.
- Attempt to mediate another dispute.
- Ignore the dispute.

### Outcomes

- Reconciliation with restored legitimacy.
- Limited autonomy.
- Unrecognized autonomy.
- Open secession.
- Excommunication and purge.
- Chapter destruction or succession.
- Player-sponsored regime.

The template should define mechanics and hook points. Names, lore, dialogue, and specific canon
belong to authored content.

## 18. Acceptance criteria

- A campaign definition can be validated without running the game.
- A campaign instance survives save/load with phase, facts, counters, decisions, and linked IDs.
- A decision survives save/load with options, requirements, deadline, and selected state intact.
- An expired decision applies its default outcome exactly once.
- A repeated trigger cannot duplicate a transfer, decision, treaty, or fact.
- A random incident can produce a fact that activates a campaign event.
- A campaign event can create a local `PlanetProblem` without duplicating strategic control.
- Two campaign instances with different IDs can run in parallel without sharing mutable state.
- An invalid effect, missing actor, missing default option, or duplicate ID fails validation.
- The same seed, state, and choices reproduce the same phases, decisions, and consequences.
- Existing random events and delayed events continue to function through explicit integration, and
  intentional differences are documented.

## 19. Open questions

- Should campaign definitions live in JSON, INI, GML constructors, or a combination?
- Should a campaign be able to subscribe to a domain event bus, or should it poll stable state?
- How many concurrent campaign instances are acceptable in a normal game?
- Which decisions should block the turn, and which can remain in an inbox?
- How should timeout defaults be authored when several outcomes are plausible?
- Should a campaign be allowed to create another campaign, or only schedule an event that does so?
- What player-facing calendar is needed for deadlines?
- How much authored prose is required for each reusable template?
- Should a random event be able to delay an active campaign, or should campaigns ignore incidental
  events?
- How should conditional content be localized without bloating every campaign definition?

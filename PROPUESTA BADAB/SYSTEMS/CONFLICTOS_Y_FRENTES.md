# Conflicts and Fronts

Status: `PROPOSED`
Scope: multi-party conflicts, fronts, siege, supply, control, resolution, and postwar effects.

## 1. Problem

The current game expresses broad hostility with `obj_controller.faction_status[faction]`, including
values such as `"War"`. Territory is primarily represented by `p_owner[eFACTION]` and a
system-level owner derived by `scr_star_ownership()`. Local persistent problems exist in
`scripts/Problem/Problem.gml` and `scripts/PlanetProblem/PlanetProblem.gml`, including the War of
Succession, but they do not represent two or more strategic actors fighting over a location.

A Badab-like crisis requires a war to be a persistent, multi-party object. It must support neutral
participants, temporary coalitions, changes of allegiance, several simultaneous fronts, sieges,
blockades, negotiated settlements, and consequences that survive the conflict.

## 2. Design goals

- Model a conflict as an N-party strategic object.
- Separate relationships, formal treaties, and participation in a specific war.
- Separate legal ownership, current control, and occupation.
- Resolve off-screen fronts in aggregate while allowing tactical materialization when appropriate.
- Support more than two alignments and actors that are not aligned.
- Allow actors to enter, leave, switch sides, mediate, or sponsor a third party.
- Make wars resolve through explicit conditions rather than a single war-score threshold.
- Preserve existing `eFACTION` behavior through a controlled adapter.
- Reuse `PlanetProblem` for local missions without confusing it with a strategic front.

## 3. Non-goals

- Rewriting tactical combat in the first implementation.
- Replacing `eFACTION` throughout the game.
- Simulating every fleet movement inside a front.
- Requiring two Chapters with the same `faction_ref` to fight tactically in the first slice.
- Modeling every legal dispute and imperial institution as a separate war.
- Making every historical conflict a unique special-case object.

## 4. State ownership

| Object | Authoritative state |
| --- | --- |
| `Conflict` | Participants, alignments, objectives, fronts, phase, victory conditions, resolution. |
| `Front` | Forces, supply, fortification, morale, siege progress, state, outcome. |
| Planet | Recognized actor owner, control state, occupant, supply and disruption. |
| `Relation` | Durable directed opinion, trust, fear, respect, affinity, hostility, tension, and confidence. |
| `Obligation` | Durable debtor, creditor, amount, deadline, status, and breach consequences. |
| `Grievance` | Durable cause, holder, target, severity, publicity, and resolution state. |
| `Treaty` | Formal agreement, parties, terms, duration, and compliance state. |
| `Campaign` | Narrative progression and decisions related to one or more conflicts. |

The event log is a projection for the player. It must never become the source of truth for control,
war membership, or victory.

## 5. Conflict model

```gml
{
    conflict_id: "badab_war",
    display_name: "The Badab War",
    status: "active",
    cause: "tithe_dispute",
    alignments: [
        { alignment_id: "imperial", name: "Imperial loyalists", status: "active" },
        { alignment_id: "secessionists", name: "Secessionist Chapters", status: "active" },
        { alignment_id: "neutral", name: "Unaligned", status: "active" },
    ],
    participants: [
        {
            actor_id: "player",
            alignment_id: "neutral",
            status: "active",
            joined_turn: 88,
            commitment: "none",
        },
        {
            actor_id: "astral_claws",
            alignment_id: "secessionists",
            status: "active",
            joined_turn: 82,
            commitment: "homeworld_defense",
        },
    ],
    objectives: [],
    fronts: [],
    victory_conditions: [],
    resolution: {},
    started_turn: 80,
    resolved_turn: -1,
}
```

### Conflict statuses

- `latent`: causes and actors exist, but hostilities have not begun.
- `active`: fronts and political operations are running.
- `suspended`: active hostilities have paused, perhaps during a truce.
- `resolved`: the conflict ended under a defined condition.
- `collapsed`: participants or conditions required to continue no longer exist.

A conflict remains as historical state after resolution.

## 6. Alignments and participants

The number of alignments must be variable. A strict `side_a` and `side_b` model cannot represent
neutral actors, mediators, proxies, or actors cooperating differently in different theaters.

Participant statuses:

- `active`.
- `inactive`: temporarily unable or unwilling to participate.
- `withdrawn`.
- `defeated`.
- `expelled`.
- `destroyed`.

A participant can change `alignment_id` without rewriting history. Each change records the turn,
reason, previous alignment, new alignment, and any treaty or commitment affected.

### Coalition cohesion

An alignment can have a cohesion value derived from:

- Shared enemies.
- Shared leadership or patron.
- Mutual benefit.
- Binding treaties.
- Compatible goals.
- Recent betrayals.

Low cohesion increases the chance that members leave, bargain separately, or switch sides. It should
not silently alter another participant's alignment.

## 7. Objectives

Objectives give participants strategic reasons to act.

```gml
{
    objective_id: "hold_badab_primaris",
    actor_id: "astral_claws",
    alignment_id: "secessionists",
    kind: "control_location",
    location_id: "system_badab_primaris",
    status: "contested",
    priority: 90,
    completion: "control",
}
```

Objective kinds:

- Hold or capture a location.
- Protect a homeworld.
- Secure a successor or leader.
- Destroy or neutralize a named actor.
- Recover gene-seed or an artifact.
- Establish recognition or autonomy.
- Escort a convoy or expedition.
- Break a blockade.
- Survive until a deadline.
- Prevent another objective.
- Fulfill a treaty obligation.

Objective completion should be derived from authoritative state. It should not be manually edited.

## 8. Conflict phase

A conflict can expose a coarse phase to the player:

- `tension`: diplomatic crisis without general hostilities.
- `mobilization`: forces gather, embargoes begin, and commitments form.
- `open_war`: active fronts and full wartime operations.
- `attrition`: supply and reserves dominate.
- `decision`: a settlement, succession, capitulation, or negotiated peace is being negotiated.
- `aftermath`: consequences and reconstruction.

The phase is derived from state or explicitly advanced by policy. It is not a second copy of
front state.

## 9. Front model

A front is an operational struggle at a stable location within a conflict.

```gml
{
    front_id: "badab_front_primaris",
    conflict_id: "badab_war",
    location_id: "system_badab_primaris",
    planet_index: 2,
    status: "active",
    sides: [
        {
            alignment_id: "imperial",
            actor_forces: [
                { actor_id: "fire_hawks", strength: 70, supply: 80 },
            ],
        },
        {
            alignment_id: "secessionists",
            actor_forces: [
                { actor_id: "astral_claws", strength: 85, supply: 90 },
            ],
        },
    ],
    fortification: 65,
    local_support: 20,
    siege_turns: 0,
    last_result: {},
    created_turn: 92,
}
```

A front should use a stable `location_id`, not only a generated system name. The current map has
stable object IDs at runtime and serialized star data, but the save contract must define a durable
location key before fronts can be persisted safely.

### Front statuses

- `forming`.
- `active`.
- `contested`.
- `besieged`.
- `blockaded`.
- `awaiting_tactical_resolution`.
- `stalemate`.
- `captured`.
- `withdrawn`.
- `resolved`.

### Front outcome

A front should support outcomes beyond capture:

- Attacker captures the location.
- Defender holds the location.
- Attacker withdraws.
- Both sides disengage.
- A negotiated transfer occurs.
- The location is destroyed.
- The front remains a stalemate.
- The conflict is suspended.

## 10. Territory model

Planet control needs three distinct concepts.

### Recognized ownership

`p_owner_actor` identifies the actor recognized as owner.

### Compatibility ownership

`p_owner[eFACTION]` remains the tactical and legacy projection of the recognized owner's
`faction_ref`.

### Current control

`p_control_state` indicates whether the location is controlled, contested, occupied, blockaded,
besieged, or destroyed.

The occupancy model should also allow an occupier distinct from the recognized owner. A recognized
Chapter can lose effective control while another actor occupies the world.

A single transfer adapter should update all related fields atomically. Direct legacy writes to
`p_owner` must either route through that adapter or be explicitly reconciled.

## 11. Strategic resolution

### Inputs

Each front resolution should use explicit inputs:

- Committed strength by actor.
- Supply and logistics factor.
- Fortification.
- Equipment or capability modifiers.
- Local support.
- Morale and cohesion.
- Recent exhaustion.
- Commitment and treaty obligations.
- Command and leadership traits.
- Environmental or campaign modifiers.

### Outputs

A resolution should produce:

- A front outcome.
- Losses or exhaustion by actor.
- Supply and morale changes.
- Control changes.
- New facts and grievances.
- A concise explanation for the log.
- Optional tactical materialization requirements.

The exact formula is a balance decision. It should be deterministic and testable, and it should
avoid implying precision the player does not have.

### Battle report style

A useful strategic report is:

```text
Badab Primaris: Siege continues.
Astral Claws committed 82 strength with 74 supply.
Fire Hawks retained 48 strength, 51 supply, and 61 fortification.
Local support and recent exhaustion slightly favored the attackers.
No control changed this turn.
```

This gives the player causal information without raw probability percentages.

## 12. Tactical materialization

When the player is present, a front can enter `awaiting_tactical_resolution`.

1. Aggregate resolution is deferred for that front.
2. The existing combat context receives optional `actor_id` values.
3. The tactical result is converted into a strategic fact.
4. The director consumes that fact once and resumes aggregate resolution.

The tactical system may continue to use `eFACTION` for sprites and legacy setup in the first
implementation. This creates a known limitation: two actors with the same `faction_ref` may not
share actor-specific tactical visuals or rosters until that boundary is extended.

If the player retreats, withdrawal must be an explicit result. The director must not later treat
the front as if the tactical battle occurred.

## 13. Off-screen simulation

Off-screen actors should deliberate before fronts resolve.

Recommended actor action cycle:

1. Evaluate active goals and current conflict state.
2. Select a feasible political or military action.
3. Commit forces, resources, or negotiating positions.
4. Update conflict participation and commitments.
5. Allow fronts to resolve using the new commitments.

Actors may:

- Reinforce a front.
- Withdraw from a front.
- Open or break a blockade.
- Protect a homeworld.
- Transfer supplies.
- Mediate or propose peace.
- Change alignment.
- Sponsor a proxy.
- Raid a weaker side.
- Defend an ally.
- Preserve forces for another objective.

Simulation cadence can vary. Immediate commitments and deadlines should resolve each turn. Longer
goals can update every three to six turns. The first slice needs only per-turn behavior.

## 14. Peace and settlement

A conflict can end through:

- Victory by one alignment.
- Mutual exhaustion and withdrawal.
- Negotiated peace.
- Separate peace.
- A negotiated settlement with territorial or political terms.
- Collapse of a participant.
- A mediator forcing a settlement.
- A campaign condition ending the crisis.

A settlement is a treaty or set of durable facts. It can include:

- Territory returned or recognized.
- Prisoners exchanged.
- Reparations.
- Mutual non-aggression.
- Access or trade rights.
- Recognition of autonomy.
- Removal of a leader or successor.
- Restrictions on military expansion.
- Release of prisoners or gene-seed.
- Public apology.
- Guarantees or oversight.

Diplomacy resolves the political terms. The conflict then applies the accepted settlement atomically.

## 15. Postwar consequences

On resolution, the director should:

- Transfer or recognize territory.
- End or suspend fronts.
- Apply casualties, exhaustion, and shortages.
- Settle or persist debts and reparations.
- Update relations, trust, legitimacy, and grievances.
- Resolve or fail treaty obligations.
- Apply actor legal status and autonomy changes.
- Create veterans, casualties, relics, or trauma where appropriate.
- Generate rumors and records.
- Preserve the conflict for future campaign references.

A defeat should not be a single negative number. It should alter capability, legitimacy, political
alignment, and future choices.

## 16. Relationship, treaty, and conflict separation

The three systems must remain distinct:

- A relation can be hostile without war.
- A treaty can exist without active hostilities.
- Actors can share a conflict alignment for temporary reasons.
- A separate peace can exist while another conflict continues.
- Ending a conflict does not automatically reset opinion or forgive a betrayal.

## 17. Content templates

A reusable conflict template should contain:

- Cause conditions.
- Candidate actors.
- Alignment rules.
- Initial fronts.
- Escalation triggers.
- Common diplomatic choices.
- Reinforcement rules.
- Possible withdrawals and defections.
- Victory, stalemate, and settlement conditions.
- Standard postwar effects.

Possible templates:

- `chapter_schism`.
- `succession_crisis`.
- `fleet_raid`.
- `failed_parlay`.
- `honour_defection`.
- `xenos_opportunism`.
- `planetary_siege`.
- `imperial_censure`.
- `proxy_intervention`.
- `resource_dispute`.

Templates provide reusable mechanics. They should not prescribe a single canonical narrative.

## 18. Acceptance criteria

- A conflict supports two or more named alignments and a neutral participant.
- A participant can enter, withdraw, switch alignment, and be expelled without losing history.
- A front can last several turns and resolve through capture, withdrawal, stalemate, or settlement.
- Supply and fortification can change the outcome without a hidden tactical battle.
- A location can have a recognized owner different from its effective occupier.
- `p_owner_actor` and `p_owner` remain synchronized through one transfer path.
- A front can await a tactical result and consume that result exactly once.
- A negotiated settlement changes territory, relations, treaties, and postwar state.
- A conflict can end in stalemate or negotiated peace, not only total victory.
- Off-screen actors can alter commitments, supplies, or alignment before front resolution.
- Existing `PlanetProblem` missions continue to function beside strategic fronts.
- Existing faction wars, battles, fleets, and random events continue to function.
- A conflict and all fronts survive save/load with stable IDs and intact history.

## 19. Open questions

- Should ownership and control live on the planet, on the front, or both with a strict projection rule?
- Which locations can host multiple simultaneous fronts from different conflicts?
- When should an actor be allowed to enter a conflict after it began?
- How should coalition cohesion be calculated and displayed?
- How much of a front is resolved in aggregate before tactical combat is expected?
- Should mediation be a participant role, a separate actor, or a treaty effect?
- Can conflicts end in an indefinite suspension without full resolution?
- Should peace create a new conflict definition if it can relapse?
- How should territorial control by two Chapters with the same `faction_ref` appear on the current map?
- Which victory conditions are shared across templates, and which are campaign-specific?

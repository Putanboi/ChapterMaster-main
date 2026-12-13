# Save Versioning, Migration, and Determinism

Status: `PROPOSED`
Scope: schema versioning, serialization, reconstruction, deterministic ordering, and migration.

## 1. Problem

The current save system serializes simple controller fields and star properties, then reconstructs
runtime objects separately. `copy_serializable_fields()` explicitly skips structs and methods.
The controller's `serialize()` method also excludes runtime functions. Random event state and the
event log have separate handling.

This structure is appropriate for the current game but cannot automatically persist a political
actor registry, relation graph, negotiations, conflicts, fronts, campaign instances, obligations,
or multi-dimensional economic state. A Badab-like crisis can be active for many turns and can
contain a pending decision when the player saves.

The new systems must treat persistence and determinism as part of their first vertical slice, not
as cleanup after the feature works.

## 2. Design goals

- Persist every authoritative actor, relation, conflict, front, campaign, decision, and obligation.
- Reconstruct runtime methods from stable IDs after loading.
- Keep each explicitly supported legacy save shape readable through a reviewed migration path.
- Version the new state independently from the product version.
- Fail loudly on unsupported or corrupt state.
- Reproduce the same result from the same state, seed, and player inputs.
- Avoid changing the legacy global random sequence from new systems.
- Support future schema migrations without editing every old save by hand.

## 3. Non-goals

- Serializing live GameMaker instances or methods.
- Preserving object identity across a save/load cycle.
- Guaranteeing identical prose generation when authored text is selected randomly.
- Rewriting the entire existing save system.
- Persisting every transient UI object.
- Making external assets part of the campaign state.
- Guaranteeing balance-identical behavior for legacy campaigns after the target design changes.

## 4. State categories

### Authoritative state

Must be saved:

- Actor registry and actor records.
- Relations and facts.
- Negotiations and treaties.
- Conflicts, alignments, participants, objectives, and fronts.
- Campaign instances, decisions, counters, and operation records.
- Economic state, obligations, reserves, and shortages.
- Loyalty, suspicion, cohesion, legitimacy, and named causes.
- Campaign RNG state and turn scheduler state.
- Schema version and migration history.

### Derived state

May be rebuilt after loading:

- Derived relation stance.
- War score projections.
- Current income summary.
- Lists of actors by tag.
- Cached route status.
- UI-selected tabs and transient animation state.

A derived value must never be the only copy of authoritative state.

### Transient state

Should not be saved:

- Open popups.
- Character-by-character text animation.
- Hover state.
- Temporary button instances.
- Runtime method bindings.
- Temporary tactical battle context that has not yet become a strategic fact.

## 5. Schema versioning

The new political and campaign state should have its own version.

```gml
{
    political_schema_version: 1,
    saved_at_turn: 144,
}
```

`global.game_version` identifies the product build. It is not sufficient for state migration because
two builds of the same product version may have different data schemas during development.

Migrations should be ordered, explicit functions selected by version.

```gml
function migrate_political_state(_state) {
    if (_state.political_schema_version == 0) {
        _state = migrate_0_to_1(_state);
    }
    return _state;
}
```

Unknown future versions should fail loudly. Silent defaulting can corrupt a campaign.

## 6. Serialization contract

Runtime objects are represented by plain data.

Rules:

- Save stable string IDs, never instance references.
- Save only primitive values and arrays of primitive values in generic state.
- Save nested plain structs explicitly where their schema is stable.
- Do not save methods or bound functions.
- Do not save `obj_controller`, `obj_star`, or other GameMaker instances.
- Rebuild runtime behavior through constructors or registry methods after loading.
- Keep display names separate from stable IDs.
- Use one explicit serializer per subsystem rather than relying on reflection over constructors.

Example actor record:

```gml
{
    actor_id: "astral_claws",
    actor_type: "chapter",
    faction_ref: eFACTION.IMPERIUM,
    status: "active",
    home_system_id: "system_astral_claws",
    capability: {},
    economy: {},
    relations: {},
    memory_fact_ids: [],
    goals: [],
}
```

## 7. Registry reconstruction

After loading:

1. Create empty registries.
2. Deserialize plain records in deterministic ID order.
3. Construct runtime wrappers or attach runtime methods to each record.
4. Resolve references only after all records exist.
5. Validate cross-references.
6. Rebuild derived caches and indexes.
7. Resume the scheduler from its saved next due turn.

A star may load before the controller, so actor-backed planet references cannot be validated fully
during individual star loading. The existing `post_load()` phase is the appropriate place for
cross-system validation.

## 8. Relationship storage

The relation graph should use sparse records for directed relations. A dense N-by-N array is
wasteful and makes serialization and migration harder.

```gml
{
    from_actor_id: "player",
    to_actor_id: "astral_claws",
    opinion: 15,
    trust: -10,
    fear: 35,
    respect: 60,
    affinity: 5,
    hostility: 0,
    tension: 45,
    confidence: {
        opinion: 100,
        trust: 40,
        fear: 80,
        respect: 90,
        affinity: 30,
        hostility: 70,
        tension: 60,
    },
    stance: "strained",
    treaty_ids: [],
    grievance_ids: [],
    last_interaction_turn: 84,
}
```

A pair can have two directed records. This is intentional because trust and opinion need not be
symmetrical. Debt, obligations, legal status, recognition, and treaties are serialized by their
own durable records and are not relation dimensions. `stance` is a rebuildable projection.

## 9. Conflict and front storage

A conflict instance should serialize:

- Alignment IDs and labels.
- Participant records and their status.
- Objectives and completion state.
- Front IDs.
- Victory condition progress.
- Resolution and outcome history.

A front should serialize:

- Stable conflict and location IDs.
- Forces and supply by actor.
- Fortification, local support, morale, and exhaustion.
- Siege and blockade state.
- Last result and resolution history.

The location key must remain valid after load. A generated star name is not a stable location ID.
The first implementation must define whether `obj_star.id` is persisted across saves or whether
stars receive a new durable `system_id`.

## 10. Decision and campaign storage

A pending decision must save:

- Definition and instance IDs.
- Recipient actor.
- Status and blocking state.
- Opened and deadline turns.
- Selected option, if any.
- Resolution or expiration turn.
- Operation ID used to prevent duplicate effects.

A campaign instance must save:

- Current phase.
- Status and outcome.
- Facts and counters scoped to the instance.
- Pending decision IDs.
- Linked conflict IDs.
- Last evaluation turn.
- Any operation IDs already applied.

A linked object should not be duplicated inside the campaign. The campaign stores the ID and the
owning subsystem owns the object.

## 11. Idempotency and operation records

Persistent consequences need durable operation IDs.

Example:

```gml
{
    operation_id: "decision_17:option_accept:transfer_requisition_1",
    type: "resource_transfer",
    source_id: "decision_17",
    result_id: "transfer_requisition_1",
    applied_turn: 88,
}
```

Before applying an effect, the director checks whether its operation ID exists. This prevents:

- A decision resolving twice after a reload.
- A trigger firing twice after a phase re-entry.
- A front capturing a location twice.
- A campaign being activated twice from the same trigger.

Effects that are intentionally repeatable should use a different contract, such as an explicit
per-turn tick.

## 12. Deterministic ordering

The simulation must not depend on:

- `with` iteration order.
- Object instance creation order.
- Dictionary or asset iteration order unless explicitly sorted.
- Floating-point accumulation that depends on parallel work.
- External time.
- Uncontrolled global RNG.

All strategic collections should have a stable order:

- Actors by `actor_id`.
- Relations by pair key.
- Conflicts by `conflict_id`.
- Fronts by `front_id`.
- Decisions by deadline then decision ID.
- Effects by definition order then effect index.
- Candidate actions by stable score, then stable ID.

Ties in AI selection must use a stable deterministic tie-breaker.

## 13. RNG isolation

The current save stores `random_get_seed()` as `sod`, but the load path does not visibly restore
that exact state. The new campaign simulation should not rely on the global RNG.

Recommended approach:

- Maintain a dedicated campaign RNG state.
- Seed it from a recorded campaign seed or the global seed at campaign creation.
- Save the campaign RNG state after every tick.
- Use it only for explicitly probabilistic campaign or front actions.
- Do not call global random functions from the new simulation.
- Include the RNG state in regression comparisons.

If the same decision should produce different outcomes in different campaigns, derive each
campaign's seed from a stable seed and campaign ID, not from the order campaigns happen to start.

## 14. Turn transaction boundary

A strategic turn should be treated as a transaction.

Recommended flow:

1. Validate the loaded state.
2. Evaluate and apply committed expirations.
3. Apply simulation changes to authoritative state.
4. Validate invariants after changes.
5. Generate logs and summaries.
6. Complete the turn and schedule the next tick.

If an invariant fails, the state should fail loudly during development. In a shipping build, the
desired behavior may be to refuse to autosave a corrupted state and preserve the previous valid
save.

An autosave should occur only after the transaction completes.

## 15. Invariants

Examples:

- Every actor ID is unique.
- Every relation references existing actors.
- Every conflict participant references an existing actor.
- Every alignment ID exists in its conflict.
- Every front references an existing conflict and valid location.
- Every active campaign phase and decision reference exists in its definition.
- A resolved decision has exactly one resolution operation.
- A decision's deadline is not earlier than its opened turn.
- Every obligation references existing debtor and creditor actors.
- Resource balances do not become negative unless an effect explicitly allows debt.
- `p_owner_actor` either is empty by an explicit legacy rule or references an existing actor.
- `p_owner` matches the projected `faction_ref` when `p_owner_actor` is present.
- A conflict has at least one valid victory or resolution condition.
- A non-idempotent effect has a durable operation ID.

## 16. Legacy migration

Legacy save support is evaluated after the target design for the affected domain is decided. The
target model must not be distorted merely to reproduce old campaign behavior.

Each known legacy shape must be classified as supported, intentionally transformed, or
unsupported. A supported shape receives an explicit migration path. An unsupported or ambiguous
shape fails loudly without modifying the original save file.

### Migration approach

1. Detect absence of `political_schema_version`.
2. Classify the legacy save shape against the reviewed migration matrix.
3. Create an empty political state with a documented version.
4. Create compatibility actors only where an explicitly supported migration path requires them.
5. Map legacy `disposition`, `faction_status`, loyalty, income, and random-event state only when
   the target representation is unambiguous. Document every intentional transformation.
6. Derive only facts that are unambiguously available.
7. Do not invent active conflicts, obligations, or decisions.
8. Validate the migrated state.
9. Leave the original save file untouched.

Legacy values may remain authoritative until their new equivalents are migrated when an
unaffected legacy system still requires them. The system should not write a new value into the
old field and expect legacy code to infer the change.

### Migration order

Because stars may load before the controller:

- Stars deserialize their basic data and any raw `p_owner_actor` string.
- Controller loads the political registry.
- The controller's post-load phase validates or repairs cross-references.
- Strategic simulation begins only after validation completes.

## 17. Content validation

A campaign definition should be validated when loaded and during authoring.

Checks:

- Unique definition, phase, decision, option, trigger, and effect IDs.
- Every referenced condition and effect exists.
- Every referenced actor, fact, or optional content key is valid.
- Every decision has at least one option and a valid default.
- Every blocking decision has a deadline unless explicitly configured otherwise.
- Every phase has a reachable exit or is explicitly terminal.
- No direct method or function appears in serialized data.
- No effect references a legacy-only resource that has been retired.

Validation errors should identify the exact path and ID.

## 18. Regression testing

Minimum test categories:

### Serialization

- Round-trip every subsystem with representative values.
- Assert no methods or instances are present in saved data.
- Assert stable IDs and counters survive.

### Migration

- Load each explicitly supported legacy save shape.
- Assert the migration result matches its reviewed mapping and intentional-difference register.
- Assert new state is valid.
- Assert unsupported shapes fail loudly and do not modify the original file.

### Determinism

- Run the same scripted campaign twice and compare final state and log.
- Save and reload midway, then continue and compare with the uninterrupted run.
- Repeat with different effect insertion orders but identical canonical order.
- Verify AI tie-breaking.

### Idempotency

- Resolve the same decision twice.
- Re-enter a phase.
- Reapply a front result.
- Reload after applying effects and before advancing the turn.

### Compatibility

- Run legacy random events during an active campaign.
- Run local `PlanetProblem` missions beside strategic fronts.
- Ensure legacy income and trade still operate during migration.

### Scale

- At least 50 actors, 10 conflicts, and 30 fronts in a performance fixture.
- Measure turn time, save size, and load time.

## 19. Debug and recovery tools

Recommended tools:

- Show schema version and migration chain.
- Validate all cross-references.
- Compare a save against a canonical state snapshot.
- Show operation IDs applied by a decision or trigger.
- Show deterministic iteration order for a subsystem.
- Show campaign RNG state and seed.
- Rebuild derived state without mutating authoritative state.
- Export a readable chronicle for comparing two runs.

A repair command should not guess ambiguous state. It should only rebuild derived fields or apply
documented migrations.

## 20. Acceptance criteria

- An active multi-phase crisis can be saved before a decision, after a decision, and during a
  multi-turn siege, then resumed without losing state.
- A decision's effects apply exactly once across expiration, manual resolution, reload, and phase
  re-entry.
- The same campaign state, seed, and choices produce the same final state and chronological log.
- New simulation code does not alter the legacy random-event sequence.
- Saving produces plain data without methods, object instances, or bound callbacks.
- Unknown future schema versions fail loudly with a useful message.
- Every classified legacy save shape loads through its reviewed migration path with intact data
  and documented intentional differences. Unsupported shapes fail loudly without modifying the
  original file.
- Cross-system references are validated after all subsystems load.
- `p_owner_actor` and `p_owner` remain consistent after load.
- A campaign definition with an invalid effect or missing default fails validation before play.
- Fifty actors, ten conflicts, and thirty fronts can update, save, and load within the project's
  accepted performance budget.

## 21. Open questions

- Can existing star IDs be made durable across saves, or is a new `system_id` required?
- What is the accepted save-size budget for a long campaign?
- Should the project ship a migration tool for users with unsupported old saves, or only automatic
  in-game migrations?
- Should the campaign RNG be seeded from the global seed or independently from campaign content?
- How should deterministic replay be exposed to designers and QA?
- Should log entries be part of the deterministic canonical state or only a derived projection?
- Which existing product-level save flags can be reused for a separate autosave transaction?
- What is the minimum schema history that must be preserved after release?

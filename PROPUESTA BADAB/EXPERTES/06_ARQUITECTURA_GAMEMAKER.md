# GameMaker Technical Architecture Review

Status: `PROPOSED`
Perspective: GameMaker implementation, serialization, deterministic turn processing, and migration.

## 1. Executive assessment

The proposed architecture is feasible in GameMaker, but it must respect two existing project
constraints:

1. Runtime constructors and methods are not automatically serializable by the current save helper.
2. The current strategic turn is distributed across controller alarms, star updates, enemy AI,
   problems, events, and frame-driven behavior.

A new actor layer should therefore use plain persisted records plus runtime constructors, and a
single strategic tick should be inserted at a defined turn boundary. It should not run from `Step`
or `Draw`, and it should not depend on `with` iteration order.

The original proposal is right to require explicit serialization and a schema version. It is too
optimistic about adding arrays of structs to the controller's generic serializer. The current helper
does not serialize structs or arrays containing structs. The new subsystem needs explicit
serialization for actors, relations, negotiations, conflicts, fronts, campaigns, decisions,
obligations, economy, and loyalty state.

## 2. Current repository evidence

| Area | Evidence | Technical consequence |
| --- | --- | --- |
| Generic serializer | `scr_serialization_functions.gml` copies primitives and primitive arrays, skips methods, and warns on structs | Political state needs explicit serializers. Do not put runtime structs directly in a generic controller field. |
| Controller save | `obj_controller.serialize()` builds a plain save struct and calls `copy_serializable_fields()` | Add an explicit `political_state` plain-data field or a dedicated top-level save section. |
| Save format | `scr_save.gml` builds a multi-part `GameSave` struct and writes JSON to disk | A schema version can be added inside the political section or global save metadata. |
| Load order | `scr_load.gml` loads globals, stars, ini and controller, player fleets, enemy fleets, event log, then calls `post_load()` on stars | Actor-backed planet fields can load before actors; validate cross-references after all parts load. |
| Star serialization | `obj_star.serialize()` uses `copy_serializable_fields()` and manually serializes problems | Actor ID and control state can be primitive fields and persist cheaply. |
| Problem reconstruction | `Problem`, `PlanetProblem`, and `SystemProblem` implement explicit `save()` and `post_load()` patterns | Reuse this pattern for political constructors. |
| Fleet serialization | `obj_en_fleet` has explicit `serialize()` and `deserialize()` methods | Optional `actor_id` and strategic order IDs can be primitive persisted fields. |
| Controller load | `scr_load.gml` recreates runtime handlers manually after assigning simple fields | New runtime registries and effect handlers need explicit reconstruction. |
| RNG | `scr_save.gml` stores `random_get_seed()` as `sod`; `scr_load.gml` does not restore it | The campaign simulation needs its own persisted RNG state. |
| GML methods | `Problem.gml` binds methods with `method(_problem, _func)` | Runtime method binding is possible, but methods must not be saved. |
| Copy on write | The project enables copy-on-write | Functions modifying arrays should use the `@` accessor or intentionally return updated copies. |
| Turn handling | `obj_controller/Alarm_5.gml` handles events, quests, research, problems, and random events | A new director tick needs a precise position in this sequence. |
| Frame-driven AI | Star and fleet AI scripts run across alarms and steps | Legacy AI cannot be assumed to have completed before a strategic tick. |
| Error handling | The project has `LOGGER`, `ERROR_HANDLER`, and fail-loud conventions | Unknown schema, invalid IDs, and duplicate operations should produce explicit errors. |
| JSON | Existing chapter and save data use JSON-compatible structs | Authored campaign data can use JSON, but runtime state must remain plain and serializable. |

## 3. Recommended runtime boundaries

### Persistent domain state

Plain structs or primitive arrays owned by a dedicated state object:

- Actors.
- Relations.
- Facts and knowledge.
- Negotiations, proposals, and terms.
- Treaties and obligations.
- Conflicts, alignments, participants, objectives, and fronts.
- Campaign instances and decisions.
- Economic and loyalty records.
- RNG and scheduler state.

### Runtime services

Constructors or managers that operate on the persistent state:

- Actor registry.
- Relation service.
- Diplomacy evaluator.
- Obligation service.
- Economy service.
- Loyalty policy service.
- Conflict service.
- Front resolver.
- Campaign director.
- Effect and condition registries.
- Validation and migration services.

### UI adapters

UI code may:

- Request views and projections.
- Submit commands.
- Render consequences.

UI code must not directly mutate authoritative political state.

### Legacy adapter

One compatibility service should mediate:

- `eFACTION` projection.
- `disposition[]` projection.
- `faction_status[]` projection.
- Actor-backed planet ownership.
- Existing dialogue and audience entry points.

## 4. Constructor strategy

Use constructors for runtime behavior and plain data for persistence.

Example:

```gml
function PoliticalActor() constructor {
    actor_id = "";
    actor_type = "";
    faction_ref = eFACTION.NONE;
    status = "active";
    goals = [];
    relations = {};
    memory = [];

    static find_relation = function(_target_actor_id) {
        if (!struct_exists(relations, _target_actor_id)) {
            return undefined;
        }
        return relations[$ _target_actor_id];
    };
}
```

The constructor can contain static methods. The saved record should contain only plain fields.
Deserialization should:

1. Create the constructor.
2. Assign plain fields.
3. Rebuild indexes.
4. Rebuild references.
5. Validate.

Methods defined inside a struct are bound to that struct. Do not rely on local closures. Pass
context through explicit structs or arguments.

## 5. Registry design

The actor registry can be a constructor owned by `obj_controller` or by a dedicated state object.
It should not be a global singleton.

Responsibilities:

- Create actor.
- Get actor by ID.
- Find actors by type or tag.
- Get or create relation.
- Apply relation change through a named cause.
- Add and query facts.
- Add and query knowledge.
- Serialize and deserialize in stable order.
- Validate references.

A sparse relation map is preferable to an N-by-N array for the first release.

## 6. Serialization design

### Options

The political state can be saved as:

1. A nested plain struct inside `GameSave.Political`.
2. A dedicated top-level `GameSave.Political` section.
3. Several top-level sections by subsystem.

A dedicated top-level section is clearest and limits changes to `copy_serializable_fields()`.
The choice must be consistent across save and load.

### Plain-data rule

Only save:

- Numbers.
- Strings.
- Booleans.
- Arrays containing only plain values.
- Nested structs containing only plain values.

Do not save:

- Constructors.
- Methods.
- Runtime object instances.
- Weak references.
- Buffers.
- Functions.
- UI state.

The existing `Problem.save()` pattern demonstrates how to flatten a runtime constructor into plain
data and reconstruct it.

## 7. Schema versioning

Use a political schema version independent of `global.game_version`.

```gml
{
    schema_version: 1,
    saved_at_turn: 144,
}
```

`global.game_version` identifies the application build. It does not identify the shape of campaign
data. During development, both may change without a corresponding release.

Migration rules:

- Detect missing schema version as legacy version 0.
- Apply explicit ordered migrations.
- Fail loudly for an unsupported future version.
- Record the source and target version in diagnostics.
- Do not silently default unknown fields or references.

## 8. Legacy migration

Recommended legacy migration:

1. Create an empty political state with schema version 1.
2. Create `player` and compatibility actors for the current faction interlocutors.
3. Copy `disposition[eFACTION]` into compatibility actor opinion only.
4. Keep `disposition[]` authoritative for legacy code during early migration.
5. Keep `faction_status[]` authoritative for legacy code until conflicts are introduced.
6. Preserve legacy loyalty and income without direct conversion.
7. Do not invent active conflicts, treaties, obligations, or decisions.
8. Validate the migrated state.

New diplomacy should write new state first and update the legacy projection through one adapter.
Legacy code that directly writes `disposition[]` must be inventoried and either migrated or
explicitly exempted.

## 9. Territory ownership

The recommended contract is:

```text
p_owner_actor = authoritative actor ID
p_owner = actor_registry.get(p_owner_actor).faction_ref
```

A single transfer function should update:

- `p_owner_actor`.
- `p_owner`.
- `p_control_state`.
- Occupant, if any.
- Active front state.
- Economic production inputs.
- Facts and log.

The current `PlanetData.set_new_owner()` and all direct `p_owner` writes require an audit. Legacy
callers can retain their signature while the implementation routes through the adapter.

A stable location ID is required. If `obj_star.id` is not durable across save/load, introduce a
persistent `system_id`.

## 10. Turn integration

The director should execute once per turn, not per frame.

Recommended strategic order:

1. Resolve scheduled expirations and committed facts.
2. Evaluate campaign activation.
3. Let actors deliberate and commit actions.
4. Update conflict participation and commitments.
5. Resolve fronts.
6. Apply captures and consequences atomically.
7. Evaluate victory, peace, and phase transitions.
8. Generate logs and rumors.
9. Recalculate economy and loyalty consequences.

Legacy enemy AI currently runs in star and fleet scripts. The political director must either:

- Run after legacy AI has completed for the turn, or
- Establish explicit precedence so legacy AI cannot overwrite actor-backed state.

The second option is safer. The director should own actor-backed control, while legacy AI remains
responsible for legacy faction behavior until migrated.

## 11. Atomic effects

Effects should be small and registered. A large operation should be composed of multiple effects
with one transaction boundary.

Every effect should declare:

- Stable effect ID.
- Parameter schema.
- Required target types.
- Idempotency behavior.
- Authoritative subsystem owner.
- Validation rules.

Examples:

```gml
{
    effect_id: "transfer_resource",
    parameters: {
        from_actor: "actor_id",
        to_actor: "actor_id",
        resource: "resource_id",
        amount: "number",
    },
    idempotent: true,
}
```

Effect definitions can live in GML code. Authored campaign data should reference effect IDs, not
store callbacks.

## 12. Idempotency

Durable operation IDs are required for non-repeatable effects.

Examples:

- Decision option resolution.
- Resource transfer.
- Treaty creation.
- Front capture.
- Campaign phase transition.
- Actor death or succession.

Recommended record:

```gml
{
    operation_id: "decision_17:accept:transfer_01",
    type: "resource_transfer",
    source_id: "decision_17",
    result_id: "transfer_01",
    applied_turn: 88,
}
```

The service checks the operation ledger before applying the effect. This is more reliable than
depending only on current state.

## 13. Deterministic ordering

Never use:

- `with` iteration order.
- Object creation order.
- Unordered asset iteration.
- External time.
- Uncontrolled global RNG.

Use stable ordering:

- Actors by actor ID.
- Relations by pair key.
- Conflicts by conflict ID.
- Fronts by front ID.
- Decisions by deadline then decision ID.
- Effects by definition order then effect index.
- Candidate actions by score then stable action ID.

For random ties, use a dedicated persisted RNG and a small candidate set.

## 14. RNG isolation

The current save stores the global seed state but does not restore it. The new simulation should
not use the global RNG.

Recommended:

- `campaign_rng_state` saved with political state.
- Seed derived deterministically from the game seed and campaign ID.
- Only explicitly probabilistic effects consume it.
- Legacy random events continue using the global RNG without the new layer changing its sequence.
- Test fixtures compare RNG state and result.

## 15. Content definition format

JSON is a reasonable authored format because the project already uses it for Chapter data and
saves.

Suggested content root:

```json
{
    "campaigns": [],
    "templates": []
}
```

Each definition should use:

- String IDs.
- Plain arrays and objects.
- Registered condition and effect IDs.
- Localization keys for prose.
- Explicit version.

A validator should run at boot or content load and report exact paths. A production build should
reject invalid content loudly rather than skip it.

## 16. Validation

Structural validation:

- Unique IDs.
- Existing condition and effect IDs.
- Existing actor, location, and content references.
- Valid parameter types.
- Required fields.
- Reachable phase exits.
- Valid default decision option.
- No methods or instances in data.

Runtime validation after load:

- Relation endpoints exist.
- Conflict participants and alignments exist.
- Front conflict and location exist.
- Decision definitions and campaign phase exist.
- Obligations reference valid actors.
- `p_owner_actor` references a valid actor or uses the documented legacy-empty rule.
- `p_owner` matches projected faction where actor ownership is present.
- No unresolved operation references are missing.

## 17. Performance

The initial scale target should be explicit:

- 50 actors.
- 10 conflicts.
- 30 fronts.
- 20 active campaigns.
- 100 negotiations.
- 1,000 facts.

Avoid:

- Allocating a complete relation matrix for every actor.
- Scanning all actors for every actor action.
- Sorting large collections repeatedly in one turn.
- Running strategic work in `Draw` or `Step`.
- Reconstructing derived data every frame.

Use indexes by actor ID, conflict ID, front ID, and stable sort keys. Cache derived state per
turn, not per frame.

## 18. Failure behavior

Fail loudly during development:

- Unknown schema version.
- Missing actor reference.
- Duplicate operation ID.
- Invalid effect parameters.
- Unresolved content ID.
- Territory projection mismatch.

In a shipping build, the strategic transaction should abort before autosave, preserving the last
valid save. It should not continue with partially mutated state.

## 19. Test strategy

### Unit fixtures

- Relation change and cause tracking.
- Stance derivation.
- Proposal and counteroffer evaluation.
- Obligation lifecycle.
- Recognition and authority.
- Economy resolution.
- Loyalty cause policy.
- Front resolution.
- Campaign trigger and effect dispatch.

### Save round trips

- Every subsystem.
- Mid-negotiation.
- Before and after decision.
- During a front.
- After conflict resolution.
- Legacy save migration.

### Determinism

- Same seed and choices.
- Save/reload continuation.
- Different object creation order with canonical sorting.
- AI tie-breaks.
- RNG state comparison.

### Integration

- Random event during campaign.
- Local `PlanetProblem` beside a front.
- Legacy income during economy migration.
- Existing enemy AI beside actor-backed ownership.
- Existing battle and fleet save/load.

### Scale

Measure turn tick, save size, load time, memory, and log size at the target fixture.

## 20. Acceptance criteria

- Actors, relations, negotiations, conflicts, fronts, campaigns, decisions, obligations, economy,
  and loyalty survive save/load.
- No runtime method, object instance, or function is present in saved political data.
- Unknown future schema versions fail loudly with a useful message.
- Supported legacy saves load with unchanged legacy behavior and a valid empty political state.
- Cross-system references are validated after all subsystems load.
- `p_owner_actor` and `p_owner` stay consistent through the adapter.
- Decision and trigger effects apply exactly once across reload and repeated evaluation.
- The same state, seed, and choices produce the same final state and log.
- New simulation code does not alter the legacy random-event sequence.
- Strategic work runs once per turn and not from `Draw` or `Step`.
- The target scale fixture meets the agreed performance budget.
- Invalid content fails validation before gameplay.

## 21. Deferred scope

- A generic entity-component system.
- Replacing all `eFACTION` usage.
- A visual campaign editor.
- Full schema hot-upgrade without reload.
- Distributed simulation.
- Actor-level tactical identity.
- Automatic content generation.
- Multiplayer synchronization.

## 22. Final recommendation

`RECOMMENDED`: implement the political layer as explicit plain-data state plus runtime constructors
and one adapter for legacy systems.

`RECOMMENDED`: add a dedicated political save section with its own schema version and explicit
migration chain.

`RECOMMENDED`: establish one strategic tick at a documented turn boundary and one authoritative
writer for actor-backed state.

`RECOMMENDED`: use stable IDs, deterministic ordering, dedicated RNG, and durable operation IDs
from the first vertical slice.

`DEFERRED`: broad refactoring of the existing save framework or replacement of `eFACTION` until
the vertical slice proves the new contracts.

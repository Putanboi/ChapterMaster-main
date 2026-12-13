# QA, Production, and Roadmap Review

Status: `PROPOSED`
Perspective: verification, migration safety, production readiness, delivery order, and release gates.
Evidence: current repository, build workflows, system specifications, and expert reviews E-01 to E-07.

## 1. Executive assessment

Chapter Master already has continuous integration for formatting, package builds, releases, and
repository review. It does not yet have an automated runtime test suite or a domain-level
determinism harness. The proposed political layer will add many interacting state machines,
so production readiness cannot depend only on manual playthroughs.

The original proposal correctly treats save versioning and deterministic order as part of the
architecture. It underestimates three production concerns:

1. Legacy saves and active campaigns can reach the same build through different paths.
2. The political layer must not alter the established random-event sequence while legacy systems
   remain active.
3. Content authored as data can fail at runtime unless IDs, effects, conditions, references, and
   localization are validated before play.

The central recommendation is:

1. Establish baseline and test infrastructure before political behavior changes.
2. Build one deterministic vertical slice that crosses every critical system.
3. Treat save migration and legacy compatibility as release gates, not cleanup tasks.
4. Use plain-data fixtures and normalized snapshots for repeatable domain tests.
5. Validate authored content before gameplay and fail loudly on invalid definitions.
6. Integrate the political tick with the existing strategic turn without running from `Step` or
   `Draw`.
7. Migrate user-facing features one at a time behind explicit compatibility projections.
8. Use scenario-based QA around political stories, not only unit-level mechanic checks.
9. Do not begin a full Badab campaign until the generic slice passes its release gates.
10. Defer feature breadth until determinism, persistence, and player comprehension are proven.

## 2. Current repository evidence

| Area | Evidence | Design consequence |
| --- | --- | --- |
| GameMaker builds | `.github/workflows/gamemaker_build.yml` packages Windows, macOS, and Linux builds | Every merge can receive a compile and package gate. |
| Build runtime | The workflow supports VM and optional YYC packaging | Test the same runtime path used by release artifacts when practical. |
| Versioning | CI writes `version.json` from the tag, build date, and commit | The political schema still needs a separate version. |
| GML formatting | `gobo_check.yml` checks changed GML files with GoboCat | New GML must follow the existing formatter and style rules. |
| JSON handling | `json_format.yml` formats JSON and opens an automated pull request | Political content JSON needs a stricter parser and schema check in addition to formatting. |
| Pull request review | `.github/workflows/opencode_review.yml` performs repository review | Design review can complement, but not replace, deterministic tests. |
| Runtime tests | No general unit, integration, or deterministic test workflow was found | A new test harness is required before the political layer grows. |
| Save format | `scr_save.gml` writes a multi-part JSON save | Political state requires explicit plain-data serialization and versioned migration. |
| Save loading | `scr_load.gml` reconstructs runtime handlers in a fixed order | Political cross-reference validation must occur after all parts load. |
| RNG | Saves include the global seed state, but the load path does not visibly restore it | The political layer needs an isolated persisted RNG. |
| Existing random events | `scr_random_event.gml` uses the established global random sequence | Political systems must not consume or alter that sequence unexpectedly. |
| Strategic turn | Events, quests, problems, research, and random events are processed in controller alarms | The political tick needs an explicit, tested position in this order. |
| Problems | `Problem`, `PlanetProblem`, and `SystemProblem` already use explicit save and reconstruction patterns | These are useful precedents for political state. |
| Fleet saves | `obj_en_fleet` explicitly serializes and deserializes fields | Optional actor IDs can be added without replacing fleet ownership. |
| Content data | Chapter and dialogue content already use JSON | Political content can use JSON with a stricter validated schema. |
| Localization | The project uses localized strings in newer interface code | Political content and UI should use localization keys from the start. |
| Error reporting | The project has `LOGGER`, `ERROR_HANDLER`, and fail-loud conventions | Invalid political state and content should fail with actionable paths and identifiers. |
| Release platforms | CI builds three desktop platforms | Deterministic domain logic should be platform-independent; UI and save smoke tests need platform coverage. |

## 3. Quality strategy

Quality must cover five distinct questions:

1. Does one subsystem obey its contract?
2. Do subsystems produce the expected result together?
3. Is the result deterministic for the same state, seed, and choices?
4. Can existing saves and gameplay survive the change?
5. Can a player understand the result and act meaningfully?

A test suite that only checks functions cannot answer questions 3 through 5.

### Required quality layers

- Static validation.
- Domain unit tests.
- Deterministic turn fixtures.
- Save and migration round trips.
- Legacy integration tests.
- Content validation.
- UI and interaction tests.
- Narrative scenario playtests.
- Performance and scale tests.
- Release smoke tests.

## 4. Static validation

### GML

- GoboCat format check for every changed GML file.
- GameMaker compile or package check.
- No new warning that indicates invalid method binding or unresolved identifier.
- No strategic political work in `Step` or `Draw` events.

### JSON

- Strict parse without relying on JSON5's tolerance for comments or trailing commas in release
  content.
- Schema validation for required fields and field types.
- Unique IDs within each content collection.
- Valid references to conditions, effects, actors, locations, and localization keys.
- Stable key ordering after validation.
- No methods, instances, buffers, or non-serializable values in content data.

### Content validator

The validator should report the exact path and identifier, for example:

```text
campaigns.badab_war.phases[2].triggers[0].conditions[1]:
unknown condition id "relation_at_least"
```

Invalid production content should prevent loading or start the campaign. It should not be skipped
silently or repaired with a fallback.

## 5. Domain unit tests

The first test targets should cover each system specification.

### Actors and registry

- Actor creation uses a stable ID.
- Actor lookup rejects unknown IDs.
- Actor replacement is explicit.
- Actor death and succession preserve inherited claims according to policy.
- Faction projection matches the compatibility rule.

### Relations and knowledge

- Directed relation changes affect only the intended direction.
- Each dimension carries independent confidence.
- Causes are retained and inspectable.
- Fear does not imply leverage.
- An actor cannot use a fact absent from its knowledge state.
- Rumor and confirmed fact remain distinct.

### Diplomacy

- Proposal validation rejects unauthorized or impossible terms.
- Counteroffers reference their parent proposal.
- Acceptance evaluates the current snapshot.
- An expired proposal cannot be accepted.
- Delegation limits authority to the mandate.
- Commitment terms create the correct durable records.
- Negotiation history survives save/load.

### Obligations and treaties

- Scheduled payment occurs exactly once.
- Partial payment updates remaining amount.
- Deferral, dispute, repudiation, forgiveness, and expiration follow distinct transitions.
- A failed payment creates the configured grievance and relation effects.
- A treaty commitment reserves or incurs the configured resources.

### Economy

- Production is calculated from authoritative ownership and access.
- Upkeep is not deducted twice during legacy migration.
- Reserves absorb configured shocks and cannot create resources.
- Shortages are created, active, and resolved through explicit causes.
- Logistics changes supply and reinforcement capacity through explicit route rules.
- The same economy state produces the same result.

### Loyalty and cohesion

- Each named cause applies only its configured policy.
- Institutional loyalty, personal loyalty, suspicion, cohesion, prestige, and honor remain separate.
- Legacy loyalty is not directly converted into a new dimension.
- A secession threshold is derived from inspectable causes and never directly randomized.

### Conflicts and fronts

- Alignment membership changes through a valid transition.
- Side switching preserves commitments and creates appropriate causes.
- A front requires a valid conflict and location.
- Supply and reinforcement affect the configured front values.
- Capture, retreat, negotiated transfer, and stalemate are distinct outcomes.
- A conflict can end in victory, negotiated peace, collapse, or another configured result.

### Campaigns and decisions

- Start conditions are evaluated once per intended trigger.
- A decision has a deadline and default outcome.
- A resolved decision does not resolve again after reload.
- A phase transition applies each effect once.
- Invalid content references fail validation.
- A campaign can be inspected by phase, flags, decisions, and source.

### Serialization

- Every subsystem survives a round trip.
- Stable ordering is preserved.
- No runtime method, object instance, function, weak reference, or buffer enters the save.
- A future unsupported schema fails loudly.
- A supported legacy schema migrates to a valid current state.

## 6. Deterministic test harness

### Fixture format

A fixture should be plain JSON:

```json
{
    "fixture_id": "vertical_slice_basic",
    "schema_version": 1,
    "seed": 12345,
    "turn": 10,
    "setup": {},
    "choices": [],
    "expected": {}
}
```

The fixture must not contain runtime instances or methods.

### Canonical state snapshots

Test snapshots should:

- Contain plain data only.
- Sort actors, relations, conflicts, fronts, decisions, and operations by stable ID.
- Exclude UI state, transient logs, and frame timing.
- Include RNG state when the scenario uses randomness.
- Include relevant legacy projection fields to detect divergence.
- Use a readable text format during development and a stable hash in automation.

A snapshot should cover both political state and selected compatibility projections.

### Golden outcomes

Golden files are appropriate for:

- Deterministic turn resolution.
- Save round trips.
- Migration results.
- Stable final summaries.
- Selected chronicle events.

They are not appropriate for every log string. Prose and layout can change without changing the
simulation contract.

### Replay format

A compact replay should record:

- Fixture or save ID.
- Random seed.
- Ordered player commands.
- Expected command result codes.

This enables reproducing a reported bug without asking for a manual reproduction.

## 7. Turn-order tests

The political tick must have a documented position relative to:

- Problem expiry.
- Campaign activation.
- Actor decisions.
- Front resolution.
- Territory transfer.
- Economy calculation.
- Loyalty consequences.
- Quest and event processing.
- Random events.
- End-of-turn decisions.
- Autosave.

Tests should lock the order and assert observable consequences. For example, if a tithe payment is
resolved before economy recalculation, the same turn must not produce a different result after
reload.

The existing random-event sequence should be compared across a baseline and a political build
using identical legacy state and choices. The new political layer must not consume global random
numbers.

## 8. Save and migration tests

### Migration matrix

The test suite should include fixtures for:

- A save before the political schema exists.
- A save after actor creation but before ownership migration.
- A save during a negotiation.
- A save with a pending decision before its deadline.
- A save after decision expiration but before its result is acknowledged.
- A save during an active front.
- A save after a territory capture.
- A save with a partially paid obligation.
- A save containing a Chapter successor.
- A save with the latest supported political schema.

### Migration invariants

For every supported legacy save:

- Requisition and gene-seed totals do not change silently.
- Existing player and enemy fleets load.
- Existing territories retain their legacy faction owner.
- Existing relations and war states remain available to legacy code.
- Legacy random events continue to function.
- A valid empty political state is created where necessary.
- No active conflict, treaty, obligation, or decision is invented.

### Round-trip invariants

For every current political save:

- State is unchanged after save and load, except documented derived projections.
- Pending command operations are not repeated.
- RNG state is preserved.
- Actor, conflict, front, negotiation, obligation, economy, and loyalty references remain valid.
- Legacy projections still match the new authoritative state.

## 9. Legacy integration tests

The political layer must coexist with the current game during migration.

### Required scenarios

- Existing faction diplomacy still opens and behaves as before.
- `alter_disposition()` updates the intended compatibility projection.
- Existing war state remains visible through the legacy path until migrated.
- Existing planet ownership remains valid after adding actor fields.
- Existing income and requisition spending remain operational.
- Existing fleet combat and enemy AI continue to function.
- Existing quests, audiences, problems, and random events still trigger.
- Existing autosaves load into the new build.
- Existing player saves load into the new build.

### Audit requirements

Before migrating any legacy writer, the implementation should record:

- Every writer of `disposition[]`.
- Every writer of `faction_status[]`.
- Every writer of `p_owner`.
- Every writer of `loyalty` and `loyalty_hidden`.
- Every reader of ownership that affects income, trade, AI, or battles.
- Every point where a random event changes political meaning.

The audit belongs in implementation pull requests and the decision log.

## 10. Content validation and authoring tests

### Validation layers

- Schema validation.
- Reference validation.
- Reachability validation.
- Localization validation.
- Balance metadata validation.
- Runtime fixture execution.

### Reachability

For every campaign:

- At least one start path exists.
- Every phase has an exit or a documented terminal state.
- Every decision has at least one valid option and a default outcome.
- Every trigger references a phase or terminal state correctly.
- Every effect has a valid parameter schema.
- Every actor and location reference can be resolved in the target scenario.

### Authoring examples

The project should include one minimal example showing:

- An actor definition.
- A relation cause.
- A negotiation proposal and term.
- An obligation.
- A decision.
- A conflict and front.
- A campaign with one phase.
- A registered effect.
- A localization example.

The example should be validated in CI and used as a tutorial for content authors.

## 11. Interaction and UI tests

Automated UI coverage is limited in GameMaker, so it should focus on stable view-model output and
critical interaction state.

### View-model tests

- Overview priority ordering.
- Decision deadline display.
- Negotiation term direction and cost.
- Relation confidence and source labels.
- Fact, claim, rumor, and unknown states.
- Economy summary totals.
- Chronicle filtering and certainty.
- Actor dossier projection.
- Legacy projection consistency.

### Manual interaction checklist

- Keyboard navigation reaches every political action.
- Focus reveals the same information as hover.
- Critical state is not color-only.
- Long names and localized text do not break layout.
- The decision queue appears before a deadline is missed.
- Leaving a negotiation does not lose session state.
- A consequence panel links to every affected subject.
- Legacy diplomacy remains usable.

### Accessibility review

Test at the supported design resolution and common desktop scaling settings:

- 100 percent.
- 125 percent.
- 150 percent.
- Windows display scaling.
- Keyboard only.
- Reduced-motion settings if the project later adds motion.

## 12. Scenario QA

Political mechanics need story-shaped scenarios. Each scenario should state an intended player
experience, not only a final state.

### Required scenarios

#### Negotiation and deadlock

Two actors want incompatible terms. The player can offer, counter, investigate, and leave. No
single button guarantees acceptance.

#### Deferred tithe

An obligation can be paid, partially paid, deferred, disputed, or repudiated. Each choice changes
reserves, internal support, relations, and later legal options.

#### Legality versus legitimacy

A recognized actor lacks broad legitimacy, while a legally unrecognized actor commands local
support. The UI exposes both truths.

#### Rumor and evidence

A false or incomplete rumor changes what an actor believes and what the player can negotiate.
Verified evidence can change leverage without hidden randomness.

#### Changing sides

An NPC Chapter leaves one conflict for a compatible goal. Prior commitments and alignment history
remain visible.

#### Failed agreement

A binding term is violated. The violation causes a durable grievance and political damage
without immediately declaring war.

#### Peace without total victory

A negotiated settlement preserves multiple actors, creates asymmetrical terms, and allows the
campaign to end without a single winner.

#### Chapter collapse and successor

A Chapter loses cohesion or is destroyed. A successor inherits selected claims and creates
different political relationships.

#### Off-screen campaign

An NPC actor resolves a negotiation, pays an obligation, and changes alignment while the player
is absent. The player later learns the result through an event, rumor, or actor report.

#### Legacy coexistence

The player uses old faction diplomacy and a new actor negotiation in the same turn without state
divergence.

### QA question

For each scenario, the team should answer:

- Could the player understand the stakes without a debug screen?
- Could the player distinguish known facts from claims?
- Did every major choice create or close a durable consequence?
- Could another valid path produce a different but coherent outcome?
- Did the chronicle explain the result?

## 13. Performance and scale tests

The architecture review proposed an initial target scale. Use it as a fixture:

- 50 actors.
- 10 conflicts.
- 30 fronts.
- 20 active campaigns.
- 100 negotiations.
- 1,000 facts.

### Measurements

- Strategic tick duration.
- Save size and serialization duration.
- Load duration and migration duration.
- Memory use before and after a campaign.
- Chronicle growth.
- Content validation duration.
- UI query duration for the overview, dossier, and crisis views.

### Budget rule

The political layer should not cause a visible frame-rate regression on the strategic map. Heavy
work belongs in the strategic tick, not in draw or step events.

### Performance risks

- Scanning every actor for every actor decision.
- Rebuilding all relations each turn.
- Sorting large collections repeatedly.
- Copying large arrays through copy-on-write in hot paths.
- Rebuilding the full crisis view every frame.
- Logging every low-level state change.

## 14. Balance testing

Balance fixtures should measure:

- Monthly income and upkeep by Chapter stage.
- Cost of a standard fleet and expedition.
- Cost of supporting an ally.
- Recovery after a serious loss.
- Duration of a tithe dispute.
- Economic feasibility of autonomy.
- Front resolution duration with and without supply.
- Consequence of delayed decisions.
- Typical relation change per meaningful action.

The balance pass should test whether a viable path exists without a single dominant strategy. It
does not need to make every actor equally strong.

## 15. CI and release pipeline

### Existing capabilities

- GML formatting check.
- GameMaker package build.
- Release workflow.
- JSON formatting automation.

### Required additions

1. Content parse and schema validation.
2. Political domain test run.
3. Deterministic fixture run.
4. Save round-trip and migration run.
5. Static check that the political tick is not called from `Step` or `Draw`.
6. Snapshot comparison.
7. Package smoke test for the latest build.

### Trigger policy

- Domain and content tests run on every pull request that changes political code, content, save
  code, turn order, ownership, or diplomacy.
- Save and migration tests run on every pull request that changes serialized political state.
- Full platform packaging can remain scheduled or workflow-triggered if its duration is high, but
  at least one supported platform must compile for every pull request.
- Release branches require the complete test matrix.

### Environment isolation

Tests must use fixed temporary folders and remove their own artifacts. They must not overwrite
user saves or depend on files outside the repository.

## 16. Development inspector

The original proposal calls for a campaign inspector. This is valuable but must be read-only for
authoritative state unless a deliberate debug command is used.

### Inspector views

- Current schema and campaign version.
- Actors, relations, legal status, alignment, and knowledge.
- Negotiations and proposals.
- Obligations and treaties.
- Conflicts, alignments, participants, and fronts.
- Campaign phases, flags, decisions, and effects.
- Economy and loyalty causes.
- RNG state and last operations.
- Legacy projections and validation mismatches.

### Debug commands

Development-only commands may:

- Force a phase.
- Set a flag.
- Spawn a negotiation.
- Advance a front one turn.
- Reveal knowledge.
- Reload a fixture.
- Verify content references.

These commands must be unavailable or clearly separated in production. They must not be required
for normal game progression.

## 17. Production safety

### Transaction boundary

A strategic political transaction should:

1. Validate all referenced records.
2. Prepare the new state.
3. Apply effects through the operation ledger.
4. Validate invariants.
5. Commit the result.
6. Write logs and derived projections.

If validation fails, the transaction should abort before autosave. The player should retain the
last valid save.

### Crash and interruption safety

- Autosave should occur after a complete political transaction.
- Save should not occur halfway through state mutation.
- A retried command should be safe.
- A save interrupted during file writing should retain the previous valid save where the platform
  permits.

### Failure visibility

Errors should include:

- Actor, conflict, front, decision, campaign, or operation ID.
- Turn and schema version.
- Relevant validation path.
- Recovery instruction for the player when safe to continue.

Internal details may be logged, but the player-facing message should be actionable.

## 18. Release gates

### Gate A: Architecture foundation

- Actor IDs and registry exist.
- Political schema and migration chain exist.
- Legacy save loads unchanged.
- Deterministic harness exists.
- Compatibility adapter has one writer for migrated fields.

### Gate B: Vertical slice

- Three actors.
- One conflict and one front.
- One persistent negotiation.
- One deadline decision.
- One tithe obligation.
- Minimal loyalty and economy consequence.
- Actor-backed territory projection.
- Save and reload at every meaningful state.
- Repeated deterministic run produces the same snapshot.
- Player can understand the scenario without debug tools.

### Gate C: NPC autonomy

- Off-screen goals.
- Legal status, internal support, and cohesion.
- Grievances and obligations.
- One alignment change.
- One successor path.

### Gate D: System completeness

- Full relation dimensions.
- Authority-scoped recognition.
- Knowledge and rumor.
- Economy, reserves, logistics, and shortages.
- Conflict, fronts, campaigns, decisions, and consequences.
- Post-conflict settlement and aftermath.

### Gate E: Content and UX

- Actor dossier.
- Negotiation screen.
- Decision queue.
- Crisis view.
- Chronicle filters.
- Economy panel.
- Content validator and authoring example.
- One non-canon crisis of comparable structural complexity to the Badab benchmark.

### Gate F: Production

- Save migration matrix passes.
- Determinism and scale fixtures pass.
- Three-platform build passes.
- Legacy gameplay smoke tests pass.
- Performance budget met.
- Content and localization complete for the shipped slice.
- No known state-corruption or double-application defect.

## 19. Dependency-ordered roadmap recommendation

The original Phase 0 to 4 order should not be retained mechanically. The recommended order is:

### Milestone 0: Baseline and test harness

- Capture current behavior.
- Add deterministic fixtures and legacy save fixtures.
- Audit political writers and turn order.
- Establish CI gates.

### Milestone 1: Actor identity and persistence

- Actor IDs and registry.
- Political schema.
- Compatibility adapter.
- Actor-backed ownership fields.
- Save and migration foundation.

### Milestone 2: Diplomacy kernel

- Directed multidimensional relations.
- Knowledge and confidence.
- Negotiation, proposal, and term.
- Obligations and legal status.
- One player-facing actor negotiation.

### Milestone 3: Vertical slice

- Three actors.
- One conflict and front.
- One deadline decision.
- One tithe and economic consequence.
- Minimal loyalty consequence.
- Deterministic save/load.
- Minimal dossier, negotiation, decision, and crisis UI.

### Milestone 4: NPC Chapters and autonomy

- Aggregate Chapters, leaders, goals, grievances, and internal support.
- Off-screen action policy.
- Legal status and secession path.
- Strategic fleet orders.
- Succession.

### Milestone 5: Economy and logistics

- Production, upkeep, reserves, shortages, and route supply.
- Migrated tithe and trade.
- NPC allocation policy.
- Economy interface and balance fixtures.

### Milestone 6: Conflict, campaigns, and aftermath

- Full multipartite conflict and front rules.
- Campaign director, triggers, effects, and decisions.
- Peace, collapse, victory, and postwar consequences.
- Chronicle and rumor integration.

### Milestone 7: Scale and authoring

- Multiple actor types.
- Institutions, governors, and fleets as actors where justified.
- Authoring tools, validator, inspector, and examples.
- Performance and content scale.

### Milestone 8: Badab-like authored content

- First compact non-canon crisis.
- Structural comparison with Badab.
- Then a literal Badab campaign only if the project owner chooses that scope.

This order puts diplomacy inside the first vertical slice, postpones broad content until the
core is proven, and preserves all original Phase 3 onward scope for later milestones.

## 20. Risks and mitigations

| Risk | Early warning | Mitigation | Owner |
| --- | --- | --- | --- |
| Two political truths | Map, economy, and UI disagree | One registry, one adapter, snapshot both state and projections | Architecture |
| Legacy event sequence changes | Random outcomes differ with identical inputs | Dedicated political RNG and baseline sequence test | Architecture and QA |
| Save migration loses value | Requisition, fleets, or ownership differ | Explicit invariants and migration fixtures | QA |
| Scope explosion | More actors, campaigns, and UI arrive before the slice works | Enforce vertical-slice gate before broad content | Project owner |
| Hidden political math | Players cannot explain outcomes | Cause-based UI, knowledge state, previews | Design and UX |
| Callback dialogue spreads | UI mutates relations and war directly | Command and result boundary | Architecture |
| Badab pastiche | Generic systems contain canon-specific rules | Use a non-canon structural benchmark first | Design |
| Relation score inflation | Every action changes many dimensions | Named causes, limited policy, inspectable change | Systems |
| Fake agency | One choice controls every actor | NPC goals, mandates, material leverage, off-screen agency | Systems and design |
| Autonomy feels random | Secession occurs without inspectable causes | Derived projections and no direct random flag | Systems and QA |
| Economy double charges | Player loses income twice | Category migration matrix and one calculation owner | Economy and QA |
| Content breaks at runtime | Unknown effect or localization key | Build-time validation and fixture execution | Content and QA |
| UI overload | Players ignore the new political screens | Overview-first design and progressive disclosure | UX |
| Performance regression | Map frame rate drops during political turns | Turn-bound work, indexed queries, scale budgets | Architecture |
| Same-faction tactical fights remain unclear | Strategic result differs from battle rule | Clearly document strategic-only limitation or design tactical IDs separately | Project owner and systems |

## 21. Decisions required from the project owner

1. Is the first public goal a systems prototype, a playable political alpha, or a complete authored
   campaign?
2. Must every legacy save load without any balance adjustment?
3. Can a balance-neutral migration add an initial tithe obligation when the old save had only
   aggregate tribute, or must the first release remain observational?
4. How much of the player's internal Chapter loyalty can be exposed before its causes are audited?
5. Should the first release support same-faction tactical combat between Chapters, or is strategic
   front resolution sufficient?
6. Which actor types are required in the first content beyond Chapters, the player, and an
   Imperial authority?
7. How much actor-specific detail should a player inspect before negotiation?
8. Is literal Badab content a confirmed release goal, or only a future benchmark?
9. What is the acceptable save-size and turn-time increase?
10. Which existing localization languages must the first political release support?
11. Is player knowledge explicitly fogged, or only uncertain?
12. Which platform is the primary acceptance target for interaction and accessibility?

The architecture does not need all answers before Milestone 0 and 1. It does need them before
Gate B is signed off.

## 22. Deferred scope

- A generic automated GameMaker test framework larger than the project needs.
- Full replacement of the save framework.
- A visual campaign editor before content contracts stabilize.
- Real-time telemetry collection.
- Multiplayer synchronization.
- A complete simulation of every fleet.
- Automated narrative generation.
- A full Badab campaign before the generic slice passes.

## 23. Final recommendation

`RECOMMENDED`: establish baseline fixtures, save migration tests, and a deterministic domain
harness before adding visible political behavior.

`RECOMMENDED`: use a dependency-ordered roadmap with diplomacy inside the first vertical slice,
not after conflicts and NPC Chapters are complete.

`RECOMMENDED`: require schema, reference, and runtime validation for authored political content.

`RECOMMENDED`: treat save compatibility, deterministic turn order, legacy random-event behavior,
and player comprehension as release gates.

`RECOMMENDED`: preserve the original proposal's conflict, front, campaign, decision, tool, and
postwar scope, but place it after the actor, diplomacy, autonomy, and economy foundations it
actually depends on.

`DEFERRED`: literal Badab content and broad authoring until a non-canon crisis proves the same
structural capabilities.

# PROPUESTA BADAB - Dependency-Ordered Roadmap

Date: 2026-12-12
Status: owner decisions resolved; implementation not authorized
Implementation: none

## 1. Roadmap purpose

This roadmap implements the accepted direction in `SINTESIS.md`. It reorganizes the original
DeepSeek proposal by dependencies rather than preserving its mechanical Phase 0 to 4 order.

The roadmap covers the full visible scope of the original proposal, including multipartite
conflict, fronts, decisions, campaign direction, off-screen simulation, postwar consequences,
authoring tools, UI, and content. It adds the base-system work required to make that scope
credible: actors, diplomacy, political AI, autonomy, loyalty, economy, knowledge, legal
recognition, persistence, and QA.

This is a design and delivery roadmap. It does not authorize game-code changes by itself.

## 2. Roadmap principles

1. **One vertical slice before broad features.** Prove the whole chain with one small crisis.
2. **Diplomacy is a foundation, not content.** Actor-to-actor negotiation appears inside the
   first slice.
3. **One authoritative writer per state.** Legacy projections are explicit and tested.
4. **Persistence and determinism arrive first.** They are part of the first slice, not cleanup.
5. **Design first, migrate explicitly.** The target model is not constrained by old-save parity. Legacy data is migrated only through reviewed paths that preserve integrity.
6. **Aggregate first.** NPC Chapters, fleets, and conflicts begin at strategic scale.
7. **Effects are data.** Content references registered conditions and effects, not callbacks.
8. **Causes are visible.** Political outcomes are explainable without hidden random formulas.
9. **Badab is a benchmark, not the critical path.** Literal content comes last.
10. **Every milestone is independently releasable or safely reversible.** A failed milestone must
    not corrupt existing saves or gameplay.

## 3. Dependency graph

```text
M0 Baseline, contracts, and test harness
    |
M1 Actor identity, schema, and compatibility
    |
M2 Diplomacy, knowledge, legal status, obligations, decisions
    |
M3 Complete non-canon vertical slice
    |
M3A Limited political alpha packaging and public release gate
    |
M4 NPC Chapters, autonomy, and full loyalty causes
    |
M5 Economy, logistics, reserves, and shortages
    |
M6 Full conflict, campaign, settlement, and aftermath
    |
M7 Full political UX, authoring tools, and localization
    |
M8 Scale, performance, and non-canon structural benchmark
    |
M9 Optional literal Badab campaign
```

M2 can begin domain prototyping only after the M1 contracts are stable. UI prototypes may be
designed earlier, but they cannot become authoritative implementations before the corresponding
domain service exists.

## 4. Scope mapping to the original proposal

The original phase numbers remain useful as scope labels, not as build order.

| Original scope | Roadmap destination |
| --- | --- |
| Phase 0: preparation, actors, schema, adapter | M0 and M1. |
| Phase 1: director, decisions, one migrated event | Decision service in M2, director in M6, one non-canon event in M3. |
| Phase 2: NPC Chapters and off-screen behavior | M4. |
| Phase 3: multipartite conflict, actor control, sieges, supply, blockade | Minimal form in M3, full form in M6, economy integration in M5. |
| Phase 4: war UI, resolution, postwar effects, tools, content | Limited political alpha packaging in M3A, settlement and aftermath in M6, tools and UI in M7, benchmark in M8, optional Badab content in M9. |

No original Phase 3 feature is dropped. It is moved behind the dependencies it actually needs.

## 5. Owner decision gates

The owner decisions below were resolved on 2026-12-12. The table records each decision gate and
its accepted resolution. Reopening a decision requires a new entry in `DECISION_LOG.md` and a
review of any completed milestone that depended on it.

| Gate | Decisions | Accepted resolution |
| --- | --- | --- |
| M0 scope and exit | OD-09 | Measure the current baseline, then derive explicit limits and regression thresholds for strategic tick, save, load, migration, UI queries, memory, and political-state growth. |
| M1 exit | OD-02 | Design first. Classify legacy save shapes and implement only explicit, integrity-preserving migration paths. |
| M3 start | OD-03, OD-05, OD-06, OD-07, OD-11 | Exact tithe mapping only; aggregate fronts only; player, NPC Chapter, and authority actors; functional known-information dossier; evidence-based uncertainty without a separate fog system. |
| M3A scope | OD-01 | The first public build is a limited political alpha, not a raw internal prototype and not a complete campaign. |
| M3A start | OD-10, OD-12 | Localization-ready keys, complete English source, documented Chinese fallback coverage; Windows, macOS, and Linux validation with the same keyboard and accessibility rules. |
| M4 exit | OD-04 | Keep the legacy loyalty number visible and add named causes until the full dimension model is audited and calibrated. |
| M9 start | OD-08 | Literal Badab remains optional and requires explicit owner approval. |

## 6. M0 - Baseline, contracts, and test harness

### Objective

Establish a safe baseline before changing visible game behavior. Capture current behavior, map
the turn order, audit political writers, and create a deterministic test foundation.

### Dependencies

None. This is the first implementation milestone.

### Scope

#### Repository baseline

- Record current startup, save/load, income, trade, diplomacy, random-event, fleet, battle, and
  quest behavior relevant to the overhaul.
- Create representative legacy save fixtures from known release shapes and classify each fixture by
  its intended migration path.
- Create a baseline fixture for legacy random-event selection and controller state.
- Define the current turn sequence around `scr_end_turn()`, controller `Alarm_5`, star AI, fleet
  AI, problems, audiences, and random events.

#### Writer audit

Inventory and classify:

- Writes to `disposition[]`.
- Writes to `faction_status[]`.
- Writes to `p_owner` and related ownership fields.
- Writes to `loyalty` and `loyalty_hidden`.
- Reads of ownership that affect economy, trade, AI, battles, or maps.
- Every legacy random event that can affect political meaning.
- Every place where an audience or popup applies an immediate political effect.

Each entry receives one classification:

- Migrate through the adapter.
- Preserve as legacy-only.
- Explicitly exempt and document.
- Replace in a later milestone.

#### Test harness

- Add a deterministic fixture runner and plain-data fixture format.
- Add canonical state snapshots with stable ordering.
- Add a migration-test entry point.
- Add a legacy random-sequence comparison.
- Add a content parse and schema-validation entry point.
- Add a focused performance timer for strategic ticks, save, load, migration, UI queries, and
  memory-state measurements.

#### Contract freeze

- Confirm the actor, relation, fact, knowledge, legal, obligation, diplomacy, conflict, front,
  decision, campaign, economy, loyalty, and save contracts in `SYSTEMS/`.
- Resolve the specific inconsistencies corrected during synthesis.
- Record final field ownership and one-writer rules.
- Define the first political schema version and migration chain shape.

### Explicitly excluded

- New political UI.
- New player-visible diplomacy behavior.
- NPC Chapters.
- New conflict simulation.
- Economy replacement.
- Campaign content.

### Exit criteria

- A baseline save is classified for its future migration path. It either loads through an explicit
  path or fails loudly as unsupported, without modifying the original file.
- A deterministic fixture can run twice and produce the same canonical state.
- The legacy random-event fixture produces the same sequence before and after test-harness work.
- Every audited legacy political writer has a migration classification.
- The turn-order map identifies the intended political tick location.
- The content validator rejects a deliberately invalid fixture with an exact path and identifier.
- Performance, save-size, load-time, migration, UI-query, and memory baselines are recorded.
- Explicit absolute budgets and regression thresholds are derived from those baselines before M0
  exits.

### Rollback

The harness must not alter production behavior. Any test-only integration should be removable
without changing saves or gameplay.

## 7. M1 - Actor identity, schema, and compatibility

### Objective

Introduce the actor and political-state foundation without constraining the target model to
legacy outcomes.

### Dependencies

- M0 exit criteria.
- OD-02 accepted and the M0 budgets recorded.
- Legacy fixtures are classified as migratable, intentionally transformed, or unsupported.

### Scope

#### Actor registry

- Implement stable actor IDs and the actor registry.
- Support the player, compatibility macro-faction actors, and one test NPC actor.
- Support actor types, tags, lifecycle, capabilities, goals, and references.
- Keep display names separate from IDs.

#### Political schema

- Add a dedicated political save section with `political_schema_version`.
- Implement explicit plain-data serialization and reconstruction.
- Add schema 0 to schema 1 migration for explicitly classified baseline shapes.
- Reject unsupported or ambiguous legacy shapes loudly without modifying the original save.
- Reject unknown future versions loudly.
- Validate cross-references after all save parts load.

#### Compatibility adapter

- Create one adapter for migrated `disposition`, `faction_status`, ownership, and future fields.
- Keep legacy fields authoritative until their migration milestone.
- Make new system writes update legacy projections only through the adapter.
- Provide read-only projections for existing UI.

#### Actor-backed territory

- Add persistent `p_owner_actor` and a durable location ID.
- Add recognized owner, effective controller, and occupant references.
- Implement one atomic transfer path.
- Route audited legacy ownership writes through that path or document exemptions.
- Keep `p_owner[eFACTION]` synchronized as the compatibility projection.
- Add optional `actor_id` and strategic order IDs to enemy fleets.

#### Facts, knowledge, and relations

- Implement the shared fact registry with stable scoped keys.
- Implement observer-specific knowledge entries.
- Implement sparse directed relation records with per-dimension confidence.
- Implement derived stance as a rebuildable projection.
- Do not add debt, obligation, legal status, or recognition to relation records.

#### Authored political definitions

- Add the smaller NPC Chapter political definition format.
- Add a minimal actor definition example.
- Validate actor, fact, capability, and reference data before gameplay.

### Explicitly excluded

- Persistent negotiations.
- New relation-changing behavior in legacy dialogue.
- Full ownership migration of every legacy path.
- NPC goal execution.
- New legal recognition or obligations.
- Visible new political screens beyond development inspection.

### Exit criteria

- Two actors with the same `faction_ref` retain distinct IDs, names, capabilities, goals, and
  relations.
- Actors, facts, knowledge, relations, and ownership survive save/load.
- Classified legacy fixtures load through an explicit migration path with a valid political state;
  unsupported fixtures fail loudly without modifying the original file.
- `p_owner_actor` and `p_owner` remain consistent through one transfer path.
- A relation can differ in trust, fear, respect, affinity, hostility, and tension while sharing
  the same opinion.
- A fact can be confirmed globally and rumored for one observer.
- A relationship update does not require direct mutation of unrelated legacy arrays.
- Existing battles, fleets, and ownership aggregation continue to work.
- Migration does not grant or remove resources silently.

### Rollback

The political section can be absent or ignored by an earlier build through schema detection.
Legacy data must remain sufficient to run the game without the new layer.

## 8. M2 - Diplomacy, knowledge, legal status, obligations, and decisions

### Objective

Build the reusable political negotiation engine and the durable records on which it depends.

### Dependencies

- M1 exit criteria.
- Actor, fact, knowledge, and relation contracts stable.

### Scope

#### Common negotiation engine

- Implement negotiation, proposal, and term as separate persistent records.
- Implement offer, request, demand, threaten, guarantee, apologize, and forgive action types.
- Implement a small generic term vocabulary.
- Implement accepted, accepted with conditions, rejected, countered, delayed, misunderstood,
  leaked, expired, withdrawn, and broken outcomes.
- Preserve every proposal and counteroffer in history.
- Evaluate terms from the target actor's goals, relations, knowledge, traits, mandates, and current
  pressure.
- Use deterministic evaluation. Probability, if used, is explicit and persisted.

#### Authority and knowledge

- Implement mandates with principal, agent, jurisdiction, allowed actions, and validity.
- Prevent delegates from binding a principal outside their mandate.
- Ensure actors evaluate only known or suspected facts.
- Expose broad political reasons for outcomes without raw score percentages.

#### Legal status and recognition

- Implement authority-scoped legal status and recognition records.
- Support jurisdiction and validity period.
- Support conflicting recognition by different authorities.
- Expose legal status summary only as a derived player-facing label.

#### Obligations and treaties

- Implement durable obligations with parties, amount, deadline, status, basis, and breach
  consequences.
- Support scheduled, due, paid, partially paid, deferred, disputed, repudiated, forgiven, and
  expired states.
- Implement treaty records independently from relation and conflict alignment.
- Implement durable operation IDs for transfers, obligations, and treaty creation.

#### Decisions

- Implement persistent decisions with recipient, deadline, requirements, options, default
  outcome, and selected state.
- Support blocking and non-blocking decisions.
- Apply default outcomes exactly once.
- Explain unavailable options without exposing hidden formulas.
- Integrate decisions with the existing popup and audience patterns as presentation only.

#### Legacy diplomacy adapter

- Keep existing faction audiences operational.
- Represent selected major-faction audiences as legacy negotiations driven by current dialogue.
- Do not add new branches to `scr_dialogue.gml` for the new engine.
- Add one NPC Chapter audience using only the new model.

### Explicitly excluded

- Full conflict and front simulation.
- NPC off-screen goal execution.
- Full economy and tithe migration.
- A new complete negotiation screen.
- Literal Badab dialogue.

### Exit criteria

- An NPC actor requests a specific term and evaluates the player's answer.
- A proposal can be accepted, rejected, countered, delayed, or expired.
- A counteroffer references its parent proposal and can be accepted.
- Accepted terms create the exact durable effects.
- A delegate cannot exceed its mandate.
- An actor cannot use a fact absent from its knowledge state.
- Fear without credible capability does not create leverage.
- An expired decision applies its default outcome exactly once.
- A broken obligation creates the configured trust and grievance effects without automatically
  declaring war.
- Negotiation, proposal, term, decision, obligation, legal status, and history survive save/load.
- Legacy faction diplomacy retains its current player-visible outcome.

### Rollback

New NPC negotiation can be disabled while the legacy audience path remains intact. No legacy
save receives new obligations or decisions without an explicit migration.

## 9. M3 - Complete non-canon vertical slice

### Objective

Prove the architecture with one small crisis that crosses every critical system.

### Dependencies

- M2 exit criteria.
- OD-01 accepted.
- OD-03, OD-05, OD-06, OD-07, and OD-11 resolved or using defaults.

### Scope

#### Slice scenario

- Three active actors: player Chapter, NPC Chapter, and one authority actor.
- One multipartite conflict with two alignments and one neutral participant.
- One front at one stable location.
- One tithe obligation and one persistent negotiation.
- One deadline decision with a default outcome.
- Minimal production, upkeep, reserve, and supply state.
- One economic cause that changes loyalty, suspicion, or cohesion.
- Confirmed evidence, one disputed claim, and one rumor or uncertainty.
- Outcomes including settlement, recognition, and secession.

#### Conflict and front minimum

- Implement conflict participants, alignments, neutrality, and phase.
- Implement one aggregate front with strength, supply, fortification, cohesion, and outcome.
- Implement atomic capture, withdrawal, stalemate, and negotiated transfer.
- Keep existing `PlanetProblem` behavior beside the front.
- Do not require same-faction tactical combat.

#### Decision and campaign minimum

- Use a campaign-like orchestration layer to schedule the slice's decision and phase changes.
- Keep the minimal case data-driven enough to exercise the future director contract.
- Do not implement the full trigger, effect, and content framework yet.

#### Economy and loyalty minimum

- Add one obligation assessment and payment state.
- Add minimal production, upkeep, reserve, and supply values.
- Add named causes for institutional loyalty, suspicion, and cohesion.
- Keep legacy income authoritative except for the explicitly migrated tithe path.
- Do not split legacy player loyalty in this milestone.

#### Minimum player surfaces

- One actor dossier with progressive disclosure of known public status, directed relations,
  confidence and source, goals, grievances, obligations, legal status, mandate, capabilities, and
  evidence quality.
- One negotiation screen with terms and consequence preview.
- One decision queue and decision detail.
- One crisis view.
- One economy summary.
- Chronicle entries that distinguish fact, claim, and rumor.
- A development inspector for the slice.

#### Persistence and QA

- Save before decision resolution.
- Save during negotiation.
- Save during the front.
- Save after decision and after front outcome.
- Compare an uninterrupted run with a save/reload continuation.
- Compare the legacy random sequence during the crisis.
- Run a no-debug comprehension test with a player unfamiliar with the implementation.

### Explicitly excluded

- Full actor type coverage.
- Full NPC Chapter behavior.
- Full economy and logistics.
- Full campaign authoring system.
- Multiple simultaneous fronts.
- Literal Badab content.
- Full replacement of the legacy diplomacy screen.

### Exit criteria

- The slice starts, advances, resolves, and has a coherent postwar record.
- All five actor requirements are met with three actors.
- Diplomacy changes the crisis state and creates persistent consequences.
- One front changes control or ends through a non-capture outcome.
- The player receives one timed decision with a meaningful default outcome.
- Economic and loyalty consequences are caused and inspectable.
- A save/reload at every meaningful boundary resumes the same crisis.
- The same seed, state, and choices produce the same canonical outcome.
- Legacy random events, income, fleet behavior, and saves remain operational.
- A player can explain what happened, what was promised, and who learned the result without debug
  tools.
- The actor dossier, negotiation, decision, crisis, economy, and chronicle surfaces use one
  consistent terminology and state source.
- The actor dossier exposes only observer-known information and labels confidence, source, and
  evidence quality without revealing hidden intent or undiscovered knowledge.
- Confirmed facts, disputed claims, rumors, and unknown information remain distinct in every
  political surface. Unknown values are never rendered as zero.

### Release gate

This is the central architecture gate. Do not begin broad actor or campaign content if the slice
cannot be saved, resumed, explained, and reproduced.

### Rollback

The slice is a separate scenario and state bundle. It can be disabled without changing the
legacy campaign loop or modifying original legacy save files.

## 9A. M3A - Limited political alpha packaging

### Objective

Package the validated M3 slice as the project's first public, player-facing build. M3A turns a
technical success into a coherent product without expanding the political architecture or
starting a complete campaign.

### Dependencies

- M3 exit criteria.
- OD-01 accepted.
- OD-10 and OD-12 resolved or using their defaults.

### Scope

#### Public alpha definition

- Publish one complete non-canon crisis as the alpha's only guaranteed political scenario.
- State the alpha's scope, limitations, supported platforms, supported-save policy, and localization
  fallback status clearly.
- Keep literal Badab content outside this build.
- Label the build as a limited alpha, not a complete campaign or a stable release.

#### Onboarding and comprehension

- Introduce actors, directed relations, obligations, evidence, rumors, legal status, decisions,
  fronts, the legacy loyalty number with its named causes, and the chronicle through the crisis
  itself.
- Provide concise contextual explanations at the point of first use.
- Avoid developer terminology, hidden score percentages, and unexplained outcome changes.
- Include a short reference for the player-facing political state and available actions.

#### Balance and presentation

- Tune the single crisis for a coherent arc, meaningful alternatives, and understandable
  consequences.
- Ensure the default decision outcome, negotiation outcomes, and front outcomes are not
  predetermined or obviously scripted.
- Use one consistent terminology set and one visible state source across all alpha surfaces.
- Keep unfinished or uncertain systems out of the public build rather than exposing debug
  placeholders.

#### Localization, platforms, and accessibility

- Give every new player-facing string a localization key from the start.
- Keep the English source complete and reviewed for the alpha.
- Use the approved English fallback for Chinese strings that do not yet have a reviewed translation.
- Publish the alpha's Chinese translation-coverage matrix and list every fallback string.
- Complete the full current-language localization by M7.
- Validate the alpha on Windows, macOS, and Linux.
- Validate keyboard navigation, focus order, tooltips, text scaling, and UI density.
- Keep political interaction responsive at the supported resolutions and desktop scaling values.
- Document any accessibility limitation that cannot be resolved in the alpha.

#### Saves and compatibility

- Verify each classified legacy save shape through its reviewed migration path and document every
  intentional behavioral difference.
- Verify unsupported or ambiguous legacy shapes fail loudly without modifying the original file.
- Verify alpha saves load, resume, and preserve the crisis through every meaningful boundary.
- Define the forward-migration contract for saves produced by this alpha.
- Provide a clear recovery path for alpha saves that cannot be loaded by a later build.
- Test migration against every supported political schema version.

#### QA and basic support

- Run the deterministic fixture and the complete player path on Windows, macOS, and Linux.
- Run a no-debug comprehension pass with players unfamiliar with the implementation.
- Reject the build for any known save corruption, double application of an effect, unrecoverable
  progression lock, or non-deterministic critical-path result.
- Publish known issues, supported-save rules, reporting instructions, and a feedback template.
- Separate feedback triage from changes that would expand the alpha's architecture.

### Explicitly excluded

- Literal Badab content.
- A complete authored campaign.
- Multiple political scenarios.
- Full NPC Chapter autonomy coverage.
- Full economy and logistics replacement.
- Same-faction actor-specific tactical combat.
- Console support unless it is already part of the current release contract.
- Complete reviewed translation of every alpha political string into Chinese before M7.

### Exit criteria

- A new player can start, understand, complete, and review the alpha crisis without debug tools
  or external documentation.
- The player can explain the actors' goals, the known evidence, the agreed terms, the deadline,
  the front outcome, and the resulting chronicle entries.
- Every alpha string has a valid localization key, the English source is complete, and the Chinese
  fallback coverage matrix contains no missing or unknown key.
- Windows, macOS, and Linux pass validation with the same keyboard and accessibility rules.
- Classified legacy fixtures load through reviewed migration paths with no silent resource change;
  unsupported fixtures fail loudly without modifying the original file.
- Alpha saves resume at every meaningful boundary and follow the documented forward-migration
  contract.
- The same seed, state, and choices reproduce the same canonical outcome after reload.
- The build has no known blocker defect and publishes its known issues and support instructions.
- The alpha can be disabled or withdrawn without modifying original legacy save files or corrupting
  the legacy campaign loop in supported paths.

### Release gate

This is the first public release gate. Passing M3A permits a limited political alpha build. It
does not declare the new architecture stable or complete.

### Rollback

The alpha scenario, onboarding, and political presentation are isolated from the legacy campaign
loop. A failed alpha can be disabled or withdrawn while original legacy save files remain
untouched.

## 10. M4 - NPC Chapters, autonomy, and full loyalty causes

### Objective

Turn the slice's single NPC Chapter into a reusable class of autonomous political-military
actors with internal politics and off-screen agency.

### Dependencies

- M3A exit criteria.
- OD-04 resolved or using the default.

### Scope

#### Aggregate NPC Chapters

- Use the smaller political definition format.
- Add doctrine, political methods, leader, aggregate capability, fleet posture, homeworld, and
  recruiting-world seed.
- Add leader legitimacy, tenure, traits, rival claimants, and succession.
- Add materialization only when the player meets the Chapter.

#### Goals and grievances

- Implement generic goal records with priority, target, progress, deadline, and outcomes.
- Implement grievance records with cause, severity, age, legitimacy, publicity, and resolution.
- Connect unpaid obligations, refused support, territorial seizure, failed promises, and similar
  events to named grievances.
- Retain the rational reason for every NPC action.

#### Autonomy

- Replace any direct autonomy slider with derived projections.
- Implement legal status policies, practical alignment, institutional loyalty, military confidence,
  economic self-sufficiency, external support, internal support, and cohesion.
- Support reform, unrecognized autonomy, recognized autonomy, secession, reconciliation,
  excommunication, and return to integration.
- Support a Chapter becoming autonomous without becoming a Chaos actor.

#### Internal politics

- Implement loyalists, reformists, separatists, and uncommitted support.
- Implement cohesion and dissent records.
- Support external sponsorship of reformist or separatist factions.
- Keep company-level politics deferred.

#### Off-screen agency

- Implement per-turn goal selection, deadlines, and immediate commitments.
- Add slower goal, coalition, and autonomy evaluation.
- Support payment, negotiation, reinforcement, withdrawal, raiding, defense, expansion,
  alignment changes, patronage, suppression, reconciliation, and succession.
- Generate logs and rumors for important off-screen actions.

#### Strategic fleet integration

- Add strategic orders: raid, defend, escort, reinforce, withdraw, return, and front assignment.
- Let existing fleet AI execute orders.
- Prevent legacy AI from overwriting actor-backed control.
- Preserve fleet `owner` and add optional actor ID.

#### Full loyalty cause model

- Introduce institutional loyalty, personal loyalty, suspicion, prestige, honor traits, and
  cohesion through named causes.
- Keep legacy `loyalty` and `loyalty_hidden` authoritative until each cause path is audited.
- Add recovery, compensation, apology, restitution, and permanent scar behavior.
- Add inspection evidence separate from institutional hostility.

### Explicitly excluded

- Full company-level internal factions.
- Every NPC Marine as an actor.
- Playable NPC leaders.
- Unique tactical rosters or animations for every Chapter.
- A rewrite of fleet pathfinding and combat.
- Full company economy for every NPC.

### Exit criteria

- Two NPC Chapters with the same `faction_ref` have distinct leaders, goals, capabilities, and
  relations.
- An NPC Chapter can request a commitment and remember the player's answer.
- Unpaid obligations and refused requests create persistent grievances.
- Legal status, practical alignment, institutional loyalty, and cohesion can differ.
- A Chapter can become autonomous without becoming a Chaos actor.
- A Chapter can join, leave, switch sides in, or be expelled from a conflict.
- Off-screen Chapters can change strength, resources, commitments, and relations without player
  input.
- One reproducible scenario can be prevented from seceding through diplomacy.
- Another can be provoked into secession through consistent failed obligations.
- A defeated Chapter can produce a valid successor actor.
- Existing enemy fleets, battles, ownership aggregation, and AI continue to work.
- Legacy loyalty remains authoritative only while required by an approved migration path; every
  intentional difference is documented.

### Rollback

NPC Chapter political data and off-screen policy can be disabled while legacy enemy AI continues.
Successor records require explicit migration and reference validation.

## 11. M5 - Economy, logistics, reserves, and shortages

### Objective

Replace the flat strategic economy incrementally with a flow model that supplies credible
material pressure to diplomacy, autonomy, and fronts.

### Dependencies

- M3 exit criteria.
- M4 economy interface available for NPC allocation.
- M2 obligation service stable.

### Scope

#### Strategic resources

- Keep requisition as the player's flexible currency.
- Add aggregate industrial output, food output, strategic stock, fleet capacity, logistics
  capacity, and tithe capacity where required.
- Define actor production, maintenance, reserves, logistics, and shortages.

#### Production and upkeep

- Derive production from controlled, accessible, and protected assets.
- Apply war, control, logistics, and workforce modifiers.
- Include Chapter, fleet, territory, commitment, treaty, and support upkeep.
- Calibrate values against current income before migration.

#### Migration by category

Use the four-stage process for every legacy category:

1. Observation: compute a parallel diagnostic estimate.
2. Projection: display the new estimate while legacy costs still apply.
3. Controlled replacement: move one audited category to the new owner.
4. Retirement: remove redundant fields only after approved-difference and no-double-charge tests.

Migrate in this order unless tests show another safe order:

- Tithe and obligation payments.
- Fleet maintenance.
- Trade and trade delivery.
- Territory upkeep.
- Chapter and fortress maintenance.
- Training and replacement.
- Remaining income and tribute categories.

No category may be deducted by both systems.

#### Logistics and routes

- Reuse current warp routes.
- Add explicit route state: open, disrupted, contested, closed.
- Add supply factor and route-distance effects.
- Add system and route-segment blockades.
- Add convoy, breakout, negotiation, withdrawal, and ignore consequences.

#### Reserves and shortages

- Add limited strategic reserves.
- Add named shortage records and recovery states.
- Connect shortages to recruitment, cohesion, commitments, front performance, and aid requests.
- Keep shortages rare and explainable.

#### NPC allocation

- Implement the priority order: survival, active commitments, mandatory obligations, reserve
  target, goals, and diplomatic gifts.
- Make allocation reasons inspectable.
- Make actor-specific resource valuation affect diplomacy.

#### Economy UX

- Show net income, broad sources, upkeep, due obligations, reserves, shortages, and route warnings.
- Keep the main HUD concise.
- Provide a detailed inspector for development.

### Explicitly excluded

- Full commodity markets.
- Worker and population micro-simulation.
- Per-ship cargo ledgers for every NPC fleet.
- Full credit and insurance systems.
- A visual logistics network editor.
- Real-time route simulation.

### Exit criteria

- Production, upkeep, obligations, reserves, and shortages have distinct authoritative state.
- An unpaid tithe creates a persistent obligation and named grievance.
- Payment, deferral, dispute, and repudiation produce different durable outcomes.
- A blockade changes production or supply through an explicit route rule.
- A front can exhaust an actor's logistics capacity.
- A treaty commitment reserves or incurs the configured resources.
- Diplomatic proposals value resources differently according to actor needs.
- NPC Chapters allocate production among defense, commitments, reserves, and goals.
- The player sees a concise summary and can identify why net income changed.
- Existing requisition spending, training costs, and trade remain operational.
- Migration does not grant or remove resources silently.
- The same economy state and turn order produce the same result after reload.

### Rollback

Each migrated category has an independent compatibility switch and approved-difference fixture. A
failing category can return to its legacy owner without reverting unrelated migrations.

## 12. M6 - Full conflict, campaign, settlement, and aftermath

### Objective

Expand the proven minimal mechanisms into the complete reusable conflict and campaign system
described by the original proposal.

### Dependencies

- M3 exit criteria.
- M4 actor, autonomy, and fleet-order contracts.
- M5 economy and logistics contracts.
- Stable decision and obligation services.

### Scope

#### Full conflict model

- Support variable alignments and unaligned actors.
- Support entry, inactivity, withdrawal, switching, defeat, expulsion, and destruction.
- Support coalition cohesion derived from shared enemies, leadership, benefit, treaties, goals, and
  betrayals.
- Support multiple simultaneous fronts.
- Support actor-specific objectives and prevent or fulfill objectives.
- Support coarse conflict phases derived from state or explicit policy.
- Support separate peace and relapse.

#### Full front model

- Support forming, active, contested, besieged, blockaded, awaiting tactical resolution,
  stalemate, captured, withdrawn, and resolved states.
- Support multiple actor forces on each alignment.
- Support strength, supply, local support, fortification, morale, cohesion, exhaustion, command,
  and campaign modifiers.
- Support capture, hold, withdrawal, disengagement, negotiated transfer, destruction,
  stalemate, and suspension.
- Preserve tactical materialization as an optional, one-time strategic fact.

#### Campaign director and definitions

- Implement immutable campaign definitions and mutable campaign instances.
- Implement phases, entry and exit conditions, explicit transitions, triggers, actions, allowed
  decisions, and terminal outcomes.
- Implement a data-driven condition and effect registry.
- Support scheduled and periodic evaluation.
- Support side-effect-free conditions.
- Support deterministic random-roll effects with operation IDs.
- Keep legacy random events as incidents that publish stable facts.

#### Decisions

- Expand blocking and inbox decision behavior.
- Support requirement explanations and preparation.
- Support multiple campaign instances without shared mutable state.
- Support decisions created by actors, conflicts, obligations, shortages, and campaigns.

#### Settlement and aftermath

- Support victory, mutual exhaustion, negotiated peace, separate peace, mediator settlement,
  collapse, and campaign-defined endings.
- Apply territory, actor, relation, treaty, obligation, legal status, legitimacy, casualty,
  veteran, relic, trauma, rumor, and chronicle consequences atomically.
- Create persistent postwar debts, grievances, scars, autonomy changes, and successor claims.
- Preserve resolved conflicts as historical state.

#### Chronicle and rumor

- Add actor, location, crisis, category, certainty, cause, and consequence references.
- Distinguish confirmed fact, report, rumor, and interpretation.
- Add filters for actor, crisis, category, certainty, decisions, and consequences.
- Keep the log as a projection.

### Explicitly excluded

- A visual campaign editor.
- Full generated prose.
- A complete simulation of every fleet.
- Replacing legacy random events.
- Literal Badab content.

### Exit criteria

- A conflict supports two or more named alignments and a neutral participant.
- An actor can enter, withdraw, switch, and leave without losing history.
- A front lasts several turns and resolves through several outcomes.
- Supply, fortification, cohesion, and exhaustion affect the outcome without a hidden tactical
  battle.
- A location can have a recognized owner different from its effective occupier.
- A front awaiting tactical resolution consumes that result exactly once.
- A negotiated settlement changes territory, relations, treaties, and postwar state.
- A conflict can end in stalemate or negotiated peace.
- A campaign definition can be validated without running the game.
- A campaign instance survives save/load with phase, facts, counters, decisions, and linked IDs.
- A repeated trigger cannot duplicate a transfer, decision, treaty, fact, or capture.
- Legacy delayed events and random events continue to function.
- A non-canon crisis can be completed with coherent prewar, wartime, settlement, and postwar records.

### Rollback

Campaign activation can be disabled by definition and campaign ID. Legacy incidents remain
available without a director dependency.

## 13. M7 - Full political UX, authoring tools, and localization

### Objective

Make the complete political system understandable, inspectable, and authorable without turning
the strategic screen into a spreadsheet.

### Dependencies

- M3 minimum UX stable.
- M4, M5, and M6 domain queries stable.
- OD-07, OD-10, OD-11, and OD-12 resolved or using defaults.

### Scope

#### Strategic overview

- Add an exception-driven political panel.
- Show decisions, obligations, negotiations, crises, and important changes.
- Group repetitive background notifications.
- Link every critical or important item to its source context.

#### Actor dossier

- Show identity, type, leader, legal status, alignment, goals, grievances, obligations, conflicts,
  internal support, capability, and known relations.
- Show directed relation dimensions, confidence, source, and recent causes.
- Show authority-scoped legal records and conflicting recognition.
- Respect player knowledge.

#### Negotiation screen

- Show mandate, proposal history, terms, direction, value, cost, deadline, binding status,
  leverage, evidence, and consequence preview.
- Support accept, reject, counter, clarify, investigate, delay, and leave.
- Distinguish known consequences from uncertainty.
- Submit commands rather than mutating state in the UI.

#### Decision queue and detail

- Show deadlines, default outcomes, evidence, uncertainty, options, costs, commitments,
  reversibility, and known consequences.
- Support at most one blocking decision at a time.
- Provide an inbox for other urgent decisions.

#### Crisis view

- Group participants, alignments, fronts, proposals, decisions, obligations, claims, and
  chronology.
- Show phase, objectives, end conditions, and player alignment.

#### Economy panel

- Show net result, sources, upkeep, obligations, reserves, shortages, and route warnings.
- Retain concise legacy display until full migration.

#### Map integration

- Show actor-backed control while preserving tactical faction behavior.
- Add optional conflict, front, blockade, and deadline overlay.
- Update location tooltips to distinguish owner, controller, occupant, supply, legal claim, and
  known uncertainty.

#### Chronicle

- Add metadata, filters, certainty markers, source links, and crisis links.
- Keep fact and rumor chronology separate.

#### Authoring and inspection tools

- Build a campaign and political-state inspector.
- Show phase, flags, decisions, relations, legal records, obligations, conflicts, fronts,
  operations, and RNG state.
- Add development commands to force a phase, set a flag, advance a front, reveal knowledge, and
  validate references.
- Keep these commands unavailable or clearly separated in production.

#### Accessibility and localization

- Support keyboard navigation and visible focus.
- Make tooltips available through focus.
- Avoid color-only critical states.
- Define wrapping and truncation for long names and translated text.
- Use localization keys for all new UI and content.
- Complete reviewed English and Chinese localization for all political UI and content by M7.
- Remove the alpha's English fallback entries after their reviewed Chinese translations pass validation.
- Test at the supported desktop resolution and common scaling settings.

### Explicitly excluded

- A modern dashboard replacing the map.
- Interactive world maps for every political concept.
- Player-designed negotiation workflows.
- Company-level internal management for NPC Chapters.
- A complete chronicle search engine.
- Multiplayer negotiation tools.

### Exit criteria

- The player can identify all decisions and obligations requiring attention this turn.
- The actor dossier distinguishes legal status, alignment, loyalty, cohesion, and relations.
- Relations show direction, confidence, source, and causes.
- The player can distinguish confirmed, reported, rumored, and unknown information.
- All political UI and content have reviewed English and Chinese localization with no remaining
  English fallback entries.
- A negotiation shows each term's direction, value, cost, deadline, and binding status.
- A decision shows its deadline, default outcome, evidence, costs, and reversibility.
- The crisis view links every relevant political subject.
- The map identifies actor-backed control without changing legacy tactical behavior.
- The economy panel explains major changes and due commitments.
- Chronicle entries distinguish fact, claim, and rumor.
- Critical alerts link to source context.
- New political UI supports keyboard navigation and focus.
- New political strings are localization-ready and use IDs rather than display names.
- An invalid content reference fails validation before gameplay.
- A player can complete the non-canon crisis without a debug view.

### Rollback

Each new surface can be hidden without removing domain state. Legacy diplomacy and tooltips remain
available until their replacement is proven.

## 14. M8 - Scale, performance, and non-canon structural benchmark

### Objective

Prove that the generic system is reusable, legible, and performant enough for broader content
before committing to literal Badab.

### Dependencies

- M6 exit criteria.
- M7 exit criteria.
- Content and UI contracts stable.

### Scope

#### Scale

- Expand the scenario fixture to at least 50 actors, 10 conflicts, 30 fronts, 20 campaigns, 100
  negotiations, and 1,000 facts.
- Measure strategic tick time, save size, load time, memory, chronicle growth, validation time,
  and view-query time.
- Add indexes for actor, conflict, front, decision, fact, and location IDs.
- Remove repeated full scans and per-frame derived-state rebuilds.

#### Content breadth

- Add governor, independent fleet, institution, and warband actor examples where their distinct
  authority or behavior is required.
- Add a second non-canon crisis with a different structure.
- Test one crisis based on resource obligation and one based on succession or recognition.
- Confirm that templates do not contain canon-specific exceptions.

#### Template validation

- Exercise `chapter_schism`, `succession_crisis`, `failed_parlay`, `honour_defection`,
  `xenos_opportunism`, `planetary_siege`, `imperial_censure`, `proxy_intervention`, and
  `resource_dispute` as reusable mechanical templates.
- Each template must define mechanics, state transitions, available actions, and possible endings
  without prescribing one canonical story.

#### Balance and scenario QA

- Measure income, upkeep, fleet cost, expedition cost, ally support, recovery time, tithe dispute
  duration, autonomy viability, front duration, and deadline impact.
- Test at least one valid path for each non-canon crisis.
- Confirm that the slice can be completed through diplomacy, force, economy, sponsorship, rumor,
  and abandonment in different combinations.

#### Production hardening

- Run the complete migration matrix.
- Run deterministic fixtures and scale fixtures in CI.
- Run three-platform package builds.
- Verify no runtime method or instance enters a save.
- Verify no unresolved reference or projection mismatch is shipped.

### Explicitly excluded

- A literal Badab campaign.
- Automatic generation of complex literary plots.
- Full procedural lore generation.
- Multiplayer synchronization.
- A generic entity-component system.

### Exit criteria

- The target scale fixture meets the approved performance budgets.
- Two non-canon crises complete with coherent political records and distinct structures.
- Template content contains no Badab-specific rule or effect.
- The same seed and choices produce the same result across repeated and reloaded runs.
- All classified save migrations pass, and unsupported classified shapes fail loudly without
  modifying the original file.
- Three-platform builds pass.
- Legacy gameplay smoke tests pass for unaffected systems, and intentional differences are
  documented.
- No known state-corruption or double-application defect remains.
- The owner can compare the non-canon benchmark with the intended Badab stress test and decide
  whether literal content is justified.

### Rollback

Performance and content breadth are additive. If scale fails, reduce actor and campaign density
without changing the core contracts.

## 15. M9 - Optional literal Badab campaign

### Objective

Author a literal Badab campaign only after the generic benchmark passes and the project owner
confirms that scope.

### Dependencies

- M8 exit criteria.
- OD-08 explicitly accepts literal content.

### Scope

- Define which canon facts are fixed and which may vary.
- Use the generic actor, negotiation, conflict, front, decision, economy, and aftermath systems.
- Author local voice, scenes, claims, rumors, and stakes.
- Reuse campaign templates without adding canon-specific simulation rules.
- Define save-safe campaign activation and cleanup.
- Add Badab-specific balance and scenario tests.

### Explicitly excluded

- Canon-specific mechanics hidden in generic code.
- A second ownership, diplomacy, relation, or conflict system.
- Special-case branches in `scr_dialogue.gml` for Badab.
- Unvalidated full canon scope.

### Exit criteria

- The campaign can be played from start to end.
- Save and load work in every phase.
- Canon-fixed facts remain fixed while permitted outcomes vary.
- Every major decision has deadline, evidence, durable consequence, and postwar trace.
- The campaign demonstrates diplomacy, autonomy, loyalty, economy, conflict, and aftermath.
- The content uses the generic systems without hidden canon exceptions.

### Rollback

A Badab campaign is isolated content and can be disabled without changing the generic systems.

## 16. Cross-milestone test matrix

| Test area | First required milestone | Repeated at |
| --- | --- | --- |
| Legacy save classification and integrity | M0 | M1, M3, M6, M8 |
| Legacy random sequence | M0 | M3, M6, M8 |
| Actor round trip | M1 | M3, M6, M8 |
| Ownership projection consistency | M1 | M3, M6, M8 |
| Relation direction and confidence | M1 | M3, M6, M8 |
| Knowledge isolation | M2 | M3, M6, M8 |
| Negotiation round trip | M2 | M3, M6, M8 |
| Obligation exactly-once behavior | M2 | M3, M5, M6, M8 |
| Decision exactly-once behavior | M2 | M3, M6, M8 |
| Front and capture atomicity | M3 | M6, M8 |
| Economy no-double-charge integrity | M3 and M5 | M6, M8 |
| Legacy player loyalty migration integrity | M3 | M4, M8 |
| NPC off-screen reproducibility | M4 | M6, M8 |
| Successor reference validity | M4 | M6, M8 |
| Content reference validation | M0 | M2, M6, M7, M8 |
| Keyboard and focus coverage | M3 | M7, M8 |
| Platform package build | M0 | M3, M6, M8 |
| Performance and scale budget | M0 | M3, M6, M8 |

## 17. Migration discipline for every milestone

### Observe

- Compute or record the new value without changing player-visible behavior.
- Compare it with the legacy value across representative states.
- Document intentional differences.

### Project

- Display the new value where it is safe.
- Keep legacy writers and deductions active until the category is migrated.
- Never run both calculations as authoritative.

### Replace

- Move one field or effect to one new owner.
- Route all writes through its adapter.
- Run approved-difference and no-double-charge tests.

### Retire

- Remove the legacy field only after no consumer remains.
- Keep support only for explicitly classified save versions. Unsupported shapes fail loudly.
- Document the retired field and schema version.

## 18. Definition of ready for a milestone

A milestone may start when:

- Its dependencies have passed their exit criteria.
- Required owner decisions are resolved or use their recorded defaults.
- The affected system contracts and acceptance criteria are explicit.
- Legacy writers and save impacts are audited.
- Test fixtures and rollback points exist.
- The scope excludes the explicitly deferred features listed for that milestone.

## 19. Definition of done for a milestone

A milestone is complete when:

- Its acceptance criteria pass.
- Deterministic fixtures pass for every changed authoritative state.
- Save and reload pass for every new persistent record.
- Approved migration and projection tests pass for classified legacy shapes; unsupported shapes
  fail loudly.
- Content and references validate before gameplay.
- UI commands do not mutate authoritative state directly.
- Player-facing behavior is explainable through causes, evidence, and deadlines.
- Documentation, decision log, feedback log, and migration notes are updated.
- The rollback path is tested or demonstrably safe.
- No unrelated gameplay change is bundled into the milestone.

## 20. Deferred backlog

The following remain valid ideas but are outside the critical path until the listed milestone
passes:

| Idea | Earliest reconsideration |
| --- | --- |
| Same-faction actor-specific tactical combat | After M8 and explicit owner approval. |
| Full company-level NPC internal factions | After M4 playtest evidence shows aggregate behavior is insufficient. |
| Playable NPC leaders | After M4 and M7. |
| Detailed commodity and population economy | After M5 balance evidence shows strategic categories are insufficient. |
| More actor types | As content requires them after M6. |
| Full procedural lore generation | After M8. |
| Visual campaign editor | After M8 and with proven content demand. |
| Every legacy random event migrated | After M8. |
| Literal Badab campaign | M9 only. |
| Multiplayer political simulation | Outside this roadmap. |

## 21. Roadmap risks and controls

| Risk | Earliest control point |
| --- | --- |
| Baseline is incomplete | M0 exit criteria and writer audit. |
| Actor ownership creates two truths | M1 one-writer adapter and projection tests. |
| Diplomacy becomes a second state system | M2 common engine and durable record contracts. |
| Slice grows into a full campaign | M3 fixed actor, front, decision, and obligation bounds. |
| NPC Chapters become player clones | M4 aggregate definition and strategic scale. |
| Economy changes balance unexpectedly | M5 category-level difference tests, no-double-charge checks, and rollback. |
| Campaign and conflict duplicate state | M6 ownership table and explicit phase boundaries. |
| UI exposes implementation rather than politics | M7 overview-first design and player scenario tests. |
| Content masks generic defects | M8 non-canon benchmark before M9. |
| Performance blocks strategic play | M0 budgets and M8 scale fixture. |

## 22. Final roadmap recommendation

Begin implementation with M0, not with a full Badab campaign and not with a rewrite of
`scr_dialogue.gml`. The critical technical path is M0 through M3: baseline, actors, diplomacy, and
one complete non-canon crisis that can be saved, resumed, reproduced, and understood.

M3A then packages that crisis as the first limited political alpha. Only after M3A passes should
the project expand NPC autonomy, economy, full campaigns, and content. This sequence preserves
the original proposal's ambition while correcting the dependency and migration risks that would
otherwise make the result fragile.

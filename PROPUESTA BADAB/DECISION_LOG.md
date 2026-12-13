# PROPUESTA BADAB - Decision Log

This file records decisions that shape the proposal. A decision is not final merely because it
appears here. Finalized roadmap items should also reference the relevant system specification
and expert review.

Status values: `PROPOSED`, `ACCEPTED`, `DEFERRED`, `REJECTED`, `SUPERSEDED`,
`PARTIALLY SUPERSEDED BY D-032`, `OPEN`.

## D-001 - Use PROPUESTA BADAB as the codename

Status: `ACCEPTED`

The project uses `PROPUESTA BADAB` as the internal codename for the work that enables complex
persistent crises in Chapter Master.

The name refers to Badab War as a benchmark and design reference. It does not require the game
to ship a literal Badab campaign.

## D-002 - Preserve the original DeepSeek proposal

Status: `ACCEPTED`

The source document remains unchanged at:

`PROPUESTA BADAB (Legalmente distinta)/PROPUESTA_CAMPANAS_DINAMICAS.md`

New analysis, synthesis, and roadmap documents belong under `PROPUESTA BADAB/`.

Rationale: preserving the original allows reviewers to compare conclusions with the source and
prevents accidental loss of alternative ideas.

## D-003 - Keep this directory as a design workspace

Status: `ACCEPTED`

Documents in this directory are not game content and must not be copied into `datafiles/`,
`scripts/`, or `objects/` as executable code. Any future implementation requires a separate
technical plan and normal code review.

## D-004 - Merge the Phase 3 onward proposal with the base-system overhaul

Status: `ACCEPTED`

The original proposal begins with actors, a campaign director, and decisions, then reaches
conflict fronts in Phase 3. The project owner wants the work from Phase 3 onward merged with the
intended overhaul of base systems, particularly diplomacy and enemy faction activity.

The final roadmap reorders this work by dependency. It may retain phase labels for traceability,
but no phase begins before the actor, relation, diplomacy, loyalty, decision, and economic
contracts it requires are available.

Rationale: the systems review shows that the original phase boundaries separate properties that
only work together.

## D-005 - Use Badab as a stress test, not a content-first goal

Status: `ACCEPTED`

The first implementation target is a small, reusable vertical slice that demonstrates political
actors, diplomacy, autonomous Chapter behavior, loyalty, economy, and a multi-party front. A
literal Badab campaign can be authored only after those systems pass the slice's acceptance
criteria.

## D-006 - Treat diplomacy as a cross-system dependency

Status: `ACCEPTED`

Diplomacy is the negotiation layer over actor state rather than an isolated dialogue feature.
Autonomy, loyalty, economy, and conflict feed diplomacy, and diplomacy produces durable changes
in those systems.

The first vertical slice includes one actor-to-actor negotiation. Waiting until conflict and
fronts are complete would repeat the dependency error identified by the expert reviews.

Rationale: E-01 and E-02 independently recommend a common negotiation engine, persistent
proposals, and a decision or negotiation that survives save/load.

## D-007 - Prioritize diplomacy, autonomy, loyalty, and economy through dependencies

Status: `ACCEPTED`

Diplomacy is the first player-visible political system. NPC Chapter autonomy, loyalty causes, and
the strategic economy follow in the dependency order defined by `ROADMAP.md`.

Autonomy and loyalty require a minimal economy and legal status in the vertical slice. Full
economic migration follows the NPC actor model. No priority means bypassing the actor, relation,
knowledge, obligation, and persistence dependencies required to make that feature meaningful.

Rationale: E-02, E-03, E-04, and E-05 show that diplomacy, autonomy, loyalty, and economy must
share the same actor state and cause model.

## D-008 - Preserve legacy compatibility through adapters

Status: `ACCEPTED`

The integration strategy adds a political-actor layer while retaining `eFACTION` as the
compatibility contract for existing battles, fleets, sprites, and AI. Wholesale replacement of
`eFACTION` is excluded from the first roadmap.

Migrated legacy fields have one adapter and one writer. Legacy behavior remains authoritative
while its replacement is observed and validated. D-032 permits an intentional behavior change
after the target design is approved; such changes must be documented.

## D-009 - Require new-state save/load and determinism from the first vertical slice

Status: `ACCEPTED`

Actors, facts, knowledge, relations, negotiations, obligations, conflicts, fronts, campaigns,
decisions, economic state, loyalty state, operation records, and RNG state are serializable and
reconstructible.

A vertical slice is incomplete if it cannot be saved and reloaded during an active multi-phase
crisis or if the same state, seed, and choices produce different outcomes.

## D-010 - Separate relations from commitments, recognition, and leverage

Status: `ACCEPTED`

Relations are directed and multidimensional. Opinion, trust, fear, respect, affinity, hostility,
tension, and confidence describe a durable bilateral assessment.

Debt, obligations, treaties, legal status, and recognition are separate durable records. Leverage
is derived from executable capability, vulnerability, cost, evidence, legitimacy, and time. Fear
does not imply credible leverage.

Rationale: collapsing these concepts makes multiple debts, partial payment, jurisdiction-specific
authority, credible coercion, and bilateral peace impossible to represent.

## D-011 - Use knowledge and authority as explicit diplomatic inputs

Status: `ACCEPTED`

Political actors use only facts present in their own knowledge state. Each relation dimension
carries confidence. Legal status and recognition identify the granting authority and jurisdiction.
Delegates may act only within an explicit mandate.

Rationale: the current model has no epistemic state, and a diplomacy engine that uses all global
truth would undermine information, rumors, and institutional ambiguity.

## D-012 - Keep negotiation, proposal, and term as separate records

Status: `ACCEPTED`

A negotiation is a persistent session. A proposal is one immutable offer in that session. A term
is one directed transfer or commitment. Counteroffers reference their parent proposal and retain
history.

Rationale: one record with `proposal` and `counteroffer` fields cannot preserve rounds,
branches, superseded terms, or causal evaluation snapshots.

## D-013 - Split legacy loyalty through audited causes

Status: `ACCEPTED`

The existing `loyalty` and `loyalty_hidden` values remain authoritative legacy state during
migration. New institutional loyalty, personal loyalty, internal cohesion, suspicion, prestige,
and honor are introduced through named causes and accessors. A direct one-to-one mapping from the
current hybrid loyalty value is prohibited.

Honor uses explicit traits and constraints rather than one authoritative scalar.

Rationale: the existing value combines allegiance, suspicion, named crimes, and procedural
effects. A direct conversion would silently corrupt both systems.

## D-014 - Use one writer for actor-backed territory

Status: `ACCEPTED`

`p_owner_actor` is the political source of truth when present. `p_owner[eFACTION]` is its legacy
projection through one transfer adapter. Direct legacy writes to `p_owner` must be audited and
either route through that adapter or be explicitly reconciled.

Recognized owner, effective controller, and occupant remain separate concepts.

Rationale: the current map and economy use `p_owner` as strategic state. Two independent writers
would allow visible ownership, actor ownership, and front results to diverge.

## D-015 - Use a dependency-ordered roadmap

Status: `ACCEPTED`

The roadmap proceeds through baseline and tests, actor identity and schema, diplomacy and
durable records, a complete vertical slice, NPC autonomy, full economy, full campaigns and
aftermath, complete UX and tooling, scale and benchmark, and optional literal Badab content.

The original Phase 0 to 4 order is rejected as a build sequence but retained as scope
traceability.

## D-016 - Prove one complete non-canon vertical slice before broad content

Status: `ACCEPTED`

The first slice contains three active actors, one multipartite conflict, one front, one persistent
negotiation, one deadline decision, one tithe obligation, minimal economy and loyalty
consequences, minimal political UI, and deterministic save/load.

The slice must be understandable without debug tools and releasable or safely reversible as a
separate scenario.

## D-017 - Use aggregate NPC Chapters before detailed rosters

Status: `ACCEPTED`

NPC Chapters are persistent political-military actors with aggregate capability, leadership,
goals, grievances, legal status, internal support, obligations, and off-screen behavior. They do
not receive full company rosters, playable leaders, or independent tactical fleets in the first
implementation horizon.

The existing enemy fleet AI receives strategic orders rather than being rewritten.

Rationale: E-03 demonstrates that aggregate Chapter actors are sufficient for the target crisis
scale and avoid unnecessary roster, sprite, and performance costs.

## D-018 - Derive autonomy from political causes

Status: `ACCEPTED`

Autonomy is a derived political condition, not a direct slider or random rebellion flag. Legal
status, practical alignment, institutional loyalty, grievances, internal support, cohesion,
military confidence, economic self-sufficiency, external support, and decisions contribute through
inspectable policies.

A Chapter can become autonomous without becoming a Chaos actor.

## D-019 - Use a strategic flow economy around requisition

Status: `ACCEPTED`

Requisition remains the player's flexible currency. The new economy adds aggregate production,
maintenance, reserves, logistics, route state, shortages, and first-class obligations.

The Imperial tithe is the first strong bridge between economy, diplomacy, loyalty, autonomy, and
legal recognition. Existing income categories migrate one at a time through observation,
projection, controlled replacement, and final retirement.

Full commodity, worker, cargo, credit, and insurance simulation is deferred.

## D-020 - Separate fact, report, rumor, and interpretation

Status: `ACCEPTED`

Authoritative facts, source reports, circulating rumors, and actor interpretations are distinct.
A global fact can be unknown, rumored, suspected, confirmed, or refuted for a given observer.

The player-facing chronicle distinguishes certainty and links claims to their source.

Rationale: E-05 shows that Badab-style ambiguity requires more than a single hidden opinion
value.

## D-021 - Use a shared fact registry and explicit state ownership

Status: `ACCEPTED`

A shared fact registry owns durable facts and flags scoped to global, actor, relation, conflict,
front, location, or campaign state. Actors reference fact IDs and keep observer-specific knowledge.

Every state change has one authoritative subsystem owner. The event log and UI are projections.

## D-022 - Use authority-scoped legal status and recognition

Status: `ACCEPTED`

Legal status and recognition are durable records that identify the granting authority,
jurisdiction, status, validity, and recognition stance. A broad legal label is a derived
projection only.

The same actor can be recognized by one authority and rejected by another.

## D-023 - Keep UI code outside the political rule engine

Status: `ACCEPTED`

New political UI submits explicit commands and renders results. It does not mutate actors,
relations, obligations, legal status, conflicts, fronts, campaigns, decisions, or economy
directly.

Dialogue and popups are presentation layers for persistent records. Existing legacy dialogue is
preserved during migration and does not grow with new negotiation rules.

## D-024 - Author campaigns as validated data with idempotent effects

Status: `ACCEPTED`

Campaign definitions reference registered condition and effect IDs and contain no callbacks,
methods, instances, or direct runtime references. Non-repeatable effects use durable operation
IDs. Invalid content fails validation with an exact path and identifier.

## D-025 - Isolate RNG and enforce stable strategic ordering

Status: `ACCEPTED`

The political layer uses a dedicated persisted RNG and does not consume or alter the legacy global
random sequence during migration. Strategic collections iterate in stable ID order with explicit
tie-breakers.

## D-026 - Separate campaign progression from conflict resolution

Status: `ACCEPTED`

Campaigns own narrative phases, triggers, decisions, and authored stakes. Conflicts own
participants, alignments, objectives, fronts, victory conditions, and resolution. The conflict
does not depend on the campaign that created it.

## D-027 - Defer literal Badab content

Status: `DEFERRED`

Literal Badab content is an optional later milestone after a non-canon crisis proves the same
structural capabilities. It is not part of the critical path and may be replaced by a different
authored crisis. OD-08 confirms that M9 requires explicit owner approval and is not a confirmed
release commitment.

## D-028 - Defer same-faction actor-specific tactical combat

Status: `DEFERRED`

The first implementation resolves actor-backed fronts in aggregate. Tactical materialization
continues to use `eFACTION`. Optional attacker and defender actor IDs are required before
same-faction Chapters can be fully distinguished in battle. OD-05 confirms this limitation for
the first release; it remains a later scope decision rather than a defect.

## D-029 - Migrate old saves observationally by default

Status: `PARTIALLY SUPERSEDED BY D-032`

Old saves preserve legacy behavior, resources, relations, loyalty, and income during the first
migration stages. The migration does not invent active conflicts, treaties, obligations, or
decisions.

An initial tithe obligation is added only when the legacy tribute state can be mapped without
changing value or timing. This default remains revisitable at the vertical-slice gate.

D-032 supersedes the requirement that old campaigns preserve legacy behavior and balance. The
rules against inventing unsupported state and silently changing resources remain in force.

## D-030 - Use an overview-first political UX

Status: `ACCEPTED`

The map remains the strategic home. New surfaces are a compact political overview, actor dossier,
persistent negotiation, decision queue and detail, crisis view, economy panel, and enhanced
chronicle.

Critical information must not exist only in hover tooltips, raw scores, or debug views. New
political UI supports keyboard navigation and focus.

## D-031 - Use scale and content gates before production release

Status: `ACCEPTED`

The production gate requires an approved migration matrix for explicitly supported legacy save
shapes, deterministic fixtures, the approved scale fixture, content validation, three-platform
builds, legacy gameplay smoke tests for unaffected systems, an intentional-difference register,
and no known state-corruption or double-application defect.

## D-032 - Prioritize the target design over legacy behavioral parity

Status: `ACCEPTED`

The target political model and its approved new behavior take priority over preserving the
balance, relationships, opportunities, or results of old campaigns. Legacy compatibility is a
tertiary consideration and is evaluated only after the affected domain design is decided.

A legacy save is supported only when its state can be mapped to the target model through an
explicit, reviewed migration. Migration must never silently invent state, create or erase
resources, or modify the original save file. Unsupported or ambiguous save shapes fail loudly
and remain recoverable.

The `eFACTION` compatibility adapter remains an integration mechanism for existing battles,
fleets, sprites, and AI. It does not create a permanent promise of behavioral parity for old
campaigns. Save/load determinism for new political state remains mandatory.

Rationale: OD-02 establishes a design-first priority. Preserving legacy behavior in every case
would constrain actor, obligation, economy, loyalty, and campaign design before those systems
are decided.

## Owner decisions

The synthesis records twelve owner decisions. All twelve are resolved and retained here so later
roadmap changes remain traceable.

| ID | Status | Resolution |
| --- | --- | --- |
| OD-01 | `ACCEPTED` | The first public objective is a limited political alpha after the M0-M3 technical gate. M3A packages and releases it as a complete non-canon crisis with onboarding, balance, QA, an explicit save policy, and basic support. Literal Badab content remains outside this target. |
| OD-02 | `ACCEPTED` | Design first. Legacy behavioral parity is not a binding constraint. After the affected domain design is decided, legacy save support is evaluated per migration path. Support only safely mappable shapes; fail loudly for unsupported or ambiguous shapes; never silently corrupt data or change the original save. |
| OD-03 | `ACCEPTED` | Create a migrated tithe obligation only when debtor, creditor, amount, deadline, and status map exactly without changing value or timing. Otherwise do not invent an obligation; classify the save as supported with a documented limitation or unsupported. Never use an approximate tithe. |
| OD-04 | `ACCEPTED` | Keep the legacy loyalty number as the primary player-facing indicator, and add named causes that explain what changed it, when it changed, and whether the cause remains active. Do not expose the full set of new dimensions separately until their causes are audited and calibrated. |
| OD-05 | `ACCEPTED` | Same-faction Chapters remain tactically aggregate in the first release. They are distinct political actors in diplomacy, ownership, fronts, and consequences, but the first release does not promise distinct tactical rosters, sprites, doctrines, or combat rules for them. |
| OD-06 | `ACCEPTED` | The first complete crisis has three active political actors: the player's Chapter, one NPC Chapter with its own agenda, and one imperial authority able to recognize, demand, threaten, or grant status. The registry may support other actor types, but they do not receive active agendas in the first slice. |
| OD-07 | `ACCEPTED` | Before negotiation, expose a functional political dossier through progressive disclosure: public status, known directed relations with confidence and source, known goals and grievances, relevant obligations, legal status and recognition, mandate, available capabilities, and evidence quality. Never expose hidden intent, private reserves, undiscovered knowledge, or internal probabilities. |
| OD-08 | `ACCEPTED` | Literal Badab content is an optional later campaign, not a confirmed release commitment. M8 must first pass a non-canon structural benchmark. M9 proceeds only after explicit owner approval confirms that scope, cost, and value. |
| OD-09 | `ACCEPTED` | Establish the budgets from measured evidence during M0. Record the current baseline for strategic tick, save, load, migration, UI queries, memory, and political-state growth, then convert it into explicit absolute limits and regression thresholds before M0 exit. Later deviations require an approved explanation. |
| OD-10 | `ACCEPTED` | Every new political-alpha string must use a localization key from the start. English is the complete source language for the alpha. Chinese may temporarily use the approved English fallback where a reviewed translation is not yet available. Publish the translation-coverage matrix and complete the full current-language localization by M7. |
| OD-11 | `ACCEPTED` | Use evidence-based uncertainty without a separate full fog-of-war system. Public facts, public status, and observable actions remain visible. Rumors, unconfirmed reports, contradictory evidence, undeclared intent, and absent knowledge are represented explicitly and never treated as confirmed values. |
| OD-12 | `ACCEPTED` | Validate the political alpha on Windows, macOS, and Linux with the same keyboard, focus, tooltip, text-scaling, and UI-density rules. Use Windows as the fast iteration reference, but do not publish the alpha until all three desktop platforms pass validation. |

OD-01 through OD-12 were resolved on 2026-12-12. See `SINTESIS.md` section 16 and `ROADMAP.md`
section 5 for the accepted resolutions and decision gates.

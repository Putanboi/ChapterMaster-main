# PROPUESTA BADAB - Synthesis

Date: 2026-12-12
Status: design synthesis and owner decisions complete
Implementation: none

## 1. Purpose

This document reconciles the original dynamic-campaign proposal with the eight independent expert
reviews and the eight system specifications. It records the resulting target architecture,
resolved disagreements, rejected ideas, risks, and the project owner's accepted decisions.

The original DeepSeek proposal remains unchanged at:

`PROPUESTA BADAB (Legalmente distinta)/PROPUESTA_CAMPANAS_DINAMICAS.md`

This synthesis does not replace that source. It explains which parts survive, which need a
different foundation, and which must be delayed.

## 2. Review basis

Eight role-based independent reviews are preserved under `EXPERTES/`:

- E-01: systems design and simulation.
- E-02: diplomacy and political AI.
- E-03: NPC Chapters and autonomy.
- E-04: economy and logistics.
- E-05: narrative, lore, and player agency.
- E-06: GameMaker technical architecture.
- E-07: UX and interface design.
- E-08: QA, production, and roadmap.

These are independent technical and design reviews prepared for this proposal. They are not
surveys of named external experts, interviews with human specialists, or evidence of community
consensus. That limitation remains explicit in the feedback log.

## 3. Executive consensus

The original proposal identifies the correct missing concepts:

- Persistent political actors.
- Multi-party conflicts and operational fronts.
- Persistent decisions with deadlines.
- Data-driven campaigns.
- Off-screen simulation.
- Postwar consequences.
- Versioned saves.
- Authoring validation and inspection tools.

The reviews agree that these concepts cannot be implemented safely in the original mechanical
Phase 0 to 4 order. The recommended order is dependency-based:

1. Establish baseline behavior, fixtures, and test infrastructure.
2. Add actor identity, political schema, and compatibility adapters.
3. Build the diplomacy kernel, relations, knowledge, obligations, and legal status.
4. Prove the systems in one vertical slice containing a decision, a front, diplomacy, minimal
   economy, minimal loyalty, and deterministic save/load.
5. Add autonomous NPC Chapters, full economy and logistics, and the complete conflict and
   campaign layer.
6. Add the player-facing political surfaces and authored content.
7. Use a non-canon crisis as the structural Badab benchmark.
8. Author literal Badab content only if that benchmark succeeds and the owner confirms the scope.

Diplomacy is therefore not a late content feature. It is the negotiation layer that connects
actors, goals, loyalty, economy, legal recognition, conflict, and decisions. The first vertical
slice must contain one actor-to-actor negotiation.

## 4. Target architecture

### 4.1 Actor identity above faction identity

An actor is the durable political identity. `eFACTION` remains the compatibility projection for
battles, fleets, sprites, and legacy code.

The player Chapter, another Imperial Chapter, an institution, a governor, and an independent
fleet can therefore have distinct political behavior while still using compatible faction
references.

The actor registry owns identity, type, tags, lifecycle, capabilities, goals, and actor-specific
state. It does not own every subsystem's records.

### 4.2 Durable state ownership

| Subsystem | Authoritative state |
| --- | --- |
| Actor registry | Actor identity, type, status, capabilities, goals, references, lifecycle. |
| Fact registry | Durable facts and flags, scoped globally or to an actor, relation, conflict, front, location, or campaign. |
| Knowledge service | Observer-specific knowledge, confidence, source, and belief status. |
| Relation service | Directed opinion, trust, fear, respect, affinity, hostility, tension, and per-dimension confidence. |
| Diplomacy service | Negotiations, proposals, terms, mandates, term evaluation, and negotiation history. |
| Legal service | Authority-scoped legal status, recognition, jurisdiction, and validity. |
| Economy service | Production, maintenance, reserves, logistics, shortages, and economic projections. |
| Obligation service | Debt, tithe, tribute, treaty payments, deadlines, fulfillment, and breach state. |
| Loyalty service | Institutional loyalty, personal loyalty, suspicion, prestige, honor traits, and named causes. |
| Internal Chapter service | Cohesion, loyalists, reformists, separatists, dissent, and internal support. |
| Conflict service | Participants, alignments, objectives, conflict phase, victory conditions, and resolution. |
| Front service | Forces, supply, fortification, siege progress, control, and front outcome. |
| Decision service | Pending choice, deadline, requirements, options, default outcome, and resolution. |
| Campaign director | Orchestration, activation, phase transitions, trigger scheduling, and effect dispatch. |
| Chronicle | Player-facing projection of facts, decisions, and state changes. It is never authoritative. |

Every state change must have one writer. UI code submits commands and renders results. It does
not mutate political, economic, territorial, or conflict state directly.

### 4.3 Cross-system invariants

- `eFACTION` remains the tactical and legacy compatibility reference during the first
  implementation horizon.
- Relations are directed and multidimensional.
- Each relation dimension carries its own confidence.
- Legal status, recognition, debt, obligations, and treaties are durable records, not relation
  numbers.
- Leverage is derived from executable capability, vulnerability, cost, evidence, legitimacy, and
  time. Fear alone is not leverage.
- Actor knowledge is observer-specific. Global truth is never automatically visible.
- Facts, reports, rumors, and interpretations are distinct.
- Legality, legitimacy, institutional loyalty, personal loyalty, internal support, cohesion,
  suspicion, prestige, and honor remain distinct concepts.
- Honor uses explicit traits and constraints, not one good-is-high meter.
- Ownership, effective control, and occupation are separate territorial concepts.
- `p_owner_actor` is authoritative for actor-backed territory. `p_owner[eFACTION]` is its legacy
  projection through one transfer adapter.
- Coalition membership is not loyalty. Conflict alignment is not a global relation.
- Campaign narrative progression and conflict resolution are separate state machines.
- A decision is not a popup. The popup is only one presentation of a persistent decision.
- Methods, instances, functions, and weak references are never serialized.
- Strategic collections use stable ordering. New political logic does not consume the legacy
  global RNG.
- Repeated effects are idempotent or carry a durable operation ID.

## 5. Core model distinctions

The following distinctions prevent most of the ambiguities identified by the reviews.

### 5.1 Actor versus faction

Actor: persistent political identity with its own goals, relations, status, and memory.

Faction: macro compatibility reference used by existing tactical and UI systems.

### 5.2 Relation versus commitment

Relation: bilateral assessment of another actor.

Commitment: a durable promise, payment, treaty, access grant, support obligation, or transfer
with parties, terms, duration, and breach consequences.

### 5.3 Legality versus legitimacy

Legality: whether a named authority recognizes a claim or action in a named jurisdiction.

Legitimacy: whether relevant actors regard that claim or authority as morally or politically
valid.

An actor can be legally criminal and broadly persuasive, or formally recognized and politically
isolated.

### 5.4 Loyalty versus cohesion versus alignment

Loyalty: directed attachment or allegiance toward an institution or leader.

Cohesion: ability of a Chapter or company to act as one body.

Alignment: practical cooperation or participation in a specific conflict or coalition.

### 5.5 Fear versus leverage

Fear: belief that a target can and wants to cause harm.

Leverage: the target's practical ability to impose the threatened consequence, considering
capability, vulnerability, cost, evidence, legitimacy, and time.

### 5.6 Fact versus rumor

Fact: authoritative durable world state.

Report: a source's claim about a fact.

Rumor: an uncertain or distorted report in circulation.

Interpretation: the political meaning assigned to a fact by an actor.

### 5.7 Ownership versus control versus occupation

Recognized owner: actor with the durable claim.

Effective controller: actor currently exercising control.

Occupier: actor holding the location despite a different recognized owner.

### 5.8 Campaign versus conflict

Campaign: narrative arc, phases, triggers, decisions, and authored stakes.

Conflict: participants, alignments, objectives, fronts, victory conditions, and resolution.

### 5.9 Dialogue versus negotiation

Dialogue: authored presentation of a meeting, exchange, or event.

Negotiation: persistent state containing proposals, terms, deadlines, evaluations, and history.

## 6. Required vertical slice

The first implementation must prove the architecture through a small non-canon crisis.

### 6.1 Actors

Three active political actors:

- The player Chapter.
- One NPC Chapter with a durable leader, goal, grievance, legal status, and aggregate capability.
- One Imperial authority or command actor with jurisdiction and recognition authority.

The player and NPC Chapter may share `faction_ref`. They remain distinct political actors.

### 6.2 Conflict and front

- One multipartite conflict with at least two alignments and one neutral participant.
- One front at one stable location.
- Ownership, control, supply, fortification, and aggregate resolution.
- No requirement for tactical combat between two actors with the same `faction_ref`.

### 6.3 Diplomacy

- One persistent negotiation between the player and the NPC Chapter.
- At least two proposals and one counteroffer.
- Terms with direction, value, deadline, and binding status.
- A visible difference between relation, obligation, legal status, and leverage.
- An explanation of the political reason for acceptance, rejection, or counteroffer.

### 6.4 Decision

- One deadline decision with a default outcome.
- At least two strategically different options.
- Confirmed evidence, one disputed claim, and one rumor or uncertainty.
- Durable consequences that remain after the decision.

### 6.5 Economy and loyalty

- One tithe obligation with payment, deferral, dispute, or repudiation options.
- Minimal production, upkeep, reserve, and supply state.
- One named economic cause that changes institutional loyalty, suspicion, or cohesion.
- No full economy overhaul in the slice.

### 6.6 Persistence and determinism

The slice must be saved and reloaded:

- Before the decision is resolved.
- During the negotiation.
- During the front.
- After the decision or front outcome.

The same state, seed, and choices must produce the same political result and canonical chronology.
The new simulation must not alter the established legacy random-event sequence. Legacy save support
is evaluated separately for each explicit migration path under OD-02.

### 6.7 Minimum player surfaces

- One actor dossier.
- One negotiation screen.
- One deadline decision queue and detail view.
- One crisis view.
- One economy summary.
- A chronicle that distinguishes fact, claim, and rumor.

## 7. NPC Chapter model

The reviews agree that NPC Chapters should be aggregate political-military actors, not full clones
of the player's roster.

The first model includes:

- Stable identity and smaller political definition data.
- Chapter Master or leader with traits, legitimacy, tenure, and possible claimants.
- Aggregate capability and fleet posture.
- Goals, grievances, obligations, legal status, alignment, and knowledge.
- Internal loyalists, reformists, separatists, uncommitted support, and cohesion.
- Off-screen action policy.
- Strategic fleet orders that the existing fleet AI can execute.

The existing enemy fleet AI should be adapted, not rewritten. Fleet records gain an optional
actor ID while their faction owner remains compatible.

Full company politics, playable NPC leaders, and tactical support for same-faction Chapter
conflicts are deferred.

## 8. Economy model

The economy should become a strategic flow model around the existing requisition currency:

- Production.
- Maintenance.
- Strategic reserves.
- Logistics capacity and route state.
- Shortages.
- Obligations and scheduled payments.
- Blockades and sieges.
- NPC allocation policy.

The Imperial tithe is the first strong bridge between economy, diplomacy, loyalty, autonomy, and
legal recognition. It should be a first-class obligation, not a relation number or an immediate
one-line penalty.

Commodity markets, worker micro-simulation, per-ship cargo ledgers, and a visual logistics
network are deferred. Existing income categories migrate one at a time through observation,
projection, controlled replacement, and final retirement.

## 9. Narrative and agency model

Badab is used as a structural benchmark:

- Several actors can hold incompatible claims while sharing legitimacy.
- Institutional neglect can be as politically destructive as personal ambition.
- Authority can be fragmented.
- Material obligations can become questions of legitimacy and survival.
- Force does not automatically settle legitimacy.
- Negotiation can fail through mistrust, delay, incompatible goals, and misperception.
- The aftermath matters as much as the final territorial state.

Authored content provides names, voice, local facts, scenes, and stakes. Simulation owns
mechanical outcomes and persistence. Narrative content must not silently override simulation.

The player is an interested actor, not the author of every outcome. Player choices should be
expressed as strategic actions rather than moral labels. Major decisions need evidence,
deadlines, preparation paths, known consequences, and durable aftermath.

## 10. UX direction

The map remains the strategic home screen. New political surfaces should be exception-driven and
progressive:

- Strategic political overview for deadlines, obligations, crises, and important changes.
- Actor dossier for status, goals, grievances, legal records, relations, and known knowledge.
- Persistent negotiation screen for terms, mandates, leverage, counteroffers, and consequences.
- Decision queue and decision detail.
- Crisis view grouping participants, fronts, proposals, decisions, obligations, and chronology.
- Enhanced chronicle with actor, crisis, category, certainty, and consequence references.
- Concise economy panel with income, upkeep, reserves, due obligations, and shortages.

The interface must not show every internal score. It should show causes, evidence, direction,
confidence, deadlines, and known consequences.

## 11. Technical architecture

The target implementation uses:

- Explicit plain-data political state.
- Runtime constructors and registries for behavior.
- A dedicated political save section with its own schema version.
- Ordered migration chain and loud failure for unsupported future versions.
- One strategic political tick at a documented turn boundary.
- One compatibility adapter for migrated legacy fields.
- Stable ordering by IDs and explicit tie-breakers.
- Dedicated persisted campaign RNG.
- Durable operation IDs and idempotent effects.
- Explicit validation after all save parts load.
- Data-driven campaign definitions with registered condition and effect IDs.

The political layer must not run from `Draw` or `Step`, and it must not alter the established
legacy random sequence.

## 12. Dependency order

```text
Baseline behavior and test harness
    -> actor identity, schema, ownership adapter
    -> facts, knowledge, directed relations, legal status
    -> diplomacy, mandates, proposals, obligations
    -> minimal conflict, front, decision, economy, loyalty
    -> complete vertical slice
    -> limited political alpha packaging and public release gate
    -> NPC Chapter autonomy and off-screen policy
    -> full economy, logistics, reserves, and shortages
    -> complete conflict, campaign, decision, and aftermath systems
    -> full political UX and authoring tools
    -> non-canon structural benchmark
    -> optional literal Badab content
```

This order preserves the original proposal's visible scope while correcting its dependency
errors. It also ensures diplomacy is exercised before broad simulation is built.

## 13. Original proposal: retained scope

The following original scope remains valid and is mapped into later milestones:

- Actor identity above `eFACTION`.
- Multi-party conflicts.
- Alignment and participant changes.
- Strategic fronts and sieges.
- Supply and basic blockades.
- Persistent decisions with deadlines and defaults.
- Campaign definitions, instances, phases, triggers, conditions, and effects.
- Off-screen aggregate simulation.
- Postwar territory, actor, relation, economic, and narrative consequences.
- Stable location IDs.
- Explicit save schema and migrations.
- Campaign inspector, flags viewer, phase forcing, validator, localization, and visible RNG state.
- Data-driven content that does not require a new central switch case.

## 14. Original proposal: rejected or superseded ideas

| Original idea | Disposition | Reason |
| --- | --- | --- |
| Mechanical Phase 0 to 4 order | Rejected | It separates contracts that only work together and places diplomacy too late. |
| Full Badab campaign as the first target | Rejected | Canon content would hide generic-system defects and couple mechanics to one story. |
| Faction as the political actor | Rejected | `eFACTION` cannot distinguish Chapters, governors, institutions, or bilateral relations. |
| `faction_status = "War"` as war truth | Rejected for new conflicts | A multipartite conflict needs participants, alignments, objectives, fronts, and settlement state. |
| Debt, obligation, or recognition as relation numbers | Rejected | These require separate parties, deadlines, partial fulfillment, jurisdictions, and breach state. |
| Single autonomy value or slider | Rejected | Autonomy must emerge from legal status, grievances, support, cohesion, capacity, and decisions. |
| Scalar fear treated as leverage | Rejected | Fear and executable coercion are different. |
| Single loyalty conversion from legacy value | Rejected | The current value mixes allegiance, suspicion, crimes, and procedural effects. |
| Relation matrix with full N-by-N storage | Rejected for the first release | Sparse directed records are cheaper and easier to migrate. |
| Callback-based dialogue owning new rules | Rejected | The UI must render commands and results, not mutate cross-system truth. |
| Rewriting enemy fleet AI for politics | Rejected for the first release | A strategic order layer can drive the existing AI with less risk. |
| Full company or per-Marine NPC simulation | Deferred | Aggregate Chapter behavior is sufficient for the target crisis scale. |
| Replacing all `eFACTION` usage | Rejected for this roadmap | It creates unnecessary save, battle, AI, sprite, and UI migration risk. |
| Every random event migrated | Deferred | Legacy incidents can coexist and publish stable facts to campaigns. |
| Visual campaign editor in the first release | Deferred | A schema, validator, inspector, and example are sufficient initially. |

## 15. Scope trade-offs and accepted decisions

The reviews do not conflict on the target architecture. The owner has resolved the twelve
product decisions recorded in section 16. The remaining defaults in this section concern
implementation balance and do not reopen those decisions.

### 15.1 Aggregate conflict versus tactical detail

The strategic system must work in aggregate. Supporting same-faction tactical distinction would
require optional actor IDs in fleet and battle context and potentially different sprites or
rosters.

Accepted decision (OD-05): defer same-faction tactical differentiation beyond the first release.
The Chapters remain distinct political actors in diplomacy, ownership, fronts, and consequences, but
the first release does not promise distinct tactical rosters, sprites, doctrines, or combat rules
for them.

### 15.2 Synthetic obligations for old saves

An old save may contain aggregate tribute but no durable obligation record. Creating a tithe
obligation during migration can be useful, but it can also invent debt or alter balance.

Accepted decision (OD-03): create an initial obligation only when debtor, creditor, amount,
deadline, and status map exactly without changing value or timing. Otherwise do not invent an
obligation. Never use an approximate tithe.

### 15.3 Legacy loyalty exposure

The player currently sees a hybrid loyalty value. Splitting it before its causes are audited
would produce misleading information.

Accepted decision (OD-04): preserve the legacy loyalty number as the primary player-facing
indicator and add named causes that explain what changed it, when it changed, and whether it
remains active. Keep the legacy value authoritative until the relevant cause paths are audited.
Do not expose the full set of new dimensions separately before then.

### 15.4 Knowledge and fog

Observer-specific knowledge is required. The owner has chosen evidence-based uncertainty for the
first slice rather than deliberate full fog.

Accepted decision (OD-11): expose evidence quality and uncertainty without hiding basic public
status. Do not implement a separate full fog-of-war system in the first slice. Rumors, unconfirmed
reports, contradictory evidence, undeclared intent, and absent knowledge remain explicit and
distinct from confirmed truth.

### 15.5 Actor type breadth

Chapters, the player, and one institution are sufficient for the slice. Governors, fleets,
cults, and other actor types are architecturally valid but add content and policy work.

Accepted decision (OD-06): the first crisis has three active actors: the player's Chapter, one
NPC Chapter, and one imperial authority. Implement the common actor contract, then add other
actor types only when a scenario needs their distinct authority or behavior.

### 15.6 Authored versus systemic balance

A purely systemic crisis risks interchangeable procedural events. A heavily authored campaign
risks hiding broken simulation rules.

Default recommendation: use authored voice and stakes over systemic mechanics. Keep outcomes and
persistence in the simulation.

### 15.7 Economy granularity

A strategic flow model is sufficient for diplomacy and conflict. Detailed commodities can make
logistics meaningful but would turn the game into a management simulation.

Default recommendation: retain the strategic category model and use route, supply, and shortage
states rather than inventory ledgers.

## 16. Owner decisions and gates

These decisions were resolved before their corresponding roadmap gates. Accepted decisions remain
recorded so later roadmap changes remain traceable. Where an accepted resolution differs from
the original recommended default, the accepted resolution takes precedence.

| ID | Decision | Status | Resolution or recommended default | Needed before |
| --- | --- | --- | --- | --- |
| OD-01 | Is the first public goal a prototype, playable political alpha, or full authored campaign? | `ACCEPTED` | A limited political alpha after the internal vertical slice. It contains one complete non-canon crisis with onboarding, balance, QA, an explicit save policy, and basic support. Literal Badab content remains outside this target. | Milestone 3A scope |
| OD-02 | Must old saves remain balance-identical? | `ACCEPTED` | Design first. Legacy behavioral parity is not a binding constraint. After the affected domain design is decided, legacy save support is evaluated per migration path. Support only safely mappable shapes; fail loudly for unsupported or ambiguous shapes; never silently corrupt data or change the original save. | Before implementing each legacy migration path |
| OD-03 | May migration create an initial tithe obligation? | `ACCEPTED` | Create one only when debtor, creditor, amount, deadline, and status map exactly without changing value or timing. Otherwise do not invent an obligation. Classify the save as supported with a documented limitation or unsupported. Never use an approximate tithe. | Milestone 3 start |
| OD-04 | How much new loyalty is visible to the player? | `ACCEPTED` | Keep the legacy loyalty number as the primary player-facing indicator, with named causes explaining what changed it, when it changed, and whether it remains active. Do not expose the full set of new dimensions separately until their causes are audited and calibrated. | Milestone 4 exit |
| OD-05 | Are same-faction Chapters tactically distinct in the first release? | `ACCEPTED` | No. They remain distinct political actors in diplomacy, ownership, fronts, and consequences, but the first release keeps tactical resolution aggregate and does not promise distinct rosters, sprites, doctrines, or combat rules for same-faction Chapters. | Milestone 3 start |
| OD-06 | Which actor types belong in the first slice? | `ACCEPTED` | Three active political actors: the player's Chapter, one NPC Chapter with its own agenda, and one imperial authority able to recognize, demand, threaten, or grant status. The registry may support other actor types, but they do not receive active agendas in the first slice. | Milestone 3 start |
| OD-07 | How much actor detail is visible before negotiation? | `ACCEPTED` | A functional political dossier with progressive disclosure: public status, known directed relations with confidence and source, known goals and grievances, relevant obligations, legal status and recognition, mandate, available capabilities, and evidence quality. Never expose hidden intent, private reserves, undiscovered knowledge, or internal probabilities. | Milestone 3 start |
| OD-08 | Is literal Badab content a confirmed release goal? | `ACCEPTED` | No. It is an optional later campaign. M8 must first pass a non-canon structural benchmark, and M9 proceeds only after explicit owner approval confirms scope, cost, and value. | Milestone 9 start |
| OD-09 | What save-size and turn-time budgets are acceptable? | `ACCEPTED` | Establish them from measured evidence during M0. Record the current baseline for strategic tick, save, load, migration, UI queries, memory, and political-state growth, then convert it into explicit absolute limits and regression thresholds before M0 exit. Later deviations require an approved explanation. | Milestone 0 exit |
| OD-10 | Which localizations are required for the political alpha? | `ACCEPTED` | Every new string uses a localization key from the start. English is complete. Chinese may temporarily use the approved English fallback where a reviewed translation is unavailable. Publish the coverage matrix and complete the full current-language localization by M7. | Milestone 3A start |
| OD-11 | Is knowledge deliberately fogged or only uncertain? | `ACCEPTED` | Evidence-based uncertainty without a separate full fog-of-war system. Public facts, public status, and observable actions remain visible. Rumors, unconfirmed reports, contradictory evidence, undeclared intent, and absent knowledge are explicit and are never treated as confirmed values. | Milestone 3 start |
| OD-12 | Which platform is the primary interaction and accessibility target? | `ACCEPTED` | Validate the political alpha on Windows, macOS, and Linux with the same keyboard, focus, tooltip, text-scaling, and UI-density rules. Use Windows as the fast iteration reference, but do not publish until all three desktop platforms pass validation. | Milestone 3A start |

## 17. Risk register

| Risk | Consequence | Primary mitigation |
| --- | --- | --- |
| Two political truths | Map, economy, diplomacy, and UI disagree. | One registry, one adapter, snapshot state and projections. |
| Legacy behavior changes | Current campaigns or saves diverge. | Design-first is intentional; classify supported save shapes, document intentional differences, and use explicit migrations without corrupting unsupported saves. |
| Scope explosion | Many actors and campaigns arrive before one works. | Enforce vertical-slice and dependency gates. |
| Hidden political math | Players cannot explain outcomes. | Cause-based UI, knowledge state, previews, inspectable policies. |
| Diplomacy becomes deterministic magic | Only one offer works. | Goal-relative valuation, counteroffers, mandates, bounded alternative policies. |
| NPC Chapters feel like the player | Off-screen behavior becomes one-size-fits-all. | Aggregate doctrines, methods, leaders, goals, and material constraints. |
| Autonomy feels random | Secession occurs without traceable causes. | Derived projections and no direct random rebellion flag. |
| Economy double charges | Player loses the same resource twice. | Category migration matrix and one calculation owner. |
| Same-faction fights mislead | Tactical result conflicts with political ownership. | State the limitation and add actor context before tactical support. |
| Content breaks at runtime | Campaigns fail through invalid references. | Build-time validation and fixture execution. |
| UI overload | Players ignore the new political layer. | Overview-first design, progressive disclosure, cause-based summaries. |
| Canon pastiche | Generic rules leak Badab-specific exceptions. | Use a non-canon structural benchmark first. |
| Performance regression | Strategic map slows or stalls. | Turn-bound work, indexed queries, scale budgets. |

## 18. Specification corrections applied during synthesis

The following contradictions were corrected in the system specifications before this document was
written:

- Actor legal status now uses authority-scoped records. A summary label is explicitly a
  projection, not truth.
- Debt, obligations, legal status, and recognition were removed from relation records in the
  conflict and save specifications.
- A shared fact registry now owns durable facts. Actors reference fact IDs and keep only
  observer-specific knowledge.
- Honor is represented by traits and constraints rather than one authoritative scalar.
- Material capability no longer contains legitimacy or cohesion, which remain separate political
  state.
- Chapter obligation, domain, and claim lists are references to durable records.
- Decision expiration was moved before actor deliberation and front resolution in the documented
  turn order.
- Economy language now uses the existing strategic-turn cadence consistently, with calendar
  months reserved for player-facing summaries.

## 19. Overall design acceptance criteria

The proposal is ready to enter implementation planning when:

- The project owner resolves the decisions required for the first implementation gate.
- The vertical slice has one owner for every authoritative state.
- Diplomacy, obligations, legal status, relations, and leverage have separate contracts.
- The turn order is documented and covered by deterministic tests.
- The political schema and migration chain are specified.
- The first slice includes actor-to-actor negotiation.
- The first slice can be saved and resumed at every meaningful boundary.
- The first slice is understandable without a debug screen.
- Legacy faction diplomacy, random events, income, fleet behavior, and saves remain operational.
- Literal Badab content remains outside the critical path until the generic benchmark passes.

## 20. Final synthesis

The reusable target is not a larger event script and not a Badab campaign disguised as a
simulation. It is a persistent political state layer in which actors hold goals and
relationships, negotiate under explicit authority and knowledge, carry obligations, suffer
political consequences, fight over fronts, and leave an inspectable postwar record.

The original proposal supplies most of the visible feature set. The expert reviews supply the
missing foundations, especially diplomacy, actor autonomy, knowledge, legal recognition,
economy, ownership authority, persistence, UX, and production discipline.

The resulting roadmap should therefore begin with foundations and one small complete crisis,
not with a full war or a large canon campaign.

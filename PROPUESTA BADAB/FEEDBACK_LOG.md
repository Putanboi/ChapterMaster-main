# PROPUESTA BADAB - Feedback Log

Use this file to collect feedback from additional experts, playtesters, contributors, and the
community. The goal is not a popularity vote. Each item should be preserved so that later
roadmap changes can be traced to the feedback that caused them.

## How to add feedback

Create an entry with the following structure:

```markdown
## FB-YYYY-NNN - Short title

- Date: YYYY-MM-DD
- Source: Name, role, or community channel
- Domain: Diplomacy | Autonomy | Loyalty | Economy | Campaign | UX | Technical | Other
- Evidence: Link, file, playtest observation, or reasoning
- Summary: Concise description of the proposed change
- Benefit: What problem it solves
- Cost or risk: Complexity, scope, dependency, or possible downside
- Related decision: D-NNN, if applicable
- Disposition: Accepted | Deferred | Rejected | Needs discussion
- Target: Roadmap milestone or system document
```

Do not silently delete rejected feedback. Mark it as rejected and explain why in the synthesis or
decision log.

## Collected feedback

### FB-2026-001 - Expert review methodology

- Date: 2026-12-11
- Source: Project owner
- Domain: Production
- Evidence: Request to gather broad expert opinion before producing the roadmap.
- Summary: Preserve independent reviews before reconciling them into a single proposal.
- Benefit: Makes disagreements visible and prevents one proposal from becoming an unquestioned
  design.
- Cost or risk: Synthesis takes longer than accepting a single document.
- Related decision: D-002, D-005
- Disposition: Accepted
- Target: `SINTESIS.md` and `ROADMAP.md`

### FB-2026-002 - Merge base-system overhaul with dynamic campaigns

- Date: 2026-12-11
- Source: Project owner
- Domain: Diplomacy | Autonomy | Loyalty | Economy | Campaign
- Evidence: The source proposal's Phase 3 is conflict and fronts, while the broader plan already
  anticipates a base-system overhaul of diplomacy and enemy faction activity.
- Summary: Treat diplomacy and enemy actors as foundations of the campaign system rather than as
  unrelated later work.
- Benefit: Prevents a campaign layer that cannot represent political actors, loyalty, or
  economic pressure.
- Cost or risk: The first vertical slice becomes broader than the source proposal suggested.
- Related decision: D-004, D-006, D-007
- Disposition: Accepted
- Target: `SINTESIS.md`, `ROADMAP.md`, D-004, D-006, and D-007

### FB-2026-003 - Systems review rejects the mechanical phase order

- Date: 2026-12-12
- Source: Role-based independent systems and simulation review E-01
- Domain: Campaign | Systems | Technical
- Evidence: `EXPERTES/01_SISTEMAS_Y_SIMULACION.md`, repository audit of territory, economy, diplomacy, problems, turn order, and serialization.
- Summary: Reject the mechanical Phase 0 to 4 build order and prove one actor-to-actor, decision, front, economy, loyalty, and save/load vertical slice first.
- Benefit: Prevents isolated infrastructure from shipping without the cross-system behavior it exists to support.
- Cost or risk: Delays broad NPC and content work until the complete slice passes.
- Related decision: D-004, D-005, D-015, D-016
- Disposition: Accepted
- Target: `SINTESIS.md`, `ROADMAP.md`, M0 to M3

### FB-2026-004 - Diplomacy requires a common persistent engine

- Date: 2026-12-12
- Source: Role-based independent diplomacy and political AI review E-02
- Domain: Diplomacy | Campaign | Systems
- Evidence: `EXPERTES/02_DIPLOMACIA_Y_IA_POLITICA.md`, audit of `scr_dialogue.gml`, audiences, disposition, faction status, demands, and alliances.
- Summary: Use one negotiation engine for players, Chapters, institutions, and governments, with directed multidimensional relations, observer-specific knowledge, mandates, persistent proposals, and authority-scoped recognition.
- Benefit: Makes negotiation reusable, durable, explainable, and compatible with existing audiences through an adapter.
- Cost or risk: Requires a new state model and a new player-facing negotiation flow.
- Related decision: D-006, D-010, D-011, D-012, D-020, D-022, D-023
- Disposition: Accepted
- Target: `SYSTEMS/DIPLOMACIA.md`, M2

### FB-2026-005 - NPC Chapters should be aggregate political actors

- Date: 2026-12-12
- Source: Role-based independent NPC Chapter and autonomy review E-03
- Domain: Autonomy | Loyalty | Campaign | Systems
- Evidence: `EXPERTES/03_CAPITULOS_NPC_Y_AUTONOMIA.md`, Chapter JSON, Chapter data constructors, enemy fleet ownership, AI, territory, and legacy loyalty.
- Summary: Represent NPC Chapters as aggregate actors with leadership, goals, grievances, legal status, internal support, obligations, and off-screen action, while adapting existing fleet AI through strategic orders.
- Benefit: Delivers credible autonomous Chapters without cloning the player's roster or rewriting tactical AI.
- Cost or risk: Leaves same-faction tactical detail and company politics deferred.
- Related decision: D-017, D-018, D-028
- Disposition: Accepted
- Target: `SYSTEMS/CAPITULOS_AUTONOMOS.md`, M4

### FB-2026-006 - Tithe and logistics should bridge the political systems

- Date: 2026-12-12
- Source: Role-based independent economy and logistics review E-04
- Domain: Economy | Diplomacy | Loyalty | Autonomy
- Evidence: `EXPERTES/04_ECONOMIA_Y_LOGISTICA.md`, audit of income buckets, requisition spending, fleet upkeep, trade delivery, ownership-dependent production, and routes.
- Summary: Build a strategic flow economy around requisition with production, maintenance, reserves, logistics, shortages, and first-class obligations, using the Imperial tithe as the first cross-system bridge.
- Benefit: Makes scarcity and commitments politically meaningful without spreadsheet management.
- Cost or risk: Requires category-by-category migration to prevent double charging and balance changes.
- Related decision: D-019, D-029
- Disposition: Accepted
- Target: `SYSTEMS/ECONOMIA_Y_LOGISTICA.md`, M3 and M5

### FB-2026-007 - Badab is a structural benchmark, not literal first content

- Date: 2026-12-12
- Source: Role-based independent narrative and lore review E-05
- Domain: Other | Campaign | UX
- Evidence: `EXPERTES/05_NARRATIVA_Y_LORE.md`, review of current event, gossip, audience, and log systems against the Badab benchmark.
- Summary: Separate fact, report, rumor, legal status, legitimacy, reputation, and knowledge; use authored content for voice and stakes while keeping simulation authoritative for outcomes and persistence.
- Benefit: Produces institutional ambiguity and meaningful agency without canon-specific rules or one moral answer.
- Cost or risk: Requires explicit knowledge and certainty presentation in the UI.
- Related decision: D-005, D-020, D-027, D-030
- Disposition: Accepted
- Target: `SYSTEMS/`, M3, M7, and M8

### FB-2026-008 - Use plain data, explicit migrations, and a strategic tick

- Date: 2026-12-12
- Source: Role-based independent GameMaker technical architecture review E-06
- Domain: Technical
- Evidence: `EXPERTES/06_ARQUITECTURA_GAMEMAKER.md`, audit of generic serialization, controller and star saves, load order, RNG, turn alarms, frame-driven AI, and Problem persistence patterns.
- Summary: Use explicit plain-data political state, runtime constructors, a dedicated schema and migration chain, one strategic tick, one compatibility adapter, stable ordering, isolated RNG, and durable operation IDs.
- Benefit: Makes the political layer serializable, testable, deterministic, and safe to migrate incrementally.
- Cost or risk: Requires explicit serializers and a new test harness rather than relying on reflection.
- Related decision: D-008, D-009, D-025
- Disposition: Accepted
- Target: `SYSTEMS/GUARDADO_Y_DETERMINISMO.md`, M0 to M2

### FB-2026-009 - Keep the political interface exception-driven

- Date: 2026-12-12
- Source: Role-based independent UX and interface review E-07
- Domain: UX
- Evidence: `EXPERTES/07_UX_Y_INTERFAZ.md`, audit of the map HUD, diplomacy buttons, tooltips, event log, turn alerts, popups, and fixed drawing layout.
- Summary: Keep the map as the strategic home and add a compact overview, actor dossier, persistent negotiation, deadline decision queue, crisis view, economy panel, and certainty-aware chronicle.
- Benefit: Makes a complex political system understandable without exposing every internal score.
- Cost or risk: Requires a new information architecture and command-based UI rather than extending the fixed dialogue buttons indefinitely.
- Related decision: D-023, D-030
- Disposition: Accepted
- Target: `SYSTEMS/`, M3 and M7

### FB-2026-010 - Production readiness requires baseline, migration, and scale gates

- Date: 2026-12-12
- Source: Role-based independent QA, production, and roadmap review E-08
- Domain: Production | Technical | Other
- Evidence: `EXPERTES/08_QA_PRODUCCION_Y_ROADMAP.md`, audit of build, format, JSON, release, save, load, RNG, turn, and content workflows.
- Summary: Establish baseline fixtures and deterministic tests first, validate content before play, require explicit save migration and approved-difference gates, and prove the non-canon benchmark before literal Badab content.
- Benefit: Reduces corruption, nondeterminism, legacy divergence, and scope-driven content risk.
- Cost or risk: Adds CI, fixture, migration, scenario, and performance work before visible feature breadth.
- Related decision: D-009, D-015, D-024, D-027, D-031, D-032
- Disposition: Accepted
- Target: `ROADMAP.md`, M0, M3, M6, and M8

### FB-2026-011 - External validation is still outstanding

- Date: 2026-12-12
- Source: Synthesis note
- Domain: Production
- Evidence: The eight expert documents are role-based independent reviews generated for this design, not named human consultations or community feedback.
- Summary: Preserve the distinction between internal independent review and external human, player, or community validation.
- Benefit: Prevents the roadmap from claiming expertise or consensus that has not been independently gathered.
- Cost or risk: Design confidence remains lower than it would after specialist and player review.
- Related decision: D-031
- Disposition: Needs discussion
- Target: Open feedback requests below

## Open feedback requests

The twelve owner decisions OD-01 through OD-12 are closed. The requests below are external
validation and playtest questions, not unresolved architecture decisions.

- Does another Chapter model need player-facing assets, traits, or recruitment rules that are
  absent from the technical proposal?
- Which diplomacy interactions feel most important to the target player?
- Which economic details are strategically meaningful rather than spreadsheet noise?
- How legible and satisfying does evidence-based uncertainty feel in a real playtest?
- Which unaffected legacy gameplay loops require explicit smoke tests under the design-first
  migration policy?
- Which political strings most need native-language review before M7 completes the Chinese
  localization?
- Which specialist, playtester, or community reviewers should validate the vertical slice before
  broader implementation?

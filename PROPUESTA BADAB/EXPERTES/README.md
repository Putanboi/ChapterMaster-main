# PROPUESTA BADAB - Expert Reviews

This folder preserves independent reviews before synthesis. The order of documents does not
imply that one expert has priority over another.

Each review should be written as a professional design review rather than a summary of the
source proposal. A useful review contains:

- Repository-specific evidence.
- Mechanics that are actually required.
- A critical assessment of assumptions and missing requirements.
- Clear separation between required foundations, valuable additions, and deferred scope.
- Concrete acceptance criteria.
- Risks, dependencies, and open decisions.
- A recommendation for the first vertical slice.

## Review matrix

| ID | Perspective | Status | Output |
| --- | --- | --- | --- |
| E-01 | Systems design and simulation | Complete | `01_SISTEMAS_Y_SIMULACION.md` |
| E-02 | Diplomacy and political AI | Complete | `02_DIPLOMACIA_Y_IA_POLITICA.md` |
| E-03 | NPC Chapters and autonomy | Complete | `03_CAPITULOS_NPC_Y_AUTONOMIA.md` |
| E-04 | Economy and logistics | Complete | `04_ECONOMIA_Y_LOGISTICA.md` |
| E-05 | Narrative, lore, and agency | Complete | `05_NARRATIVA_Y_LORE.md` |
| E-06 | GameMaker technical architecture | Complete | `06_ARQUITECTURA_GAMEMAKER.md` |
| E-07 | UX and interface design | Complete | `07_UX_Y_INTERFAZ.md` |
| E-08 | QA, production, and roadmap | Complete | `08_QA_PRODUCCION_Y_ROADMAP.md` |

## Independence rule

When reviews are synthesized:

- Do not average incompatible assumptions into vague compromises.
- Preserve meaningful disagreement explicitly.
- Resolve conflicts by dependency, player-facing value, implementation risk, and reversibility.
- Reject a recommendation when it lacks a concrete failure mode, player benefit, or acceptance
  criterion.
- Record final choices in `../DECISION_LOG.md`.

## Review status

The initial parallel review batch was rejected by the provider with HTTP 429 rate-limit errors.
The remaining reviews were completed sequentially. Failed provider requests were not recorded as
expert opinion. All eight reviews were reconciled in `../SINTESIS.md`, and their accepted and
deferred conclusions were mapped into `../ROADMAP.md`.

E-01 completed on 2026-12-12. Its principal recommendation is to reject the original phase order
and validate the architecture with a single aggregate front that connects actors, territory, a
multipartite conflict, a deadline decision, a minimal economic and loyalty consequence, and
save/load determinism.

E-02 completed on 2026-12-12. It recommends a common diplomacy engine driven by actor goals and
persistent proposals, directed multidimensional relations, first-class obligations and treaties,
authority-scoped recognition, and dialogue as a presentation layer rather than the rule owner.

E-03 completed on 2026-12-12. It recommends aggregate NPC Chapters with persistent leadership,
goals, legal status, internal support, grievances, obligations, and off-screen agency. The existing
enemy fleet AI should receive strategic orders rather than be rewritten for the first political
implementation.

E-04 completed on 2026-12-12. It recommends a strategic flow economy around requisition, with
production, maintenance, logistics, reserves, shortages, and first-class obligations. The Imperial
tithe is the main bridge between economy, diplomacy, loyalty, and autonomy.

E-05 completed on 2026-12-12. It recommends treating Badab as a political-structure benchmark,
separating fact, report, rumor, legal status, legitimacy, reputation, and knowledge, and using
authored content for voice and stakes while keeping simulation authoritative for outcomes.

E-06 completed on 2026-12-12. It recommends explicit plain-data political state, runtime
constructors, a dedicated save schema and migration chain, one strategic turn tick, one
compatibility adapter, stable ordering, isolated RNG, and durable operation IDs.

E-07 completed on 2026-12-12. It recommends keeping the map as the strategic home, adding a
compact political overview, an actor dossier, a persistent term-oriented negotiation screen, a
deadline decision queue, a crisis view, and clearer chronicle semantics. UI code should submit
commands instead of mutating political state directly.

E-08 completed on 2026-12-12. It recommends a baseline and deterministic test harness before
visible political behavior, explicit save and migration gates, validated data-driven content,
scenario-based QA, and a dependency-ordered roadmap. Literal Badab content should follow a
successful non-canon structural benchmark.

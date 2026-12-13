# PROPUESTA BADAB

Codename for the Chapter Master project to support complex, persistent political and military
crises inspired by the Warhammer 40,000 Badab War.

This directory is a design workspace. It contains proposals, expert reviews, technical analysis,
and roadmap documents. It is not game content and must not be copied into `datafiles/`,
`scripts/`, or `objects/` as executable code.

Date: 2026-12-12
Status: eight expert reviews, synthesis, system specifications, dependency roadmap, and twelve owner decisions complete
Implementation: none

## Objective

Chapter Master should be able to create and resolve situations with the complexity of Badab
without requiring one-off scripts for every event. The target is not a literal Badab campaign.
The target is a reusable simulation capable of producing comparable situations.

A successful system should support:

- Persistent political actors, including autonomous Marine Chapters.
- Diplomacy as a simulation system, not only a dialogue menu.
- Loyalty toward the Imperium, the player, and individual leaders.
- Economic production, logistics, obligations, shortages, and leverage.
- Multi-party conflicts, fronts, sieges, changing allegiances, and off-screen simulation.
- Decisions with deadlines, requirements, branching outcomes, and persistent consequences.
- Versioned save/load, explicit migration, deterministic resolution, and authoring tools.

## Relationship to the existing proposal

The source proposal from DeepSeek is preserved unchanged at:

`PROPUESTA BADAB (Legalmente distinta)/PROPUESTA_CAMPANAS_DINAMICAS.md`

This directory will review, challenge, and merge that proposal with the broader base-system
overhaul requested by the project owner. The original document is evidence, not the final
roadmap.

## Working scope: Phase 3 onward

The project owner proposes starting with Phase 3 of the source proposal, while merging it with
the planned overhaul of base systems, especially diplomacy and enemy faction activity.

The final roadmap is expected to reorganize this work around dependencies rather than preserve
the original numbering mechanically. The central integration question is:

> Which actor, relation, loyalty, economic, and campaign systems must exist before a
> multi-party conflict can be simulated coherently?

## Research method

The review uses independent expert perspectives covering:

- Systems design and simulation.
- Diplomacy and political AI.
- Enemy factions and autonomous Chapters.
- Economy, logistics, and production.
- Narrative design and Warhammer 40,000 tone.
- GameMaker technical architecture and serialization.
- UX and interface design.
- QA, determinism, balance, and production risk.

Each expert must provide concrete findings tied to the current repository, disagreements with
other assumptions, risks, missing mechanics, and acceptance criteria. Generic praise or a
restatement of the source proposal is not considered useful feedback.

## Directory structure

- `EXPERTES/`: independent reviews, preserved as attributed input documents.
- `SINTESIS.md`: consensus, disagreements, unresolved questions, and final recommendations.
- `SYSTEMS/`: focused mechanics specifications for each affected system.
- `ROADMAP.md`: dependency-ordered implementation roadmap.
- `DECISION_LOG.md`: decisions accepted, deferred, or rejected during the proposal process.
- `FEEDBACK_LOG.md`: external or community feedback to incorporate later.

## Current deliverables

- `EXPERTES/`: eight completed independent role-based reviews.
- `SYSTEMS/`: eight corrected target-system specifications.
- `SINTESIS.md`: consensus, disagreements, rejected ideas, risks, and owner decisions.
- `ROADMAP.md`: milestones M0-M9 plus the M3A limited political alpha packaging and public
  release gate.
- `DECISION_LOG.md`: final accepted, amended, deferred, and rejected decisions, plus the twelve
  resolved owner decisions.
- `FEEDBACK_LOG.md`: review findings and the remaining request for external validation.

No game code has been changed as part of this design work.

## Status vocabulary

- `PROPOSED`: an idea awaiting review.
- `RECOMMENDED`: supported by the review and ready to become a decision.
- `ACCEPTED`: approved for implementation planning.
- `DEFERRED`: valid but dependent on another decision.
- `REJECTED`: explicitly excluded from the current scope.
- `OPEN`: unresolved question requiring a project-owner decision.

## Immediate research questions

1. Should diplomacy be a single engine used by factions, Chapters, and institutions, or should
   political actors use a common relation model with type-specific negotiation logic?
2. Is a Chapter's loyalty to the Imperium, its Chapter Master, and other Chapters one value or
   several independent values?
3. How much of a Chapter's autonomy should be visible as a state, and how much should emerge
   from concrete grievances, obligations, legitimacy, and military capacity?
4. Which economic flows are necessary for diplomacy to create meaningful leverage?
5. Can conflict and front simulation remain aggregate while preserving believable agency and
   consequences for the player?
6. Which legacy systems must be adapted rather than replaced to keep saves and the current game
   stable?
7. What is the smallest vertical slice that proves diplomacy, autonomy, loyalty, economy, and
   multi-party conflict work together?

The review answers and remaining owner decisions are recorded in `SINTESIS.md`. The implementation
sequence is recorded in `ROADMAP.md`.

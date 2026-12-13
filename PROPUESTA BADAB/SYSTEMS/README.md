# PROPUESTA BADAB - System Specifications

This folder will contain the focused specifications derived from the expert reviews. These
documents define contracts, state, rules, dependencies, migration paths, and acceptance
criteria. They are not implementation patches.

## Specifications

| File | Scope |
| --- | --- |
| `ACTORS_Y_RELACIONES.md` | Political actor identity, relation state, memory, goals, compatibility adapter. |
| `DIPLOMACIA.md` | Negotiations, offers, threats, AI policy, trust, legitimacy, obligation, honor. |
| `CAPITULOS_AUTONOMOS.md` | NPC Chapter lifecycle, autonomy, secession, allegiance, off-screen behavior. |
| `LEALTAD.md` | Institutional loyalty, personal loyalty, internal cohesion, suspicion, consequences. |
| `ECONOMIA_Y_LOGISTICA.md` | Production, logistics, upkeep, tithe, reserves, shortage, war economy. |
| `CONFLICTOS_Y_FRENTES.md` | Multi-party conflicts, fronts, siege, supply, control, resolution. |
| `CAMPANAS_Y_DECISIONES.md` | Campaign definitions, instances, phases, triggers, effects, decisions. |
| `GUARDADO_Y_DETERMINISMO.md` | Schema versioning, serialization, reconstruction, deterministic ordering. |

## Specification template

Each specification should contain:

1. Problem and design goals.
2. Non-goals.
3. Dependencies.
4. Runtime state and ownership.
5. Rules and resolution order.
6. Compatibility with current code.
7. Player-facing representation.
8. Failure modes and safeguards.
9. Migration strategy.
10. Acceptance criteria.
11. Open questions and provisional decisions.

## Status

All eight specifications remain `PROPOSED` as design contracts pending project-owner approval and
implementation. The eight expert reviews are complete, and `../SINTESIS.md` reconciles them into
a coherent target architecture. `../ROADMAP.md` now provides the dependency-ordered delivery plan.

The review and synthesis process required these corrections:

- Relations are directed and multidimensional, with per-dimension confidence.
- Debt, obligations, and legal recognition are separate durable records, not relation numbers.
- Leverage is derived from capability and context, not stored as fear.
- Negotiation, proposal, and term are separate records.
- Knowledge is observer-specific.
- Legal status is authority-scoped and jurisdiction-specific.
- Legacy `loyalty` is a hybrid that must be split through audited causes, not a direct mapping.
- Honor uses traits and constraints rather than one authoritative scalar.
- Durable facts use a shared scoped registry; actors keep only references and knowledge.
- Material capability does not own legitimacy or cohesion.
- Decision expiration occurs before actor deliberation and front resolution.
- Economy uses the current strategic-turn cadence consistently.

## Cross-system invariants

These constraints should hold across all specifications unless a system document explicitly
revises them:

- `eFACTION` remains the compatibility reference for existing battle and fleet systems during
  the first implementation horizon.
- Legacy behavioral parity is not a target-model invariant. Classified save migrations preserve
  data integrity and document intentional differences; unsupported shapes fail loudly.
- The same relation state used by AI must be visible to the player, though the player may see
  categories instead of raw arithmetic.
- A state change must have one authoritative owner. Effects must not duplicate the same
  mutation in multiple systems.
- Diplomatic decisions, economic transfers, and territorial changes are persistent facts, not
  only popup text.
- Existing random events remain compatible and must not be selected concurrently with an
  incompatible active decision or crisis.
- Runtime methods and object instances are not serialized. Stable IDs and plain data are
  serialized, then constructors reconstruct runtime behavior.
- The turn update order is deterministic and documented.
- Repeated evaluation of the same trigger is idempotent unless the definition explicitly says
  otherwise.
- Failure modes must be loud during development rather than silently discarded in production.

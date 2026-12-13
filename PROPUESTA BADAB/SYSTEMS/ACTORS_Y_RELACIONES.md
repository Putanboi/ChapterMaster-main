# Actors and Relations

Status: `PROPOSED`
Scope: political identity and the relationship graph required by diplomacy, autonomy, loyalty,
conflict, and economy.

## 1. Problem

The current game identifies political sides with `eFACTION`. This is sufficient for compatibility
with battles, sprites, and fleet behavior, but it cannot distinguish two loyal Chapters, two
secessionist Chapters, the Imperium as an institution, and a particular governor. It also
cannot represent the fact that an actor can trust the player, fear Terra, owe a debt to another
Chapter, and still remain legally Imperial.

The new layer therefore needs a political actor above the macro faction.

## 2. Design goals

- Give every politically meaningful entity a stable identity.
- Support bilateral and potentially asymmetric relationships.
- Preserve `eFACTION` as the compatibility reference during the first implementation horizon.
- Keep state serializable and free of GameMaker instance references.
- Separate political identity from the military roster used in tactical combat.
- Allow actors to exist without the player knowing every detail.
- Support generated NPCs as well as authored characters and Chapters.

## 3. Non-goals

- Simulating every individual NPC Marine.
- Replacing battle faction IDs.
- Building a general-purpose entity component system.
- Creating a full population simulation for every planet.
- Letting actors own gameplay systems directly.

## 4. Actor identity

A political actor has these required fields:

| Field | Purpose |
| --- | --- |
| `actor_id` | Stable unique string used by saves, references, and logs. |
| `display_name` | Player-facing name. |
| `actor_type` | `chapter`, `institution`, `government`, `fleet`, `warband`, `cult`, or future types. |
| `faction_ref` | Compatibility value from `eFACTION` for battles, fleets, and sprites. |
| `tags` | Stable semantic labels such as `imperial`, `astartes`, `autonomous`, `xenos`. |
| `status` | Runtime status such as `active`, `defeated`, `exiled`, `destroyed`. |
| `legal_status_ids` | Authority-scoped legal states, such as Imperial subject or recognized autonomy. |
| `parent_authority_actor_id` | Administrative or command authority, when one exists. |
| `goals` | Ordered list of current political or military objectives. |
| `intents` | Current strategies selected to pursue those goals. |
| `traits` | Stable behavioral modifiers such as `honor_bound`, `isolationist`, `expansionist`. |
| `capabilities` | Aggregate capability values used by strategic simulation. |
| `relations` | Relationship records targeting other actors. |
| `memory_fact_ids` | References to durable facts used to explain later behavior. |
| `knowledge` | Observer-specific records describing what this actor knows, suspects, or has refuted. |

Controlled territory should not be duplicated as an authoritative actor asset list. It is derived
from actor-backed planet ownership and active fronts. Fleets and independently simulated strategic
assets may be referenced by ID. |

Recommended actor types and their initial scope:

- `chapter`: Marine Chapter, including the player's Chapter.
- `institution`: High Lords, Mechanicus, Inquisition, and Ecclesiarchy.
- `government`: planetary governor or ruling government.
- `fleet`: independent fleet with a political sponsor.
- `warband`: external or emergent military group.

## 5. Actor capability model

Capabilities should be normalized strategic values, not duplicated tactical statistics.

A Chapter actor can begin with:

```gml
{
    marines: 420,
    battlecompanies: 7,
    veterancompanies: 1,
    capital_ships: 2,
    cruisers: 4,
    escorts: 8,
    gene_seed: 18,
    industrial_capacity: 35,
    logistics_capacity: 50,
    home_defence: 65,
}
```

These values support aggregate conflict and economic resolution. They do not replace the
player's detailed roster or the current battle setup. Legitimacy, cohesion, institutional
loyalty, and legal status are political state owned by their respective systems, not material
capability fields.

## 6. Relation record

Relations should be stored on the source actor as records targeting another actor.

```gml
{
    target_id: "chapter_iron_wolves",
    opinion: 15,
    trust: 25,
    fear: 35,
    respect: 65,
    affinity: -10,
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

### Dimension semantics

- `opinion`: general approval or dislike.
- `trust`: belief that promises will be fulfilled.
- `fear`: perception that the target can and wants to cause harm.
- `respect`: assessment of the target's capability, discipline, and honor.
- `affinity`: personal, ideological, or cause-based closeness.
- `hostility`: active intent to harm, independent of current war state.
- `tension`: accumulated likelihood of escalation.
- `confidence`: certainty held by the source actor for each dimension.
- `stance`: player-facing summary derived from the dimensions and legal status.

Debt, obligations, and legal recognition are not scalar relation dimensions. They are separate
records because they can have multiple parties, due dates, partial fulfillment, breach
consequences, jurisdictions, and independent lifecycles. See `DIPLOMACIA.md`.

These values should not all use the same thresholds. Trust and opinion should normally be
non-negative for the player-facing range, while fear and hostility can have different scales.
A value with zero confidence means unknown, not a confirmed zero. The final numeric contract
belongs in implementation tests, not in prose.

### Stance categories

Recommended categories:

- `allied`
- `cooperative`
- `cordial`
- `neutral`
- `strained`
- `rival`
- `hostile`
- `at_war`

Stance is a summary, not an authoritative state. War, treaty, and legal status remain explicit
authoritative facts.

## 7. Memory, facts, and knowledge

The shared fact registry is the authoritative store of durable world facts. Actor memory should
reference stable fact keys rather than duplicate prose-only flags or fact records.

A durable fact can use this shape:

```gml
{
    key: "imperium_refused_support",
    turn: 72,
    severity: 4,
    source_actor: "high_lords",
    subject_actor: "chapter_iron_wolves",
    public: false,
}
```

Memory and knowledge rules:

- A fact is authoritative. An observer's knowledge entry classifies what that observer believes
  as unknown, rumored, suspected, confirmed, or refuted.
- Public facts can affect legitimacy and reputation.
- Private facts can affect trust or suspicion.
- Facts expire only when an effect explicitly expires them.
- Rumors should not be stored as confirmed truth unless the game intentionally collapses them.
- Knowledge is observer-specific. A fact can be globally real while an actor only knows a rumor
  about it or does not know it at all.
- Each relation dimension should carry a confidence value. Zero with zero confidence means unknown,
  not a confirmed zero.

A knowledge entry can use this shape:

```gml
{
    holder_actor: "chapter_iron_wolves",
    fact_key: "player_refused_crusade",
    status: "suspected",
    confidence: 60,
    learned_turn: 88,
}
```

## 8. Authority, mandates, and recognition

Institutional actors can delegate authority through a mandate.

```gml
{
    mandate_id: "mandate_017",
    agent_actor: "inquisitor_ordos_01",
    principal_actor: "inquisition",
    jurisdiction_ids: ["badab_primaris"],
    allowed_action_ids: ["request_support", "threaten_investigation", "offer_pardon"],
    starts_turn: 88,
    ends_turn: 92,
}
```

A delegate cannot bind its principal beyond these terms.

Legal status and recognition are authority-scoped records. They should identify the authority,
jurisdiction, status, validity period, and recognition stance. A projection on the actor can cache
a broad label, but the records are the source of truth.

## 9. Actor registry and ownership

A single `ActorRegistry` should own all political actors and provide:

- `create_actor`.
- `get_actor`.
- `find_actors_by_tag`.
- `get_relation`.
- `set_relation_dimension`.
- `add_fact`.
- `remove_actor`.
- `serialize_actors`.
- `deserialize_actors`.

The registry should be owned by `obj_controller` or by a dedicated state object reachable from it.
It should not be a global singleton because global state complicates save isolation and tests.

## 10. Compatibility adapter

The adapter must support old and new code during migration:

```gml
function get_actor_for_faction(_faction_ref) {
    // Prefer an explicit faction representative when one exists.
    // Otherwise return the registry's canonical compatibility actor.
}
```

Rules:

- Existing `disposition[eFACTION]` continues to work.
- Existing `faction_status[eFACTION]` continues to work.
- New diplomacy writes to actor relations first and updates legacy disposition through a
  controlled projection when appropriate.
- Existing battles read only `eFACTION`.
- New conflicts read actors and use `faction_ref` when a tactical encounter is materialized.
- A player Chapter and macro Imperial actor must not collapse into the same political identity.

During migration, the registry should create compatibility actors for the Imperium,
Mechanicus, Inquisition, Ecclesiarchy, Chaos, and xenos factions as needed.

## 11. Goals

Goals give actors intent without hardcoding their behavior.

A goal record:

```gml
{
    goal_id: "secure_recognition",
    priority: 80,
    target: "chapter_iron_wolves",
    progress: 35,
    deadline_turn: 120,
    success_flags: ["autonomy_recognized"],
    failure_flags: ["recognition_refused"],
}
```

Possible generic goals:

- Secure recognition or autonomy.
- Pay an obligation.
- Reclaim territory.
- Defend a domain.
- Recover gene-seed.
- Destroy a named enemy.
- Expand resource production.
- Protect a successor.
- Fulfil a blood debt.
- Gain formal status.
- Expose suspected heresy.
- Preserve the Chapter's independence.

Goals are evaluated by actor AI, not directly by diplomacy code.

## 12. Actor lifecycle

An actor may enter the simulation before the player knows it exists.

Lifecycle states:

- `dormant`: stored but not simulated.
- `active`: participates in goals, diplomacy, and conflict.
- `restricted`: politically active but unable to act, for example after defeat.
- `exiled`: removed from normal play but may return or create a successor.
- `destroyed`: permanently inactive.

A failed Chapter may produce a successor actor. The successor receives a new stable ID and may
inherit a reduced subset of assets, traits, claims, and relations.

## 13. Dependency order

1. Stable actor IDs and registry.
2. Plain-data actor serialization.
3. Relation records and derived stance.
4. Compatibility actors and adapter.
5. Facts and memory.
6. Goals and actor lifecycle.
7. Diplomacy, autonomy, loyalty, and conflict can then consume the same contracts.

## 14. Acceptance criteria

- Two Chapters with the same `faction_ref` have distinct actor IDs, names, assets, goals, and
  relations.
- Relations can differ in trust, fear, and hostility while associated debt and obligation records
  differ independently.
- Saving and loading restores actor identity, relations, facts, goals, and legal status.
- Existing battles and fleets continue to use `eFACTION` without behavioral changes.
- A defeated actor can be replaced by a successor without invalidating old references.
- A relationship can be updated without directly mutating unrelated legacy arrays.
- A player can inspect a discovered actor's known public stance without seeing hidden suspicion or
  private facts.

## 15. Open questions

- Should institutions such as the Imperium be actors, or should Terra be an actor composed of
  several institutions with a shared policy layer?
- Should asymmetric relations be modeled as two independent records or one canonical pair with
  per-side views?
- Which actor IDs must be stable across procedural generation and save migration?
- Is one aggregate `cohesion` value enough for an NPC Chapter, or are company-level factions
  required in the first release?
- How are political actors created when the current game only supports one detailed Chapter
  roster?

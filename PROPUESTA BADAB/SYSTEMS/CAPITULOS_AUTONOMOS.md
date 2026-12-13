# NPC Chapters and Autonomy

Status: `PROPOSED`
Scope: persistent Marine Chapters that act as political and military actors rather than generic
enemy fleets.

## 1. Problem

The current game can represent enemy fleets and planets by `eFACTION`, but it cannot represent an
NPC Chapter as a named organization with its own doctrine, goals, homeworld, fleet, leadership,
grievances, political status, and diplomatic history.

A Badab-like situation requires more than hostile Chapter fleets. It requires Chapters that can
negotiate, refuse orders, withhold support, accept recognition, split internally, or choose a
different side in an existing war.

## 2. Design goals

- Create named NPC Chapters with persistent identity and strategic capabilities.
- Let Chapters pursue goals independently of the player.
- Represent autonomy as an outcome of politics, economy, legitimacy, and military confidence.
- Permit loyalty, strain, autonomy, secession, and war to coexist without forcing a linear path.
- Support off-screen behavior at a manageable simulation cost.
- Materialize detailed interactions only when the player is involved.
- Preserve `eFACTION` compatibility for existing fleet and battle systems.

## 3. Non-goals

- Simulate every NPC Marine or company individually in the first release.
- Give every Chapter a full editable roster.
- Make every Chapter a spacefaring empire in the first release.
- Reproduce every canonical Chapter and event.
- Replace existing enemy fleet AI before its behavior is adapted.

## 4. Chapter actor state

In addition to the common actor fields:

```gml
{
    actor_type: "chapter",
    chapter_seed: "iron_wolves",
    home_system: "iron_wolves_home",
    home_planet: 2,
    progenitor: "astartes",
    chapter_master: "leader_iron_wolves_01",
    doctrine: "siege",
    methods: ["hold_the_line", "attrition", "honor_bound"],
    strategic_capability: {
        manpower: 420,
        capital_ships: 2,
        cruisers: 4,
        escorts: 8,
        home_defence: 65,
        industrial_capacity: 35,
        logistics_capacity: 50,
    },
    legal_status_ids: ["legal_imperium_subject_01"],
    legal_status_summary: "imperial_subject",
    autonomy: {
        declared: false,
        legitimacy_claim: 0,
        self_governance: 15,
    },
    internal: {
        cohesion: 80,
        loyalists: 60,
        reformists: 25,
        separatists: 15,
    },
    obligation_ids: [],
    domain_ids: [],
    claim_ids: [],
}
```

These lists are references to durable records owned by the obligation, territory, and claim
systems. They do not duplicate their state.

## 5. Political status and autonomy

A single autonomy slider is insufficient. The following axes should remain distinct:

- `legal_status`: recognized relationship with the Imperium.
- `alignment`: practical willingness to cooperate with the player and Imperial institutions.
- `cohesion`: internal agreement within the Chapter.
- `war_state`: whether active hostilities exist with a specific actor.
- `legitimacy_claim`: perceived right to self-government or secession.
- `self_governance`: actual independent capacity and practice.

Suggested legal status values:

- `imperial_subject`
- `provisional_charter`
- `autonomous_unrecognized`
- `autonomous_recognized`
- `secessionist`
- `excommunicate`
- `destroyed`
- `successor_pending`

Legal status should be authority-scoped rather than a single global enum. The same Chapter may be
recognized as an autonomous industrial authority by the Mechanicus while the Inquisition rejects
its political claim. Each status record should identify the granting authority, jurisdiction,
validity period, and any recognition record. `legal_status_summary` is only a player-facing
projection and is never authoritative.

Alignment is a relation to a particular target actor, not a single global value. An NPC Chapter
can be hostile to Terra, friendly to the player, and at war with another Chapter simultaneously.
It can also change its alignment in one conflict without changing its legal status or institutional
loyalty.

## 6. Drivers of autonomy

Autonomy should emerge from several interacting variables.

### Grievances

Persistent examples:

- Imperial tithe arrears.
- A refused request for reinforcements.
- Uncompensated losses.
- Territorial seizure or disputed domain.
- An incompetent or humiliating Imperial governor.
- Failed promises from Terra.
- Heresy accusations or Inquisition pressure.
- Preferential treatment of another Chapter.

Grievances have source, severity, age, legitimacy, and whether they are public.

### Military confidence

A Chapter that has defended its domain successfully may believe it no longer needs Terra. This can
increase the legitimacy of autonomy but also attract Imperial attention.

### Economic self-sufficiency

A Chapter that controls enough production and logistics can sustain autonomy. A Chapter that
depends on Imperial resupply has less leverage.

### Legitimacy and recognition

Recognition by Terra, the player, or peer Chapters increases the practical legitimacy of
autonomy. Illegitimate claims can still occur, especially under ambitious leadership. Recognition
must specify the authority, domain or jurisdiction, stance, and confidence. A Chapter may gain
industrial recognition while losing political legitimacy, or the reverse.

### Internal cohesion

A cohesive Chapter can present a unified front. A divided Chapter may split, invite intervention,
or allow a reformist faction to negotiate separately.

### External patrons and threats

An actor may accept autonomy in exchange for support, or become autonomous because another power
offers protection.

## 7. NPC Chapter goals

Initial goal library:

- Protect the homeworld.
- Reclaim a lost domain.
- Secure recognition of autonomy.
- Pay or repudiate a tithe debt.
- Recover lost gene-seed.
- Destroy a named enemy.
- Defend an ally.
- Preserve an oath.
- Expand resource production.
- Secure a successor.
- Suppress internal heresy.
- Maintain Codex-compliant strength.
- Build a fleet capable of independent operations.

Each goal contains a priority, progress, conditions, and possible diplomacy or conflict actions.

## 8. Off-screen behavior

NPC Chapters should be simulated in aggregate.

Recommended update frequency:

- Every turn: conflicts, immediate consequences, and deadlines.
- Every three to six turns: strategic goals, logistics, and diplomacy proposals.
- Every twelve to twenty-four turns: long-term autonomy and coalition changes.

Off-screen actions can include:

- Secure resources.
- Repair or reinforce the homeworld.
- Move or rebuild fleets.
- Pay, defer, or dispute an obligation.
- Send a proposal or request.
- Accept or reject a treaty.
- Reinforce an ally or rival.
- Raid a weaker actor.
- Expand a domain.
- Declare autonomy.
- Suppress an internal movement.
- Split a succession dispute.
- Change allegiance in a conflict.

Every action should have a plausible target selected from the actor's goals and relations.

## 9. Materializing an NPC Chapter

Detailed Chapter interaction should occur only when needed:

- The player enters the Chapter's domain.
- A diplomatic audience is triggered.
- The Chapter joins or leaves a conflict.
- The player contests a world or fleet.
- A major decision requires Chapter leadership input.

Materialization can use the current Chapter data format where practical, but it does not require
rebuilding the player's full company and veteran system for every NPC.

## 10. Leadership

Each NPC Chapter needs a leader identity and possibly a small leadership group.

Leader fields:

- Stable ID and name.
- Chapter Master or equivalent role.
- Traits and preferences.
- Personal relation to the player and Imperium.
- Tenure and legitimacy.
- Potential rival claimants.

Leadership changes should be possible through death, disappearance, challenge, or political crisis.
A succession dispute can create a successor actor or split an existing Chapter into factions.

## 11. Internal factions

The first release should use aggregate internal percentages rather than full company-level
simulation.

Internal groups:

- `loyalists`: preserve Imperial integration.
- `reformists`: seek limited autonomy or reform.
- `separatists`: seek secession.
- `unknown`: uncommitted.

The percentages can shift through visible decisions, leadership, defeats, corruption, and
diplomacy. Internal cohesion determines whether the Chapter acts as one actor.

Internal support should be distinguished from institutional loyalty. A Chapter can be strongly
cohesive around a secessionist leader while retaining low loyalty toward Terra. A loyal but
factional Chapter can have high institutional loyalty and low cohesion.

A full company-level internal model is deferred until aggregate behavior proves insufficient.

## 12. Joining conflicts

An actor's conflict side should not be permanent.

A Chapter may:

- Remain neutral.
- Join the player.
- Join an Imperial coalition.
- Join a rival Chapter.
- Accept a defensive alliance.
- Enter a separate war.
- Switch sides after a betrayal or changed goal.
- Be expelled from a coalition.
- Form a new coalition after victory.

Coalitions should be fragile when members have conflicting goals. Their cohesion can depend on a
shared enemy, a common leader, mutual benefit, or binding obligations.

## 13. AI decision policy

For each considered action:

1. Check whether the action is currently possible.
2. Score goal fit.
3. Score expected benefit and cost.
4. Apply relation, fear, trust, honor, legitimacy, and cohesion modifiers.
5. Consider the action's effect on active conflicts.
6. Choose an action with bounded randomness, then record the reason.

The reason is valuable for debugging and for an optional detailed event log.

## 14. Compatibility with existing enemy fleets

Existing enemy fleets have `eFACTION` and follow current AI scripts. During migration:

- NPC Chapter fleets receive `actor_id` when materialized or generated by the new system.
- `eFACTION` remains their battle and sprite identity.
- Existing fleet AI remains authoritative until the new strategic layer can issue meaningful
  orders.
- The strategic layer may create goals such as raid, defend, escort, or attack a front.
- The fleet AI resolves those orders through its current movement and combat behavior.

This avoids rewriting fleet AI as part of the political overhaul.

## 15. Player interactions

The player should be able to:

- Learn about an NPC Chapter through rumor or intelligence.
- Open diplomacy with its leadership.
- Offer or request support.
- Recognize autonomy or deny it.
- Offer refuge, resources, territory, or military support.
- Threaten, shame, bribe, or manipulate it.
- Ally against a common enemy.
- Invite it into a coalition.
- Betray it and face persistent consequences.
- Sponsor a reformist or separatist faction.
- Support a successor during a succession crisis.

The player's Chapter should not automatically command every loyal NPC Chapter. Influence comes
from legitimacy, reputation, shared goals, debt, force, and choices.

## 16. Acceptance criteria

- Two NPC Chapters with the same `eFACTION` have independent goals, relations, and capability
  values.
- An NPC Chapter can request support and remember the player's answer.
- Unpaid obligations and refused requests can create persistent grievances.
- A Chapter's legal status, alignment, and cohesion can differ.
- A Chapter can become autonomous without becoming a Chaos actor.
- A Chapter can join, leave, or change sides in a conflict.
- Off-screen Chapters can change strength, resources, and relations without player input.
- A player can prevent a secession through diplomacy in at least one reproducible scenario.
- A player can provoke secession through consistent failures to meet obligations.
- Existing enemy fleets and battles continue to work.

## 17. Open questions

- Should NPC Chapters use the current `datafiles/main/chapters` definitions or a smaller political
  definition format?
- How much of NPC Chapter strength should be generated procedurally?
- Should legal autonomy be recognized by a single institution or require several?
- Can a Chapter contain multiple playable character leaders?
- How should the player interact with NPC Chapters that follow radically different doctrine from
  the player's Chapter?
- What causes a Chapter to split rather than merely lose cohesion?

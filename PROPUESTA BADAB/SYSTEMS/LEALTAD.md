# Loyalty, Suspicion, Prestige, and Honor

Status: `PROPOSED`
Scope: separating the different meanings currently grouped under loyalty and connecting them to
diplomacy, internal Chapter behavior, inspections, and succession.

## 1. Problem

The current game has several related but inconsistent concepts:

- Chapter-wide `loyalty` and `loyalty_hidden` in `obj_controller`.
- Per-Marine `loyalty` in the Marine struct.
- `disposition[]` toward Imperial institutions.
- `inspection_passes`, penitent status, and detection timers.
- Hardcoded loyalty reasons in `scripts/scr_loyalty/scr_loyalty.gml`.
- Traits and role values that sometimes affect loyalty implicitly.

The word loyalty currently mixes institutional allegiance, personal devotion, hidden suspicion,
and public reputation. A single value cannot represent a Chapter that is ideologically loyal but
suspected of heresy, or a veteran who personally respects the Chapter Master but rejects an
Imperial order.

## 2. Design goals

- Separate institutional loyalty, personal loyalty, internal cohesion, suspicion, prestige, and
  honor.
- Make each value affect distinct systems.
- Preserve current per-Marine loyalty behavior through an adapter.
- Make NPC Chapters and the player Chapter understandable under one conceptual model.
- Turn loyalty changes into visible political consequences rather than isolated penalties.
- Support loyalty loss, recovery, internal dissent, and reform.

## 3. Core concepts

### Institutional loyalty

Loyalty to a political order, institution, or Chapter.

Examples:

- Player Chapter toward the Imperium and Codex Astartes.
- NPC Chapter toward Terra.
- NPC company toward its own Chapter's leadership.

This value changes slowly and affects sanctions, support, inspections, and willingness to obey
orders. It is directed toward a specific institution or authority. It is not the same as legal
status: an actor can remain legally Imperial while being practically disloyal, and a formally
recognized autonomous actor can still hold strong loyalty toward an Imperial institution.

### Personal loyalty

Loyalty of an individual Marine to a leader.

Examples:

- Marine toward the Chapter Master.
- Marine toward a company commander.
- Chapter Master toward a trusted advisor.

This value changes quickly and affects obedience, volunteering, challenging decisions, and
defection.

### Internal cohesion

The ability of a Chapter or company to act as one body.

This is not loyalty to the Imperium. A Chapter can be highly cohesive while secessionist, or
united in loyalty while divided by factional conflict.

### Suspicion

Institutional belief that an actor may be heretical, corrupt, or disloyal.

Suspicion can be hidden or public. It affects inspections, evidence requirements, accusations, and
the credibility of denials. It is held by a specific institution and can have separate public and
hidden values when evidence is not yet public.

### Prestige

Public reputation, glory, honor among peers, and political influence.

Prestige affects bargaining power and recruitment but is not a moral judgment.

### Honor

A behavioral constraint or preference concerning oaths, fair conduct, promises, and status.

Honor can make an actor accept a worse material deal, refuse an insulting offer, or demand
redress after a breach.

## 4. Proposed data

The player's Chapter should maintain explicit aggregate state:

```gml
{
    institutional_loyalty: {
        imperium: 72,
        mechanicus: 61,
        inquisition: 44,
        ecclesiarchy: 68,
    },
    suspicion: {
        imperium: 18,
        mechanicus: 10,
        inquisition: 37,
        ecclesiarchy: 12,
    },
    prestige: 55,
    honor_traits: ["honor_bound", "avenging"],
    honor_constraints: [],
    cohesion: 82,
}
```

Honor is represented by explicit traits and constraints, not by one authoritative good-is-high
meter. Per-Marine state remains on the Marine:

```gml
{
    loyalty: 74,
    loyalty_sources: {
        leader: 10,
        company: 8,
        cause: -4,
    },
}
```

NPC Chapter actors use the aggregate model plus an internal group breakdown.

## 5. Compatibility and migration

Current values must not be discarded without a clear mapping.

| Current value | Proposed destination |
| --- | --- |
| `obj_controller.loyalty` | Legacy hybrid. Keep it available through an approved transition path, then split it through audited causes rather than mapping it directly to institutional loyalty. Document intentional differences. |
| `obj_controller.loyalty_hidden` | Legacy hidden standing. Split between institutional suspicion and hidden support through audited causes. |
| `disposition[eFACTION.IMPERIUM]` | Imperial institution opinion, not identical to loyalty. |
| `disposition[eFACTION.INQUISITION]` | Inquisition opinion, not identical to suspicion. |
| Marine `loyalty` | Personal loyalty, retained directly. |
| `penitent` | Legal and narrative status, not a loyalty value. |
| `inspection_passes` | Evidence or procedural buffer used by inspections. |

During migration, legacy code should read through accessors rather than direct arrays wherever
practical. This allows the underlying representation to change without rewriting every caller in
one step. A one-to-one conversion of `loyalty` into institutional loyalty is prohibited because
the current value mixes allegiance, suspicion, named crimes, and procedural effects.

## 6. Causes of loyalty change

Loyalty should change through named causes, not unexplained arithmetic.

Cause record:

```gml
{
    cause_id: "leader_ignored_losses",
    category: "leadership",
    intensity: -8,
    duration: 0,
    source_actor: "player_chapter",
    affected_scope: "company_3",
    visible: true,
}
```

Categories:

- Leadership competence or failure.
- Honor and promise fulfillment.
- Treatment of casualties.
- Resource scarcity.
- Ideology and faith.
- Corruption or mutation.
- Xeno contact.
- Imperial recognition or contempt.
- Blood debt and revenge.
- Shared hardship.
- Unjust orders.
- Favoritism.
- Heresy exposure.

Named causes improve logs and allow later reversal or decay.

## 7. Institutional loyalty effects

| Condition | Possible consequence |
| --- | --- |
| High Imperium loyalty | Better requisition, official support, reduced inspection pressure. |
| Low Imperium loyalty | More scrutiny, fewer institutional grants, calls to restore the oath. |
| Very low loyalty | Imperial ultimatum, investigation, sanctions, attempted intervention. |
| Low Mechanicus loyalty | Withheld technical support, resource disputes, repair restrictions. |
| Low Inquisition loyalty | Aggressive investigations, reduced legitimacy, risk of accusation. |

Consequences should be policy-driven and data-defined rather than embedded in every check.

## 8. Personal loyalty effects

Personal loyalty can affect:

- Willingness to accept a dangerous or unpopular order.
- Quality of support for the Chapter Master's decisions.
- Succession votes.
- Participation in internal factions.
- Volunteering for penance or a last stand.
- Reporting dissent or covering misconduct.
- Defection to another actor.
- Attempted coup or challenge.

Personal loyalty should not make a Marine irrational. It modifies priority and willingness under
pressure, especially when orders conflict with strongly held obligations.

## 9. Suspicion and inspections

Suspicion is not the inverse of loyalty.

A highly loyal Chapter may be suspected because of:

- Gene-seed mutation.
- Missing specialists.
- Unauthorized non-Codex growth.
- Contact with forbidden factions.
- Artifact use.
- Concealed casualties.
- Poor record keeping.

A disloyal Chapter may not be suspected if it is politically skilled or institutionally useful.

Inspections should evaluate evidence and suspicion separately:

```text
inspection outcome = evidence strength + suspicion + institutional hostility
                   - procedural credibility - cooperation - privilege
```

The result can be a pass, formal warning, investigation, seizure, summons, purge, or
excommunication.

## 10. Internal dissent

When institutional or personal loyalty crosses a threshold, the affected group may generate a
dissent record.

Dissent record:

```gml
{
    dissent_id: "dissent_17",
    scope: "chapter",
    cause: "refused_crusade",
    support: 23,
    demand: "recognise_autonomy",
    external_support: ["chapter_iron_wolves"],
    state: "open",
}
```

Dissent can be resolved by:

- Concession.
- Repression or purge.
- Redistribution of leadership.
- A compromise.
- Negotiation with dissent leaders.
- External intervention.
- Military defeat.
- Voluntary exile or secession.

## 11. Prestige and honor

Prestige should be gained through:

- Victories.
- Successful crusades.
- Renowned artifacts.
- Recovery of lost Chapters.
- Public service to the Imperium.
- Defending a frontier.

Prestige should be lost through:

- Defeat without compensation.
- Broken oaths.
- Cowardice or needless sacrifice.
- Failure to recover the Fallen.
- Public humiliation.
- Excommunication.

Honor is best represented as a set of traits or policies rather than a high-is-good meter.
A low honor value does not necessarily make an actor evil. It can mean pragmatism.

## 12. Loyalty recovery

Loyalty should not always be a one-way penalty.

Recovery paths:

- Fulfilling a neglected duty.
- Public apology.
- Compensation.
- Restoring a lost standard.
- Honoring a blood debt.
- Successful shared campaign.
- Removing a corrupt leader.
- Returning a relic or artifact.
- Accepting legitimate Imperial authority.

Some causes should create permanent scars or legal consequences even when the numeric value
recovers.

## 13. NPC Chapter loyalty

For an NPC Chapter:

- Institutional loyalty is represented through relations with Imperial institutions.
- Personal loyalty is represented by its leader and internal factions.
- Suspicion is institution-specific.
- Prestige affects the Chapter's ability to recruit allies and claim legitimacy.
- Honor affects treaty behavior and reaction to insults or broken promises.

This allows an NPC Chapter to be simultaneously autonomous, suspicious, prestigious, and bound
by an oath to the player.

## 14. Required effects and policies

A generic effect registry should include:

- `alter_institutional_loyalty`.
- `alter_personal_loyalty`.
- `alter_suspicion`.
- `alter_prestige`.
- `alter_cohesion`.
- `add_loyalty_cause`.
- `resolve_loyalty_cause`.
- `create_dissent`.
- `resolve_dissent`.
- `trigger_inspection`.
- `issue_sanction`.
- `grant_recognition`.
- `initiate_succession_crisis`.

Policies should map thresholds and causes to outcomes. The first version should keep policy tables
small and readable.

## 15. Acceptance criteria

- The game can represent high institutional loyalty and high suspicion at the same time.
- Personal loyalty to the Chapter Master is independent from Imperial institutional loyalty.
- A named cause explains a loyalty change in the log and the player-facing tooltip or panel.
- An NPC Chapter can become internally divided without immediately declaring secession.
- An inspection can detect evidence even when the Chapter is loyal.
- A dismissed loyalty cause can recover some value unless it is explicitly marked permanent.
- Classified current save files load through documented migration paths that preserve data
  integrity and do not synthesize loyalty causes. Unsupported shapes fail loudly.
- Existing per-Marine loyalty and inspection paths remain available through explicit adapters until
  audited causes replace the relevant authority.

## 16. Open questions

- Should prestige be global to the Chapter or separate by reputation category?
- How should inherited honor traits work for successors?
- Is per-company cohesion required for the first NPC Chapter prototype?
- Should the player be able to see exact personal loyalty values for every Marine?
- Which loyalty changes should be visible to other actors, and which remain private?
- How does a successful coup or excommunication affect personal loyalty?

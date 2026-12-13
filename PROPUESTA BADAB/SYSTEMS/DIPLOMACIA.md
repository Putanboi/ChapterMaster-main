# Diplomacy and Political AI

Status: `PROPOSED`
Scope: reusable negotiation between the player, NPC Chapters, institutions, governments, and
other political actors.

## 1. Problem

The current diplomacy system is centered on the fixed `eFACTION` list. `scr_dialogue.gml` owns
branching conversation and direct effects, `scr_diplomacy_helpers.gml` owns a small option
model, and `disposition[]` is the main long-term relationship value. This works for a limited
number of faction encounters but cannot express competing Chapters, treaties, multi-term
negotiations, changing goals, or the difference between trust, fear, debt, and legitimacy.

The new system must make diplomacy a reusable simulation over political actors. The dialogue UI
should present that simulation, not contain its business rules.

## 2. Design goals

- Support offers, requests, demands, threats, guarantees, and treaties.
- Evaluate proposals using the target actor's goals, relations, traits, and knowledge.
- Produce accepted, rejected, conditional, countered, delayed, or misunderstood outcomes.
- Persist negotiations and their terms across turns.
- Allow actors to remember both the proposal and how it was handled.
- Produce consequences that can change autonomy, loyalty, economy, and war.
- Keep legacy faction diplomacy operational during migration.

## 3. Non-goals

- A general-purpose conversation AI.
- Real-time negotiation.
- A minigame whose optimum always depends on hidden arithmetic.
- Unlimited free-form promises.
- Replacing dramatic authored dialogue.

## 4. Negotiation as persistent state

A negotiation, its proposals, and its terms should be separate records. A negotiation is a
resumable session; a proposal is one immutable offer in that session; a term is one directed
commitment or transfer.

### Negotiation

```gml
{
    negotiation_id: "neg_0042",
    initiator_actor: "player_chapter",
    target_actor: "chapter_iron_wolves",
    topic: "mutual_defence",
    status: "active",
    opened_turn: 88,
    deadline_turn: 92,
    round: 2,
    max_rounds: 4,
    proposal_ids: ["proposal_018", "proposal_019", "proposal_020"],
    current_proposal_id: "proposal_020",
    considered_fact_ids: [],
    resolution: {},
}
```

Negotiation statuses:

- `draft`
- `active`
- `accepted`
- `rejected`
- `expired`
- `withdrawn`
- `broken`
- `fulfilled`

### Proposal

```gml
{
    proposal_id: "proposal_020",
    negotiation_id: "neg_0042",
    proposer_actor: "player_chapter",
    target_actor: "chapter_iron_wolves",
    action_type: "offer",
    parent_proposal_id: "proposal_019",
    term_ids: ["term_022", "term_023"],
    red_line: "",
    threat_term_ids: [],
    deadline_turn: 92,
    status: "pending",
    created_turn: 90,
    evaluation_snapshot_id: "",
}
```

Proposal statuses:

- `pending`
- `superseded`
- `accepted`
- `accepted_with_conditions`
- `rejected`
- `countered`
- `delayed`
- `misunderstood`
- `leaked`
- `expired`
- `withdrawn`

### Term

```gml
{
    term_id: "term_022",
    term_type: "troop_commitment",
    giver_actor: "player_chapter",
    receiver_actor: "chapter_iron_wolves",
    amount: 2,
    unit: "battle_companies",
    target_id: "badab_primaris",
    condition_ids: [],
    starts_turn: 90,
    ends_turn: 95,
    one_time: false,
}
```

A negotiation should be resumable. It is not merely a dialogue path.

## 5. Action types

The first implementation should support a small generic vocabulary:

| Action | Meaning |
| --- | --- |
| `offer` | Propose a benefit without requiring a reciprocal concession. |
| `request` | Ask for a benefit, possibly with a stated exchange. |
| `demand` | Require compliance with an ultimatum or deadline. |
| `threaten` | State consequences if terms are refused. |
| `guarantee` | Promise support, protection, or recognition. |
| `apologize` | Attempt to repair a prior grievance or breach. |
| `forgive` | Release a debt, obligation, or grievance. |

Topic-specific actions can be composed from these primitives or added as registered actions.

## 6. Terms

Terms should be small data records with a common value model.

```gml
{
    term_type: "resource_transfer",
    resource: "requisition",
    amount: 100,
    direction: "to_target",
    recurring: false,
    duration_turns: 0,
}
```

Recommended term types:

- `resource_transfer`: requisition, industrial capacity, gene-seed, or a future common resource.
- `troop_commitment`: temporary or permanent force contribution.
- `fleet_commitment`: escorts, patrols, or expeditionary support.
- `territory`: temporary access, stewardship, recognition, or transfer.
- `recognition`: legitimacy, charter, autonomy, or formal status.
- `non_aggression`.
- `mutual_defence`.
- `joint_operation`.
- `trade_concession`.
- `tribute_or_tithe`.
- `blood_debt`.
- `public_endorsement`.
- `information`.
- `forgiveness`.
- `apology`.

Terms can be conditional. For example, a troop commitment can require the target to hold a
specific system for a number of turns.

## 7. Evaluation model

The target actor evaluates a proposal deterministically.

Conceptual score:

```text
utility = value_received
        - cost_of_concession
        - risk_of_promise
        + goal_fit
        + relation_modifier
        + legitimacy_modifier
        + fear_modifier
        + precedent_modifier
        - concession_to_other_actor
```

The final implementation may use categories and lookup tables instead of one formula. It must
never depend on hidden random success alone.

### Value received

Terms have a value relative to the target's current needs. A Chapter short of gene-seed values
gene-seed highly; a Chapter with excess gene-seed values it less.

### Cost of concession

Conceding autonomy, territory, tribute, or military access has a political cost even when the
short-term benefit is high.

### Goal fit

The most important term should usually be goal fit. An actor that wants recognition may accept
a costly offer that another actor would reject.

### Relation modifiers

- Trust increases the perceived reliability of promises.
- Fear can make threats effective but damages legitimacy and trust.
- Active obligations and their credit improve willingness to cooperate.
- Hostility reduces tolerance for concessions.
- Tension changes the cost of rejecting a proposal.
- Respect, affinity, honor, reputation, and authority-scoped recognition can override material
  value in different ways.

Debt, obligations, and legal recognition are separate durable records, not numeric relation
dimensions. Leverage is also not a relation dimension. It is derived from executable capability,
target vulnerability, cost, evidence, legitimacy, and time pressure. A target can fear an actor
without that actor possessing credible leverage over it.

### Precedent

Previously accepted concessions can affect future demands. A Chapter that obtained recognition
once may believe it can obtain it again.

## 8. Resolution outcomes

A proposal should not have a binary result.

| Outcome | Meaning |
| --- | --- |
| `accepted` | Terms are accepted as written. |
| `accepted_with_conditions` | Terms are accepted after adding a condition. |
| `countered` | Target proposes different terms. |
| `rejected` | Target refuses. |
| `delayed` | Target needs time or another actor's approval. |
| `misunderstood` | Target interprets intent incorrectly and proposes a harmful term. |
| `leaked` | A third party learns or publicizes the negotiation. |
| `expired` | Deadline passes without resolution. |

Player-facing failure should explain the political category without exposing the exact score:
for example, "The Chapter sees little honor in surrendering its command rights" rather than
"trust -20, goal fit -4".

## 9. Counteroffer generation

A target can request a different combination of terms.

Rules:

- Counteroffer value should be close to the target's acceptable range.
- A counteroffer should expose the dimension that blocks agreement, expressed in player-facing
  terms.
- Repeated failed negotiation should not loop forever. After a bounded number of attempts, the
  negotiation fails or changes topic.
- The player may accept, reject, or modify the counteroffer.

## 10. Threats and coercion

Threats should be distinct from offers.

A threat contains:

- A credible consequence.
- A deadline.
- A declared red line.
- Evidence the target may observe.

Effects:

- Fear can increase short-term compliance.
- Unfulfilled threats increase hostility and damage trust.
- Threats against civilians, innocents, or sacred institutions can cause severe legitimacy loss.
- A target that believes the threat is non-credible may gain opinion in its own evaluation of the
  source's honesty.

Coercion should be usable but not universally optimal.

## 11. Political AI policy

Each actor evaluates opportunities in this order:

1. Filter opportunities that violate hard constraints, such as accepting a treaty that prevents
   survival or promising without authority.
2. Score alignment with active goals.
3. Evaluate immediate terms and risks.
4. Apply relation, trait, recognition, and legitimacy modifiers.
5. Select an outcome according to personality and current pressure.
6. Record a rational explanation for the log and debugging tools.

The player is an actor with a stable identity, but the engine must never silently accept or reject
a proposal on the player's behalf. It can validate requirements and present consequences. The user
makes the final choice.

Political authority can be delegated through a mandate. A governor or emissary may negotiate for
an institution only within the action types and jurisdictions allowed by that mandate.

### Personality and traits

Initial traits should affect scoring and preferred outcomes:

- `honor_bound`: values oaths, public legitimacy, and honorable terms.
- `isolationist`: rejects unnecessary entanglement.
- `expansionist`: values territory and resource access.
- `zealous`: prioritizes faith or purity.
- `opportunist`: responds strongly to present advantage.
- `pragmatic`: prioritizes survival and results.
- `vengeful`: gives high weight to named enemies and blood debts.
- `loyal`: gives high weight to existing bonds and obligations.

Traits should be legible to the player through dialogue and behavior.

## 12. Diplomacy UI requirements

The diplomacy screen should show:

- Actor name, type, known affiliation, and current stance.
- Current demand or proposal.
- Public relation dimensions such as trust, fear, and hostility when known, with debt and
  obligations listed as separate durable records.
- Active treaties and unresolved grievances.
- Player leverage sources without exact outcome percentages.
- Deadline and consequence of expiry.
- Whether information is confirmed, suspected, or rumored.

The UI should support:

- Offering, requesting, demanding, threatening, and apologizing.
- Composing a proposal from multiple terms.
- Reviewing a counteroffer.
- Withdrawing or expiring a negotiation.
- Inspecting how the target perceives the player's offer in broad terms.

## 13. Legacy migration

The current dialogue path can remain available as a legacy adapter while new diplomacy is
introduced. It is an integration mechanism, not a constraint on the target diplomacy model.

Migration strategy:

1. Add the negotiation model and registry without changing existing dialogue.
2. Represent existing major-faction audiences as legacy negotiations driven by current dialogue.
3. Convert selected outcomes to actor relations through the adapter.
4. Introduce NPC Chapter audiences using only the new model.
5. Migrate legacy `disposition` changes to relation effects only after approved-difference and
   exactly-once testing.

Existing `scr_dialogue.gml` should not grow further. New conversation content should use authored
presentation around a resolved negotiation result.

## 14. Knowledge and authority

Diplomatic actors should use only information they know or suspect. Each relation dimension needs
a confidence value so an unknown dimension is not mistaken for a confirmed zero. Facts can be
public, private, suspected, rumored, or refuted. Knowledge is stored per observer, not inherited
from the actor that performed an action.

Legal status and recognition are authority-scoped. The Mechanicus can recognize a Chapter's
industrial authority while the Inquisition rejects its political claim. A Chapter can therefore
be legally Imperial in one jurisdiction, autonomous in another, and secessionist before a third
institution.

## 15. Required effects

Diplomacy outcomes need a registry of atomic effects:

- `alter_relation`.
- `add_grievance`.
- `clear_grievance`.
- `create_debt`.
- `repay_debt`.
- `create_obligation`.
- `fulfill_obligation`.
- `break_obligation`.
- `alter_legitimacy`.
- `alter_autonomy_status`.
- `transfer_resource`.
- `commit_force`.
- `release_force`.
- `set_actor_flag`.
- `add_memory`.
- `publicize`.
- `start_conflict`.
- `propose_treaty`.
- `terminate_treaty`.
- `schedule_decision`.

Effects must be idempotent or carry a unique operation ID so repeated evaluation cannot duplicate
transfers, debts, or treaties.

## 16. Acceptance criteria

- An NPC Chapter can request a specific commitment and evaluate the player's response using its
  goals and relations.
- A proposal can be accepted, rejected, or countered.
- A counteroffer can be accepted and creates the exact promised persistent effect.
- Trust, fear, debt, and legitimacy can produce different outcomes from the same opinion value.
- A deadline expiry produces the configured default outcome.
- A broken treaty changes future trust and may trigger retaliation.
- A negotiation survives save/load with its terms, status, deadline, and history intact.
- Legacy major-faction diplomacy remains available through an explicit adapter until replaced, and
  every intentional player-visible difference is documented.
- The player can understand why an offer failed at a political level without seeing raw scoring.

## 17. Open questions

- Should diplomacy permit simultaneous negotiations with several actors?
- Are bribes and gifts normal terms, corruption events, or both depending on context?
- How much authored dialogue is required for each action type?
- Should institutions use shared relation rules or custom policies?
- Can a Chapter delegate negotiation to another actor or representative?
- What is the expected number of active negotiations in a normal campaign?

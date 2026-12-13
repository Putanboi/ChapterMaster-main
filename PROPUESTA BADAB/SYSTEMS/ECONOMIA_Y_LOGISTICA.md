# Economy and Logistics

Status: `PROPOSED`
Scope: production, logistics, upkeep, obligations, reserves, shortages, and diplomatic leverage.

## 1. Problem

The current economy is calculated in `scripts/scr_income/scr_income.gml` as a flat per-turn income
bucketed by base income, home worlds, forges, agriculture, training, fleets, trade, and tribute.
`obj_controller.Step_0.gml` then adds those buckets into `income`. `obj_controller.requisition` is
the main spendable resource, while gene-seed, STC fragments, information chips, equipment, and
sector-specific favors are tracked separately.

This is sufficient for the current campaign loop, but it cannot express the political and military
consequences required by persistent crises:

- An unpaid Imperial tithe is not visible as a debt or grievance.
- A blockade does not reduce production or interrupt supply.
- A fleet can have no maintenance cost while far from its logistical base.
- An autonomous Chapter cannot retain, dispute, or redirect part of its income.
- A Chapter cannot deliberately underpay, overpay, defer, or bargain around an obligation.
- Production does not compete with recruitment, fleet construction, or expeditionary commitments.
- Trade value is calculated at diplomacy time and does not create a durable market position.

The economy therefore needs to become a flow model with strategic consequences, while retaining the
current requisition-based spending loop for the player.

## 2. Design goals

- Separate production, logistics, upkeep, obligations, reserves, and consequences.
- Make scarcity and logistics relevant to diplomacy without exposing spreadsheet management.
- Allow tithe, tribute, and treaty payments to be persistent obligations.
- Let actors deliberately pay, defer, partially pay, dispute, or repudiate obligations.
- Let diplomacy and conflict commit forces and resources that affect later turns.
- Keep the player's current requisition, trade, and upgrade loops compatible.
- Produce understandable summaries rather than a full accounting simulation.
- Support aggregate NPC Chapters without simulating every planet economy.

## 3. Non-goals

- A full accounting ledger for every transaction.
- A free-form commodity market with thousands of goods.
- Exact simulation of every worker, factory, or population.
- Replacing the current requisition cost values in the first implementation.
- Letting the player micromanage every NPC Chapter's budget.
- Making economic opacity a substitute for meaningful agency.

## 4. Resource model

The first model should use a small set of strategic resources:

| Resource | Meaning | Initial player mapping |
| --- | --- | --- |
| `requisition` | Flexible Imperial funds and local currency. | Existing `obj_controller.requisition`. |
| `industrial_output` | Capacity available for equipment, vehicles, fleets, and fortification. | Derived from forge, hive, and industrial domains. |
| `food_output` | Population support and manpower replacement capacity. | Derived from agriculture and hive production. |
| `strategic_stock` | Material reserves usable for expeditionary supply and emergencies. | New aggregate reserve. |
| `gene_seed` | Strategic replacement resource. | Existing `obj_controller.gene_seed`. |
| `fleet_capacity` | Sustainable deployment and maintenance capacity. | Derived from fleet and logistical assets. |
| `logistics_capacity` | Ability to move and sustain forces beyond the home system. | Derived from owned routes, fleet strength, and infrastructure. |
| `tithe_capacity` | Maximum amount an actor can remit while preserving internal support. | Derived from legitimacy, production, and obligations. |

These categories are intentionally strategic. The game should not require the player to manage tons
of ore, food, fuel, and ammunition separately in the first release.

## 5. Actor economy state

Each political actor should own an economy record.

```gml
{
    production: {
        requisition: 120,
        industrial: 35,
        food: 55,
        strategic_stock: 18,
        gene_seed: 3,
    },
    maintenance: {
        chapter: 18,
        fleets: 12,
        territory: 6,
        commitments: 4,
    },
    reserves: {
        requisition: 40,
        industrial: 6,
        strategic_stock: 5,
    },
    logistics: {
        capacity: 50,
        used: 22,
        routes_open: 4,
        supply_factor: 90,
    },
    obligations: [],
    shortages: [],
}
```

The player actor should project this state to the current controller values. NPC Chapters can use
the same model at aggregate scale.

## 6. Income and expenditure

### Production

Potential production sources:

- Base Chapter income.
- Homeworld and other controlled worlds.
- Forge and hive industrial output.
- Agricultural and food output.
- Trade and licensing.
- Tribute from subordinate worlds.
- Limited salvage from recent victories.

Production should be calculated from state and then modified by conditions. A controlled but
besieged world may produce less. A recognized autonomous actor may retain a different share. A
blockaded trade route may contribute nothing.

### Upkeep

Potential expenditure categories:

- Chapter and fortress maintenance.
- Fleet construction and maintenance.
- Garrison and planetary defense.
- Recruit training and replacement.
- Equipment and relic transport.
- Expeditionary commitments.
- Treaty and tithe payments.
- Support supplied to allies.
- Campaign and emergency spending.

The current `income_training` and `income_fleet` buckets should become views over the new model,
not parallel authoritative values.

## 7. Turn resolution

A strategic economy tick should run once per turn in a fixed order.

1. Determine production available from controlled and accessible assets.
2. Apply modifiers for war, control state, logistics, and labor pressure.
3. Deduct recurring maintenance and treaty commitments.
4. Apply scheduled payments and delayed obligations.
5. Calculate reserves and shortages.
6. Update diplomatic leverage values and grievances caused by payment failure.
7. Emit a concise economic summary for affected actors.

Resources should not be consumed twice by legacy and new systems. The migration period requires a
single writer for each state. Existing UI should read projections from the new model.

## 8. Logistics

### Domain

Logistics should describe whether an actor can sustain force in a location. It should consider:

- Distance and open warp routes.
- Fleet capacity.
- Escort and route security.
- Supply factor at the destination.
- Blockades and active fronts.
- Whether the actor owns, occupies, or has access to the system.
- Local support or hostile environment.

### Supply factor

A strategic supply factor can range from 0 to 100.

- `100`: normal resupply and full operations.
- `70 to 99`: reduced efficiency and higher maintenance.
- `40 to 69`: severe constraints, limited reinforcements, and growing attrition.
- `1 to 39`: active starvation or isolation; most sustained operations fail.
- `0`: no meaningful support.

The exact formulas belong in balance tests. The contract is that supply is derived from explicit
state and can be inspected by debugging tools.

### Routes

The current map already stores warp lanes on stars and uses `determine_warp_join()` to test a
connection. The new model should reuse these routes rather than introduce a second map.

A route can be:

- `open`: usable normally.
- `disrupted`: slower or riskier.
- `contested`: availability depends on the active front.
- `closed`: unusable for normal strategic supply.

A closure should be an explicit strategic fact tied to a conflict or actor, not an automatic side
effect of another map value.

## 9. Blockades and sieges

A blockade has a scope:

- Planet.
- System.
- Route segment.
- Region or sector.

Recommended minimum scope for the first release is system or route segment.

Blockade effects:

- Reduce inbound production and trade.
- Increase maintenance cost for forces inside the scope.
- Reduce reinforcement capacity.
- Increase local supply shortages.
- Create a diplomatic incident if the actor was promised access or aid.
- Offer options to run a convoy, break the blockade, negotiate, ignore, or withdraw.

A blockade should not silently delete production. It should modify the supply and trade paths used
by the economy resolution.

## 10. Obligations

Obligations are first-class records because they connect economy, diplomacy, loyalty, and autonomy.

```gml
{
    obligation_id: "obligation_imperium_tithe_01",
    creditor_actor: "imperium",
    debtor_actor: "player",
    kind: "tithe",
    amount: 100,
    due_turn: 140,
    status: "due",
    recurring: true,
    priority: 20,
    legal_basis: "codex_astartes",
}
```

Obligation states:

- `scheduled`.
- `due`.
- `paid`.
- `partially_paid`.
- `deferred`.
- `disputed`.
- `repudiated`.
- `forgiven`.
- `expired`.

### Tithe

The Imperial tithe is the primary recurring obligation for an Imperial Chapter. It should be
visible as a due amount and a choice when payment is unaffordable or politically contested.

Possible responses:

- Pay in full.
- Pay partially and request deferral.
- Defer with a formal petition.
- Dispute the assessment.
- Repudiate the tithe.
- Pay through a proxy or third party.

The response should alter institutional loyalty, suspicion, legitimacy, and the Chapter Master's
personal position according to named causes.

### Tribute

Tribute may be owed to another Chapter, a government, a warlord, or an overlord. It is not
necessarily Imperial and may coexist with a disputed Imperial tithe.

### Treaty Payments

Support commitments, access rights, leases, reparations, and trade concessions may create economic
obligations. These can be violated without automatically causing war, but they should create trust
loss and possible retaliation.

## 11. Economic leverage and diplomacy records

The economy should not store debt or tribute as scalar relation dimensions. Economic commitments
are durable obligation records owned by the economy or diplomacy subsystem, with debtor,
creditor, amount, due date, terms, status, and breach consequences. Relations can reference those
records and expose their broad effect, but the obligation is the source of truth.

Economic leverage is also distinct from fear. Leverage is the target's executable ability to
impose a consequence, including capability, cost, vulnerability, evidence, legitimacy, and time.
An actor can fear a stronger actor without possessing enough power to coerce it.

## 12. Strategic reserves

An actor should maintain limited reserves for temporary shocks.

Reserves absorb a limited portion of:

- Unexpected losses.
- Emergency reinforcement.
- Repair after battle.
- Production interruption.
- Sudden obligation payment.

Reserves should not make an actor immune to war. A large reserve improves resilience and leverage;
it does not prevent supply failure or political consequences.

The player should see a category such as `Strategic Reserves: 4 months of normal upkeep`, not a
complete ledger.

## 13. Shortages

A shortage is an active, named condition rather than a negative number.

```gml
{
    shortage_id: "shortage_food_03",
    resource: "food",
    severity: 2,
    starts_turn: 142,
    expected_duration: 3,
    cause: "agri_world_besieged",
}
```

Shortage effects can include:

- Lower recruitment replacement.
- Higher dissatisfaction and internal cohesion loss.
- Lower institutional loyalty if the Imperial response is inadequate.
- Reduced ability to honor external commitments.
- Emergency requisition or diplomatic aid requests.
- Weaker siege and front performance.

Shortages should be rare, explainable, and recoverable. They are political events, not routine
background friction.

## 14. Diplomacy and economic leverage

Economy should provide bargaining options without exposing exact coefficients.

Potential leverage sources:

- Payment capacity.
- Ability to supply a besieged ally.
- Access to a forge world.
- Control of a trade route.
- Gene-seed reserves.
- Capacity to sponsor another Chapter's campaign.
- Willingness to pay an unusual political cost.
- Dependency on the target's technology, trade, or recognition.

Potential economic terms:

- Recurring tithe.
- Resource transfer.
- Industrial allocation.
- Fleet support.
- Supply guarantee.
- Trade concession.
- Access rights.
- Reparations.
- Debt forgiveness.
- Forged or confiscated assets.

The diplomacy system should evaluate value relative to the actor's needs, reserves, obligations, and
goals. It should not treat every requisition point as universally equal.

## 15. Relation to autonomy

Autonomous Chapters retain a greater share of local production, lose expected Imperial support, and
may become responsible for new obligations. This should emerge from policy data.

A simplified policy can include:

- `imperial_subject`: remits the configured tithe and receives expected institutional support.
- `autonomous_unrecognized`: retains more production but remains subject to scrutiny and sanctions.
- `autonomous_recognized`: retains a negotiated share and pays an agreed tribute or levy.
- `secessionist`: normally suspends Imperial tithe and faces sanctions, while other obligations may
  persist.

The first implementation does not need a separate economy for every legal status if the autonomy
policy selects multipliers and obligations explicitly.

## 16. Relation to loyalty

Economic events should use named causes.

Examples:

- `imperium_tithe_unpaid`.
- `imperium_tithe_paid_late`.
- `imperium_refused_reinforcement`.
- `chapter_muster_ignored`.
- `food_shortage_unaddressed`.
- `allied_world_relief_denied`.
- `promised_support_delivered`.
- `promised_support_withheld`.

These causes can alter institutional loyalty, personal loyalty, suspicion, trust, and cohesion.
The economy should not directly set a generic loyalty value without a policy layer.

## 17. NPC actor economy

NPC Chapters need an aggregate economy, not full planetary ledgers.

Per turn, an NPC can:

- Produce from controlled domains.
- Pay or defer obligations.
- Allocate output to home defense, fleet, expansion, and diplomacy.
- Seek trade or aid.
- Raid or blockade a weaker target.
- Withhold payment to gain leverage.
- Spend reserves to recover from a shortage.
- Shift production toward a current military objective.

A simple allocation policy can prioritize:

1. Survival and home defense.
2. Current conflict commitments.
3. Mandatory obligations.
4. Strategic reserve target.
5. Active goals and expansion.
6. Diplomatic gifts or bribes.

The policy should be inspectable through the same political-debug tooling as relation decisions.

## 18. Player-facing UX

The economy screen should show:

- Current net income per strategic turn.
- Major income sources in broad categories.
- Major upkeep categories.
- Current tithe and other due obligations.
- Reserve strength.
- Active shortages.
- Strategic warnings that can become diplomacy issues.

Suggested summary:

```text
Income: 84 requisition per month
Upkeep: 61
Tithe due in 4 months: 120
Strategic reserves: 6 months
Warning: one supply route is contested
```

The player should not need to manage route logistics manually for every fleet in the first release.
Player agency can be at the level of policy, priority, destination, and commitment.

## 19. Migration from current income

### Stage 1: Observation

- Keep current income calculation authoritative.
- Compute a parallel strategic economy estimate for diagnostics only.
- Compare totals across representative turns and identify divergence.

### Stage 2: Projection

- Replace each `income_*` display with a projection from the strategic model where possible.
- Keep existing bucket values for legacy costs and effects.
- Reconcile differences through explicit calibration rather than hidden corrections.

### Stage 3: Controlled replacement

- Move fleet upkeep, tithe, and trade into the new model.
- Keep other categories legacy until their sources are audited.
- Ensure `scr_income()` cannot also deduct migrated costs.

### Stage 4: Full model

- Retire redundant flat fields after migration tests confirm the approved differences and no
  double charging.
- Preserve any remaining field only if it still has a clear legacy consumer.

A save migration must not create money or erase obligations. Old save shapes are supported only
when their baseline values and tithe state have an unambiguous target representation. Otherwise
the save remains unsupported or receives a documented transformation; no obligation is invented
merely to make the migration appear complete.

## 20. Balance variables

Balance should be controlled through named data values, not constants scattered through code.

Examples:

- Base Chapter production.
- Output by world type.
- Fleet upkeep by ship class.
- Base tithe rate.
- Tithe deferral interest or penalty.
- Reserve target in months of upkeep.
- Shortage severity thresholds.
- Supply loss by route state.
- Shortage effect on recruitment and cohesion.
- AI reserve target.
- Diplomatic value weights per resource.

Balance tests should measure:

- Typical per-turn surplus by Chapter stage.
- Cost of a standard fleet and expedition.
- Cost of supporting an ally.
- Recovery time from a serious loss.
- How long a Chapter can resist a tithe dispute.
- Whether autonomy is economically viable without being dominant.

## 21. Acceptance criteria

- Production, upkeep, obligations, reserves, and shortages have distinct authoritative state.
- An unpaid tithe creates a persistent obligation and a named diplomatic grievance.
- Paying, deferring, disputing, and repudiating a tithe produce different persistent outcomes.
- A blockade reduces production or supply through an explicit route rule.
- A front can exhaust an actor's logistics capacity.
- A treaty commitment reserves or incurs the configured resources.
- Diplomatic proposals can value different resources differently depending on actor needs.
- NPC Chapters allocate production among defense, commitments, reserves, and goals.
- The player sees a concise monthly summary and can identify why net income changed.
- Existing requisition spending, training costs, and trade remain operational.
- The same economy state and turn order produce the same result after reload.
- Migration does not grant or remove resources silently.

## 22. Open questions

- Should requisition remain a single currency for the player, or should NPC actors use several
  abstract resources that cannot be spent directly?
- Should the player-facing economy summary use calendar months, strategic turns, or both?
- Should the Imperial tithe be a percentage of production, a fixed assessment, or a negotiated sum?
- How visible should route and supply simulation be before the player commits a fleet?
- Are bribes and gifts normal diplomatic terms, corruption consequences, or both by context?
- Should production be affected by population and workforce simulation, or only by world type and
  control state?
- How much of NPC economic allocation should the player inspect versus experience through outcomes?
- Should a bankrupt actor default, surrender territory, lose legitimacy, or become militarily helpless?

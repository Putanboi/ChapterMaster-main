# Economy and Logistics Review

Status: `PROPOSED`
Perspective: strategic economy, logistics, obligations, war economy, and playable clarity.
Evidence: current repository plus the systems, diplomacy, and NPC Chapter reviews.

## 1. Executive assessment

Chapter Master's economy currently works as a simple strategic income calculator. It is not yet an
economic simulation, but it already contains the right extension points for one.

`scr_income()` computes flat weekly buckets for base income, home holdings, nearby forges,
agriculture, specialist training, fleet maintenance, trade, and planetary tribute. The controller
adds those buckets into a single `income` value. `requisition` is the principal spendable currency.
Trade converts faction opinion and item values into an accepted shipment, and the shipment arrives
later through a fleet.

The original proposal is correct that Badab-like politics requires tithe, supply, trade, and
economic pressure. It underestimates the migration problem, however. `eFACTION` ownership currently
drives both income and trade. An NPC Chapter cannot retain or dispute a tithe until it has
actor-backed territory and a separate obligation. Economic work must follow actor identity and
diplomacy rather than precede them.

The recommended approach is a flow model with strategic categories, not a detailed commodity
simulation. The player should understand why income or supply changed without managing a
spreadsheet.

## 2. Current repository evidence

| Area | Evidence | Design consequence |
| --- | --- | --- |
| Income | `scripts/scr_income/scr_income.gml` computes `income_base`, `income_home`, `income_forge`, `income_agri`, `income_training`, `income_fleet`, `income_trade`, and `income_tribute` | Preserve the categories as UX projections, but make a new flow model authoritative after migration. |
| Income aggregation | `obj_controller/Step_0.gml` adds all buckets into `income` | Only one writer should calculate net income. |
| Spendable currency | `obj_controller.requisition` is used across recruitment, fleet repair, upgrades, events, and trade | Requisition remains the player's flexible currency. |
| Ownership dependency | Forge and agricultural income depends on `p_owner[eFACTION]`; tribute depends on planet disposition and owner | Actor-backed ownership must be established before autonomous Chapters can have distinct economies. |
| Fleet upkeep | Each `obj_p_fleet` subtracts capital ships, half a frigate, and one tenth of an escort; fleet-based Chapters receive half upkeep | Migrate this into fleet maintenance calculated by ship class and posture, with legacy values as calibration. |
| Training cost | Specialist training subtracts global cost arrays | Keep as direct player costs initially; represent aggregate NPC training through upkeep. |
| Trade | `scripts/scr_trade/scr_trade.gml` values fixed items by faction, uses disposition gates, and creates a delayed shipment | Trade should become a term or market action, but the existing shipment flow can remain. |
| Trade arrival | `scripts/scr_trade_dep/scr_trade_dep.gml` grants requisition, items, vehicles, and mercenary cargo when the fleet arrives | A committed trade can use this delivery path initially. |
| Routes | Stars store `warp_lanes`; `determine_warp_join()` checks route grade | Reuse routes for logistics. Add explicit route state instead of a second map graph. |
| Distance | Income uses screen distance and warp connection | Replace raw distance with route distance and strategic accessibility. |
| Planets | `obj_star` stores world types, owners, population, defenses, and features | These can seed aggregate production and defense values. |
| Quests and audiences | Diplomacy can transfer requisition, gene-seed, equipment, and information directly | New obligations should own scheduled future transfers. |
| Tooltip | `scr_ui_tooltip.gml` explains each current income bucket | This is a good migration surface for the new summary. |

## 3. Core critique of the original proposal

The proposal names tithe, logistics, and blockades but does not specify:

- Which system owns production.
- How tithe is assessed.
- Whether an unpaid tithe is a resource debt, political grievance, or both.
- How logistics differs from map distance.
- What happens when an actor cannot pay.
- How blockade scope works.
- How the player understands the simulation.
- How current income calculations are migrated without double deductions.
- Whether resource categories are spendable directly or only strategic abstractions.

Those omissions should be resolved before economy code is written.

## 4. Strategic resource model

The first model should use a small set of resources with explicit purpose.

| Resource | Meaning | Player migration |
| --- | --- | --- |
| `requisition` | Flexible funds. | Existing `obj_controller.requisition`. |
| `industrial_output` | Capacity for equipment, fortification, and fleet construction. | Derived from forge, hive, and industrial domains. |
| `food_output` | Population support and replacement capacity. | Derived from agriculture and hive production. |
| `strategic_stock` | Material reserves for shocks and expeditionary supply. | New aggregate reserve. |
| `gene_seed` | Strategic replacement resource. | Existing value. |
| `fleet_capacity` | Sustainable deployment and maintenance capacity. | Derived from fleet and logistical assets. |
| `logistics_capacity` | Capacity to project and sustain forces. | Derived from routes, fleet strength, and infrastructure. |
| `tithe_capacity` | Maximum remittance that preserves internal support. | Derived from production, legitimacy, and obligations. |

These categories are strategic. The first release should not simulate ore, fuel, food, ammunition, and
parts as separate inventory.

## 5. Actor economy record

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
    obligation_ids: [],
    shortage_ids: [],
}
```

The player actor should project this state to the current controller values. NPC Chapters can use
the same model at aggregate scale.

## 6. Production

Production can be derived from:

- Controlled worlds and their types.
- Population and workforce pressure.
- Industrial capacity.
- Fleet presence and protection.
- Logistics accessibility.
- Control state, blockade, and siege.
- Actor legal and autonomy policy.
- Recent damage and recovery.

Potential outputs:

- Requisition.
- Industrial output.
- Food output.
- Strategic stock.
- Gene-seed production.
- Trade capacity.
- Tribute or tithe base.

Production should be calculated once per turn from authoritative state. Legacy `scr_income()`
must not continue to calculate the same categories in parallel after a category is migrated.

## 7. Upkeep

Upkeep categories:

- Chapter and fortress maintenance.
- Fleet construction and maintenance.
- Garrison and planetary defense.
- Recruit training and replacement.
- Expeditionary commitments.
- Treaty and tithe obligations.
- Support supplied to allies.
- Campaign emergency spending.

The current `income_training` and `income_fleet` buckets should become views over the new model
after migration, not parallel authoritative values.

## 8. Turn resolution

Recommended order:

1. Calculate production from controlled and accessible assets.
2. Apply war, control, logistics, and workforce modifiers.
3. Deduct recurring maintenance and treaty commitments.
4. Apply scheduled payments and delayed obligations.
5. Calculate reserves and shortages.
6. Update diplomatic leverage and payment-failure grievances.
7. Produce a concise economic summary.

The player-facing net income should remain recognizable. The first release should not expose every
calculation in the main screen.

## 9. Logistics

Logistics should determine whether an actor can sustain force in a location.

Inputs:

- Route connectivity and grade.
- Strategic route distance.
- Fleet capacity.
- Escort and route security.
- Supply factor at destination.
- Blockades and active fronts.
- Ownership, occupation, or access rights.
- Local support or hostile environment.

### Supply factor

A 0 to 100 factor is sufficient for the first release.

- 100: full operations.
- 70 to 99: reduced efficiency.
- 40 to 69: severe constraints and growing attrition.
- 1 to 39: active isolation.
- 0: no meaningful support.

The exact formulas belong in balance fixtures, not prose.

### Route state

Add explicit strategic state to existing routes:

- Open.
- Disrupted.
- Contested.
- Closed.

Route state should be tied to conflict or actor facts. A closed route should not be inferred from an
unrelated map condition.

## 10. Blockades

A blockade needs a scope:

- Planet.
- System.
- Route segment.
- Region.

The first release should support system and route-segment scopes.

Effects:

- Reduce inbound production and trade.
- Increase maintenance for forces inside scope.
- Reduce reinforcement capacity.
- Cause shortages.
- Create a diplomatic incident if access or aid was promised.
- Offer convoy, breakout, negotiation, withdrawal, or ignore options.

A blockade should modify supply and trade paths rather than silently delete production.

## 11. Obligations

Obligations are first-class records and the main bridge between economy and diplomacy.

```gml
{
    obligation_id: "obligation_imperium_tithe_01",
    creditor_actor: "imperium_sector_command",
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

States:

- Scheduled.
- Due.
- Paid.
- Partially paid.
- Deferred.
- Disputed.
- Repudiated.
- Forgiven.
- Expired.

Debt and obligations are not numbers on a relation. They need their own IDs, terms, deadlines,
partial fulfillment, and consequences.

## 12. Tithe

The Imperial tithe is the key recurring obligation for an Imperial Chapter.

At assessment, the actor should know:

- Assessment base.
- Amount or rate.
- Due turn.
- Cost of full payment in reserves and internal support.
- Consequences of payment, deferral, dispute, or repudiation.

The player should be able to:

- Pay in full.
- Partially pay and request deferral.
- Formally defer.
- Dispute the assessment.
- Repudiate the tithe.
- Pay through a proxy or third party.

Responses should alter named loyalty, suspicion, legitimacy, cohesion, and obligation state.

### NPC tithe behavior

An NPC Chapter can:

- Pay.
- Defer to preserve reserves.
- Dispute when legitimacy is high.
- Repudiate when autonomy support and legitimacy permit.
- Use tithe as diplomatic leverage.
- Offer a negotiated settlement.

These choices should follow the actor's goals and reserves.

## 13. Reserves

Reserves absorb limited shocks:

- Unexpected losses.
- Emergency reinforcement.
- Battle repair.
- Production interruption.
- Sudden obligation payment.

Reserves should improve resilience and bargaining power, not make an actor immune to war. The player
should see `several months of normal upkeep`, not a ledger.

## 14. Shortages

A shortage is an active named condition.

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

Effects can include:

- Lower replacement recruitment.
- Lower cohesion.
- Lower institutional loyalty after an inadequate response.
- Inability to honor commitments.
- Emergency requests for aid.
- Weaker front and siege performance.

Shortages should be rare, explainable, and recoverable. They are political events, not routine
background friction.

## 15. Diplomacy and economic leverage

Useful leverage sources:

- Payment capacity.
- Ability to supply a besieged ally.
- Access to a forge world.
- Control of a trade route.
- Gene-seed reserves.
- Capacity to sponsor another Chapter.
- Willingness to pay an unusual political cost.
- Dependency on target technology, trade, or recognition.

Economic terms:

- Recurring tithe.
- Resource transfer.
- Industrial allocation.
- Fleet support.
- Supply guarantee.
- Trade concession.
- Access rights.
- Reparations.
- Debt forgiveness.
- Forfeiture or confiscation.

Value must be relative to the actor's needs, reserves, obligations, and goals. Every unit of
requisition should not have identical political value everywhere.

## 16. Autonomy and economy

Autonomy policy should determine retained production, Imperial support, and new obligations.

| Status | Typical economic policy |
| --- | --- |
| Imperial subject | Remits tithe and receives expected institutional support. |
| Autonomous, unrecognized | Retains more output, remains subject to scrutiny and sanctions. |
| Autonomous, recognized | Retains negotiated share and pays agreed tribute or levy. |
| Secessionist | Normally suspends Imperial tithe and faces sanctions. |

A single autonomous slider is insufficient. The status selects explicit policy.

## 17. Loyalty and economic causes

The economy should not directly set a generic loyalty value. It should apply named causes:

- Imperial tithe unpaid.
- Imperial tithe paid late.
- Imperial reinforcement request refused.
- Chapter muster ignored.
- Food shortage unaddressed.
- Relief denied to an allied world.
- Promised support delivered.
- Promised support withheld.
- Resource shipment delayed.

Each cause maps through a policy to institutional loyalty, personal loyalty, suspicion, trust, and
cohesion.

## 18. NPC allocation policy

An NPC should allocate output in this order:

1. Survival and home defense.
2. Current conflict commitments.
3. Mandatory obligations.
4. Strategic reserve target.
5. Active goals and expansion.
6. Diplomatic gifts or bribes.

The policy should be inspectable through the political debugger.

## 19. Player-facing UX

The economy screen should show:

- Net monthly income.
- Major income sources in broad categories.
- Major upkeep categories.
- Current tithe and due obligations.
- Reserve strength.
- Active shortages.
- Strategic warnings that can become diplomatic issues.

Suggested summary:

```text
Income: 84 requisition per month
Upkeep: 61
Tithe due in 4 months: 120
Strategic reserves: 6 months
Warning: one supply route is contested
```

The player should choose strategic priorities, not manage every route and shipment manually.

## 20. Migration strategy

### Stage 1: Observation

- Keep current income authoritative.
- Compute a parallel strategic estimate for diagnostics.
- Compare totals across representative turns.

### Stage 2: Projection

- Replace display buckets with strategic projections where possible.
- Retain legacy cost values for direct player actions.
- Reconcile differences through explicit calibration.

### Stage 3: Controlled replacement

- Move fleet upkeep, tithe, and trade into the new model.
- Keep other categories legacy until audited.
- Prevent `scr_income()` from deducting migrated costs again.

### Stage 4: Full model

- Retire redundant flat fields after parity tests.
- Preserve a field only if a clear legacy consumer remains.

Old saves receive explicit baseline values and an initial obligation set derived from their existing
tithe state. Migration must not create or erase wealth silently.

## 21. Balance and scale

Balance variables should be named data:

- Base production.
- Output by world type.
- Fleet upkeep by class.
- Tithe rate and assessment.
- Deferral penalty.
- Reserve target.
- Shortage thresholds.
- Route supply loss.
- AI allocation priorities.
- Diplomatic value weights.

Fixtures should measure:

- Typical weekly surplus by Chapter stage.
- Cost of standard fleets and expeditions.
- Cost of supporting an ally.
- Recovery from serious loss.
- How long a Chapter can resist a tithe dispute.
- Whether autonomy is viable without dominating.

## 22. Acceptance criteria

- Production, upkeep, obligations, reserves, and shortages have distinct authoritative state.
- An unpaid tithe creates a persistent obligation and named grievance.
- Paying, deferring, disputing, and repudiating produce different durable outcomes.
- A blockade reduces production or supply through an explicit route rule.
- A front can exhaust an actor's logistics capacity.
- A treaty commitment reserves or incurs the configured resources.
- Diplomatic proposals value resources differently according to actor needs.
- NPC Chapters allocate production among defense, commitments, reserves, and goals.
- The player sees a concise monthly summary and the cause of changes.
- Existing requisition spending, training costs, and trade remain operational.
- The same economy state and turn order produce the same result after reload.
- Migration does not grant or remove resources silently.

## 23. Deferred scope

- Full commodity markets.
- Worker and population micro-simulation.
- Per-ship cargo ledgers for every NPC fleet.
- Full insurance, credit, and market pricing.
- A visual logistics network editor.
- Real-time route simulation.
- Detailed planetary budgets for every world.

## 24. Final recommendation

`RECOMMENDED`: replace the flat income calculation with a strategic flow model only after actor
ownership, diplomacy, and persistent obligations exist.

`RECOMMENDED`: retain requisition and the current spending loop. Add aggregate production,
maintenance, reserves, logistics, and shortages around it.

`RECOMMENDED`: make the Imperial tithe a first-class obligation with explicit choices and
consequences. It is the strongest bridge between diplomacy, loyalty, autonomy, and economy.

`DEFERRED`: detailed commodity and population simulation until the strategic categories are
playable and legible.

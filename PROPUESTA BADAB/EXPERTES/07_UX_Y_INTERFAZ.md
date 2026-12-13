# UX and Interface Design Review

Status: `PROPOSED`
Perspective: strategic information architecture, negotiation screens, decisions, map readability, and player comprehension.
Evidence: current repository plus the systems, diplomacy, NPC Chapter, economy, narrative, and technical reviews.

## 1. Executive assessment

Chapter Master already has a strong strategic map, a reusable dialogue screen, a turn-end alert
strip, tooltips, an event log, and several popup patterns. The political layer does not need a
new visual language from scratch. It does need a new information hierarchy.

The current interface compresses diplomacy into one `eFACTION` interlocutor and one disposition
value. It compresses Chapter loyalty into one number, economy into one income tooltip, and
political history into a flat event log. Those representations are sufficient for faction-level
diplomacy but cannot expose actor identity, commitments, deadlines, conflicting evidence, or
off-screen consequences.

The central recommendation is:

1. Keep the map as the strategic home screen.
2. Add a compact political overview that surfaces deadlines, obligations, crises, and changes.
3. Make the actor dossier the main inspection surface.
4. Rebuild diplomacy as a term-oriented negotiation screen, not as a branch of dialogue buttons.
5. Keep prose in dialogue, but move rules and consequences into side panels and summaries.
6. Separate what happened, what is claimed, and what the player knows.
7. Show consequences before commitment, then show a durable aftermath.
8. Make every important political action reversible only when the fiction allows it.
9. Migrate existing screens incrementally through read-only projections and compatibility adapters.
10. Do not add every proposed value to the main HUD.

## 2. Current repository evidence

| Area | Evidence | Design consequence |
| --- | --- | --- |
| Main map | The strategic screen combines the map with resource counters, turn information, and object interaction | Political state needs a map-adjacent overview, not a replacement for the map. |
| Diplomacy screen | `scr_ui_diplomacy.gml` creates fixed Trade, Demand, Discuss, Alliance, Denounce, Praise, and Declare War buttons | The new actor negotiation needs its own screen. Reusing the fixed buttons as the whole model would preserve the current limitations. |
| Dialogue choices | `add_diplomacy_option()` stores text and a callback or goto in `obj_controller.diplo_option` | Choices can adapt to a persistent proposal, but the callback model should not remain the authoritative negotiation state. |
| Dialogue rule ownership | `scr_dialogue.gml` changes relations, war state, gifts, corruption, battles, and logs directly | The new UI must submit commands to domain services and then render the result. |
| Relations | `disposition[]` is projected into friendly, neutral, or hostile bands | The player needs a multidimensional relation summary with confidence and recent causes. |
| Loyalty | `scr_ui_tooltip.gml` lists generic loyalty causes from `loyal[]` and `loyal_num[]` | Legacy causes can remain temporarily. New loyalty must show named causes and separate dimensions. |
| Economy | The requisition tooltip lists flat income categories | Replace the categories incrementally with production, upkeep, reserves, obligations, and shortage projections. |
| Chronicle | `obj_event_log` shows turn, date, colored text, and an optional star link | Add actor, crisis, category, certainty, and consequence links while preserving the chronological log. |
| Notifications | `obj_turn_end` renders a list of alerts at the start of the turn | Alerts should prioritize deadlines and meaningful changes, then link to a source panel. |
| Popups | `obj_popup_dialogue` implements a small question, text input, Cancel, and Accept | The pattern can inform simple confirmations, but major decisions need richer context. |
| Buttons | `UnitButtonObject` and `ShutterButton` support tooltips and custom styles | Reusable components should be extended rather than replaced. |
| Screen layout | Current drawing code uses fixed coordinates for a 1600 by 900 strategic interface | Political screens should follow the existing resolution target and scale coherently, but avoid placing critical state in fixed tooltip-only text. |
| Localization | The project uses `localize()` in newer UI code, while much older text is hard-coded | New political UI must use localization keys from the first implementation. |

## 3. UX goals

The political interface should help the player answer five questions:

1. What changed since the last turn?
2. Which commitments and deadlines require attention?
3. Which actors want what, and what do they believe?
4. What can I do now, what will it cost, and what happens if I wait?
5. Who will remember the decision, and what follows from it?

The interface should not require the player to understand the internal simulation. It should expose
enough cause, evidence, and consequence to make a strategic decision without turning the game into
a spreadsheet.

### Design principles

- Strategic before numerical.
- Cause before score.
- Deadline before surprise.
- Known, suspected, and rumored before omniscient truth.
- Choices expressed as actions, not moral labels.
- Durable consequences shown before commitment.
- Progressive disclosure for detail.
- One authoritative state, multiple consistent projections.
- Stable terminology across map, dossier, negotiation, decisions, and chronicle.

## 4. Information architecture

The first release needs six connected surfaces.

### A. Strategic overview

The existing map remains the home screen. Add a compact political panel that can be opened from
the HUD and shows:

- Active crises.
- Decisions due this turn.
- Obligations due or overdue.
- Active negotiations.
- Relevant actors and their current posture.
- New consequences since the last turn.
- One-click navigation to each subject.

This panel answers "what needs attention" without replacing the map.

### B. Actor dossier

The dossier is the inspection surface for one political actor. It should be reachable from the
map, diplomacy, decision, chronicle, or crisis view.

### C. Negotiation

The negotiation screen presents an active proposal and its terms. It is not merely a dialogue
screen with more buttons.

### D. Decision queue

The decision queue contains timed or triggered strategic choices. Each entry links to its
evidence, relevant actors, and available preparation actions.

### E. Crisis view

The crisis view groups a conflict, campaign, or political dispute as a persistent subject. It
shows participants, fronts, deadlines, commitments, claims, and the chronicle.

### F. Chronicle

The existing event log remains chronological. New views filter it by actor, crisis, category,
certainty, and consequence.

All six surfaces read from the same query service. A UI screen must never derive a second
political truth from legacy fields.

## 5. Strategic overview panel

The panel should not display every relation or objective. It should prioritize exceptions.

### Suggested sections

```text
REQUIRES ATTENTION
- Tribute due in 2 months: 120 requisition
- Iron Wolves ultimatum: 3 months
- Fleet withdrawing from Caphis Front

ACTIVE CRISES
- Caphis Succession Dispute: mediation possible
- Imperial Levy: tithe assessment contested

YOUR POSITION
- 2 allies, 1 neutral patron, 2 hostile actors
- Recognition: disputed by the High Council
```

### Priority rules

Priority should be computed from concrete deadlines and consequences:

- Overdue mandatory obligation.
- Expiring decision deadline.
- Negotiation with a short response window.
- Actor entering a war or secession threshold.
- Payment or support failure that affects an allied front.
- Large trust, legitimacy, or cohesion change.
- New information that changes an active proposal.

The panel must not create urgency from hidden random events or ambiguous scoring.

## 6. Actor dossier

The dossier should use a stable header and tabbed or sectioned body.

### Header

- Display name and type.
- Stable actor identifier available in the inspector.
- Legal status by relevant authority.
- Chapter progenitor, leader, and homeworld when applicable.
- Current practical alignment.
- Whether the actor is known, suspected, rumored, or unknown to the player.
- Current relation summary toward the player.

The header should distinguish the actor's public identity from the player's knowledge. A rumored
actor may have a display label such as "Unconfirmed Imperial detachment" until identified.

### Situation section

- Current goal and priority.
- Main grievance or pressure.
- Active obligations and commitments.
- Relevant conflicts and fronts.
- Internal support and cohesion for NPC Chapters.
- Leadership and successor status.
- Capability and logistics summary at a strategic level.

### Relations section

Relations are directed. The dossier should show "How they regard you" and "How you regard them"
separately.

Recommended dimensions:

- Opinion.
- Trust.
- Respect.
- Fear.
- Affinity.
- Hostility.
- Tension.
- Confidence in the assessment.

A compact bar can show each known dimension. Hover or focus should reveal:

- Recent causes.
- Confidence and source.
- Whether the value is observed or inferred.
- Whether the actor may be misrepresenting its posture.

An exact number without context is false precision. The first release can show bands and recent
change rather than raw values.

### Legal and recognition section

Legal status is authority-scoped. The dossier should show a small table:

| Authority | Status | Scope | Since | Recognized by player |
| --- | --- | --- | --- | --- |

The player should see when two authorities disagree. A Chapter can be formally Imperial in one
jurisdiction and disputed in another.

### Goals and grievances section

Each goal or grievance should expose:

- Stable type.
- Target.
- Public or private status.
- Urgency.
- Progress.
- Deadline.
- Known evidence.
- Relationship to the player's actions.

The screen should not reveal a hidden probability. It should explain the causes that make the
actor act.

### Obligations section

Each obligation should show:

- Creditor and debtor.
- Type.
- Amount or resource.
- Due turn.
- Status.
- Legal or political basis.
- Consequences of payment, deferral, dispute, or repudiation.
- Whether the player is bound, creditor, debtor, witness, or merely informed.

## 7. Negotiation screen

### Purpose

The negotiation screen replaces the assumption that diplomacy is a menu of fixed actions. It
presents a persistent exchange with an actor.

### Layout

A three-part layout works well at the current 1600 by 900 target:

```text
[ Actor and mandate summary ] [ Proposal and terms ]
[ Known evidence and leverage ] [ Stakes and history ]
```

The actor panel can be collapsed to preserve the dialogue portrait.

### Session header

Show:

- Counterparty and delegate.
- Delegate's mandate.
- Negotiation location and turn.
- Urgency or deadline.
- Whether the negotiation is private.
- Whether the player can leave and continue later.
- Whether the counterparty has authority to accept every visible term.

### Term presentation

Each term should appear as a row:

| Term | Direction | Value | Basis | Cost | Confidence |
| --- | --- | --- | --- | --- | --- |
| Deliver 100 requisition | You to Imperial command | 100 | Recurring tithe | 2 months of reserves | Confirmed |
| Gain recognition | Imperial command to Iron Wolves | Charter | Negotiated | None | Confirmed |
| Protect the domain | Both | Common defense | Future agreement | Fleet reserve | Tentative |

The player should understand direction. A term that gives something and a term that costs
something must not look identical.

### Leverage

Leverage should be shown as capabilities and concerns, not as a magic persuasion score.

Examples:

- You control the only intact route to their homeworld.
- Their tribute assessment is legally disputed.
- Their garrison is exhausted.
- You possess evidence their governor does not want published.
- They trust your envoy but distrust your Chapter Master.

The UI should distinguish:

- Verified capability.
- Suspected capability.
- The player's reputation for using force.
- The target's fear.
- The target's respect.
- Whether the target believes the player can execute the threat.

Fear without credible capability should not be presented as leverage.

### Proposal and counteroffer

A proposal should remain visible as an immutable round. A counteroffer should reference the
parent round and show what changed.

Suggested controls:

- Accept.
- Reject.
- Counter.
- Request clarification.
- Request evidence.
- Ask for time.
- Offer an alternative term.
- Leave without committing.

Each counter should replace or add only one term in the first release. This keeps evaluation and
persistence understandable.

### Consequence preview

Before accepting, show:

- Immediate resource effect.
- New or changed obligations.
- Relation changes by dimension and cause.
- Legitimacy, recognition, or legal effect.
- Internal support effect, if known.
- Known risk to allies or fronts.
- Whether the term is binding, conditional, or revocable.
- Deadline and expiration behavior.
- Terms the player cannot yet evaluate because of missing knowledge.

The preview should say "known consequences" and "possible consequences" separately. It must not
reveal hidden simulation values.

### Negotiation history

The session should retain a concise history:

- Round.
- Actor making the offer.
- Terms.
- Response.
- Reason given.
- Known leverage change.
- Deadline changes.

The full immutable proposal history belongs to the political chronicle and inspector.

## 8. Major decision screen

The decision queue and decision detail are separate. The queue shows when, why, and urgency. The
detail shows evidence and choices.

### Decision header

- Title and type.
- Actor or authority issuing it.
- Deadline and turn.
- Consequence of default or delay.
- Current conflict or crisis.
- What the player knows and what is uncertain.
- Whether the player can prepare, investigate, delegate, negotiate, or delay.

### Evidence panel

Evidence should be divided into:

- Confirmed.
- Credible report.
- Rumor.
- Claim by an interested party.
- Contradictory evidence.
- Missing evidence and how it might be obtained.

This prevents the interface from presenting one interested party's narrative as neutral fact.

### Options

Each option should show:

- Strategic action label.
- Immediate cost.
- Commitment created.
- Deadline and reversibility.
- Known consequences.
- Main risks.
- Parties likely to support, oppose, or react.
- How the choice differs from adjacent options.

The interface should avoid labels such as "good", "evil", "honorable", or "cynical". It can
describe means, ends, and likely constituencies.

Example:

```text
Option A: Recognize the provisional charter
Cost: 0 requisition
Creates: legal obligation to consult the petitioner
Known effect: their legitimacy rises; Imperial command loses face
Risk: other Chapters may demand similar recognition
Reversible: difficult, but a later settlement remains possible
```

### Consequence review

After a choice, show a result panel:

- What changed.
- Who knows it.
- Who did not.
- Immediate effects.
- New obligations or deadlines.
- Political interpretations by relevant actors.
- Links to the affected actors, crisis, and chronicle entries.

The result panel should not claim that history will unfold in one way. It should report state and
known responses.

## 9. Crisis view

A crisis groups related political state without becoming a separate simulation. It can reference
an existing conflict, campaign, negotiation cluster, succession dispute, or contested domain.

### Crisis header

- Name.
- Type.
- Start turn.
- Current phase.
- Participants and alignments.
- Legal and legitimacy context.
- Player alignment.
- Primary objective.
- End conditions.
- Current turn deadline.

### Body

- Current fronts.
- Negotiations and proposals.
- Decisions.
- Obligations and disputes.
- Claimed and confirmed territory.
- Actor goals.
- Chronicle filtered to the crisis.
- Post-crisis commitments.

The crisis view is the main answer to "why is this happening" and "what can still change it".

## 10. Map integration

The map should make actor-backed control visible without becoming a strategy overlay.

### Minimum persistent change

When an actor has a different faction projection from the legacy owner:

- Use the actor's color or emblem on the relevant star or planet.
- Show actor ownership in the star tooltip.
- Preserve the legacy `eFACTION` projection for tactical interactions.

### Optional crisis overlay

A toggle can show:

- Fronts.
- Contested systems.
- Actor-controlled domains.
- Blockaded routes.
- Negotiation deadlines.
- Active commitments by location.

The overlay should default off unless a crisis is active. It must remain legible on the current
pixel-art map.

### Location tooltip

The star tooltip should distinguish:

- Strategic owner.
- Tactical controller.
- Occupant.
- Control state.
- Front state.
- Supply status.
- Known legal claim.
- Whether actor details are hidden from the player.

This is more useful than displaying several numeric ownership fields without context.

## 11. Economy interface

The current requisition tooltip should migrate gradually.

### Main HUD

Keep:

- Current requisition.
- Net monthly income.
- Upkeep.
- Next major obligation, if it falls within the player's planning horizon.

Do not add all resources to the permanent HUD.

### Economy detail

- Production by broad source.
- Upkeep by broad category.
- Reserves.
- Tithe and other obligations.
- Active shortages.
- Supply route warnings.
- Major changes since the last turn.

Example:

```text
MONTHLY RESULT
Income: 84 requisition
Upkeep: 61
Net: +23

OBLIGATIONS
Imperial tithe due in 2 months: 120
Support to Deathwatch: 30 per month

RESERVES
Approximately 6 months of normal upkeep

WARNINGS
The supply route to Caphis is contested.
```

The interface should report causes and consequences without exposing the full formula. A detailed
inspector may expose policy and balance data during development.

## 12. Internal politics interface

NPC Chapter support and cohesion need an aggregate interface, not company-level management.

### Chapter status

- Loyalists, reformists, separatists, and uncommitted support.
- Cohesion band.
- Leadership legitimacy.
- Dominant grievance.
- Whether internal divisions are public, suspected, or known.
- Current legal and practical status.

### Interpretation

The interface should avoid saying "the Chapter will rebel in four turns". It should say why the
Chapter is unstable and which events could change that.

For the player's own Chapter, the legacy loyalty tooltip remains during migration. The new
interface should not split the existing value until its causes have been audited.

## 13. Chronicle and rumor interface

The current event log should remain a chronological log. New records can contain:

- Text.
- Turn and date.
- Category.
- Subject actors.
- Location.
- Crisis or conflict.
- Certainty.
- Cause.
- Consequence references.

### Categories

- Diplomacy.
- Decision.
- Obligation.
- Economy.
- Territory.
- Front.
- Chapter internal affairs.
- Intelligence.
- Rumor.
- Imperial response.
- Player action.

### Filters

Suggested filters:

- Actor.
- Crisis.
- Category.
- Confirmed only.
- Rumors only.
- My decisions.
- Consequences to my Chapter.
- Last N turns.

### Rumor display

A rumor entry should visibly differ from a confirmed fact without making it unreadable. It
should show source, age, confidence, and whether it has been refuted.

A rumor should never be presented in the confirmed timeline as though it occurred.

## 14. Notifications

The turn-end alert strip should use a small set of priorities.

### Critical

- Mandatory obligation overdue.
- Decision deadline reached.
- War declaration.
- Chapter destroyed or succession crisis.
- Player treaty violated.

### Important

- Negotiation response.
- Offer expires soon.
- Front changes control.
- Major relation or legitimacy change.
- Shortage begins.

### Informational

- New rumor.
- Minor relation movement.
- Routine progress.
- Background actor action.

Every critical or important alert should have a source, date, and one click to its context.
Repeated background changes should be grouped. If five actors defaulted on similar obligations,
one grouped alert can link to five records.

## 15. Terminology and tone

The interface should use institutional language, not modern corporate or fantasy-game language.

### Recommended terms

- Chapter.
- Chapter Master.
- Command.
- Governor.
- Recognized.
- Disputed.
- Charter.
- Tithe.
- Levy.
- Requisition.
- Front.
- Mandate.
- Obligation.
- Accord.
- Reconciliation.
- Excommunication.

### Terms to avoid

- Faction affection.
- Diplomacy points.
- Good guy or bad guy.
- Secession meter.
- Autonomy slider.
- Random war.
- Peace button, unless referring literally to a standing order.

The interface should acknowledge uncertainty without becoming evasive. Use "not confirmed",
"disputed", "known to the player", and "reported by" rather than vague phrases.

## 16. Input, accessibility, and readability

The current interface targets mouse and keyboard on a desktop strategy layout. The first political
release should preserve that target.

### Requirements

- Full keyboard navigation for dialogs, decision lists, negotiation terms, and the decision queue.
- Visible focus state.
- Tooltips must also be available through focus and selection, not hover alone.
- Text must not rely on color alone.
- Critical and important states need a text label or icon as well as color.
- Scrollable lists must support keyboard scrolling.
- The crisis and negotiation screens must work at the current 1600 by 900 design resolution.
- Longer names and localized strings must have defined truncation and wrapping behavior.
- No important information may exist only in a color, icon, or exact hidden number.

The pixel-art visual identity should remain. New political UI can use the existing gray, green, red,
and purple palette, but should improve spacing and hierarchy rather than imitate a separate
modern dashboard.

## 17. Localization

All new political UI should use localization keys from creation. IDs must not depend on display
names.

Content should separate:

- Stable UI labels.
- Actor display names.
- Actor titles.
- Fact text.
- Claim text.
- Rumor text.
- Event categories.
- Cause names and explanations.

Grammar and number handling must tolerate actor titles, plural organizations, and gendered
references where the fiction requires them. The first release should avoid concatenating raw
sentences from persistent IDs.

## 18. Command model

The UI must submit explicit commands instead of mutating political state directly.

Examples:

```gml
accept_proposal(proposal_id)
reject_proposal(proposal_id, reason_id)
submit_counteroffer(proposal_id, terms)
resolve_decision(decision_id, option_id)
withdraw_from_negotiation(negotiation_id)
```

Each command should:

- Validate that the player has authority and knowledge required.
- Return a result containing new state or a failure.
- Generate durable effects through domain services.
- Produce chronicle entries.
- Be idempotent where appropriate.
- Be safe to retry after a save or UI interruption.

The current `scr_dialogue.gml` pattern of assigning disposition, war state, resources, and battle
state in the same branch should not be copied into the new negotiation screen.

## 19. Migration strategy

### Stage 1: Read-only projections

- Add actor dossier behind a debug or limited prototype entry.
- Project legacy `disposition[]` as opinion with low confidence.
- Project legacy loyalty as legacy, not as new institutional loyalty.
- Show current income categories in the economy panel.
- Link the existing event log entries to stars as before.

### Stage 2: New decisions and negotiations

- Implement the decision queue and actor dossier.
- Use one persistent negotiation with a new service.
- Keep existing faction dialogue unchanged for legacy interlocutors.
- Adapt the old diplomacy buttons to open the new screen when an actor is available.

### Stage 3: Replace relationship and obligation writes

- Route migrated diplomacy through new services.
- Use the compatibility adapter to update legacy `disposition[]` and `faction_status[]`.
- Remove direct writes only after each path is audited.

### Stage 4: Integrate conflicts, fronts, and economy

- Add the crisis view.
- Project actor ownership and fronts onto the map.
- Replace income tooltips category by category.
- Add durable chronicle metadata.

## 20. Failure modes

| Failure | Symptom | Mitigation |
| --- | --- | --- |
| Dashboard overload | The player is surrounded by scores and counters | Show exceptions and consequences; put details in inspectors. |
| Fake precision | Exact relation numbers appear without source or confidence | Use bands, confidence, and named causes. |
| Hidden urgency | A decision expires without fair warning | Central deadline queue, repeated warnings, and visible default consequences. |
| Omniscient map | The player sees every actor's true status | Respect knowledge state and label uncertainty. |
| Tooltip dependence | Critical facts are unavailable without a mouse hover | Make critical facts visible and focusable. |
| Callback dialogue | UI code mutates political truth directly | Command and result model. |
| State duplication | Legacy and new screens disagree | One authoritative state and one projection service. |
| Alert spam | Every background change interrupts play | Prioritize, group, and make routine changes available in the chronicle. |
| Moral labeling | Options are framed as obvious good and evil | Use strategic verbs, costs, risks, and constituencies. |
| Rumor confusion | Claims are shown as confirmed facts | Separate chronology and mark certainty. |
| Fixed-text overflow | Long names or localized text break layouts | Define wrapping, truncation, and dynamic panels. |
| Retroactive explanation | The UI explains a choice only after the outcome | Preview known consequences and causes before commitment. |

## 21. UX acceptance criteria

- The player can identify all decisions and obligations that require attention this turn.
- The actor dossier distinguishes legal status, practical alignment, institutional loyalty, personal
  loyalty, internal cohesion, and relations.
- Relations show direction, confidence, source, and recent causes.
- The player can see whether a fact is confirmed, reported, rumored, or unknown.
- A negotiation shows each term's direction, value, cost, deadline, and binding status.
- The player can distinguish a counteroffer from its parent proposal and inspect the changed terms.
- The player can see the known consequences and known uncertainties before accepting a proposal.
- A major decision shows its deadline, default outcome, evidence, costs, and reversibility.
- A decision consequence identifies which actors know the result and links to affected state.
- The crisis view links participants, fronts, decisions, proposals, obligations, and chronology.
- The map identifies actor-backed control without changing legacy tactical faction behavior.
- The economy panel explains major income, upkeep, obligation, reserve, and shortage changes.
- NPC Chapter internal support is visible without exposing hidden secession probability.
- The chronicle distinguishes confirmed facts from claims and rumors.
- Critical and important alerts link to their source context.
- New political UI supports keyboard navigation and focus.
- New political strings are localization-ready and do not rely on display names as identifiers.
- Legacy faction diplomacy and saves continue to work during migration.
- UI actions cannot mutate authoritative state outside a validated command.

## 22. Vertical slice UX

The first political slice should demonstrate six connected surfaces.

### Actor dossier

Show one NPC Chapter with:

- Legal status.
- Practical alignment.
- One goal.
- One grievance.
- One obligation.
- Two relation dimensions with confidence.
- Leadership and cohesion summary.

### Negotiation

Show one persistent proposal with:

- Two terms.
- One accepted and one contested option.
- A counteroffer that changes one term.
- A consequence preview.
- A deadline.
- A persistent session state after leaving the screen.

### Decision queue

Show one deadline decision with:

- Confirmed evidence.
- One disputed claim.
- One rumor.
- Two non-moral options.
- A default consequence.
- A resulting consequence panel.

### Map

Show one actor-backed disputed territory and one front.

### Economy

Show one tithe obligation and its payment or deferral choice.

### Chronicle

Show the negotiation, decision, obligation outcome, and rumor with distinct certainty labels.

The slice is successful when a player can explain what happened, why it happened, what they promised,
and who learned the result without using a debug view.

## 23. Deferred scope

- A full modern dashboard replacing the map.
- Interactive world maps for every political concept.
- Company-level internal management for NPC Chapters.
- A visual editor for campaign content.
- Player-designed negotiation workflows.
- Real-time relation graphs.
- A complete chronicle search engine.
- Multiplayer negotiation tools.
- Full voice acting for every political interaction.
- Procedurally generated prose for every report.

## 24. Final recommendation

`RECOMMENDED`: preserve the map as the strategic home and add a compact political overview for
exceptions, deadlines, and consequences.

`RECOMMENDED`: make the actor dossier and persistent negotiation screen the central new player
surfaces. Decisions, crises, obligations, and diplomacy should use the same terminology and state.

`RECOMMENDED`: replace hidden relation scores and callback-owned dialogue with inspectable causes,
knowledge, commands, and durable consequences.

`RECOMMENDED`: migrate existing screens through read-only projections and adapters. The old
diplomacy screen can remain for legacy factions while the actor negotiation is validated.

`DEFERRED`: a comprehensive political dashboard, detailed internal-party management, and complex
map overlays until the vertical slice proves that the simpler surfaces are understandable.

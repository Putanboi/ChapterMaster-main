# Narrative, Lore, and Player Agency Review

Status: `PROPOSED`
Perspective: Warhammer 40,000 tone, political narrative, moral ambiguity, and player agency.
Evidence: Badab War benchmark, current event and gossip systems, and the technical reviews.

## 1. Executive assessment

The Badab War is valuable to Chapter Master not because its exact sequence can be copied, but
because it demonstrates a specific kind of political drama: multiple Imperial actors can fracture
a civil war without any one of them becoming obviously evil. Legality, legitimacy, loyalty,
honor, practical power, and public perception diverge. The player is not the author of the whole
story; the player is one interested party whose choices alter how a larger crisis unfolds.

The original proposal is structurally sound, but it leans too heavily toward generic procedural
campaign machinery. It does not yet specify how the game will preserve ambiguity, how canon and
simulation will coexist, or how the player will understand that a war was not simply a sequence of
correct choices.

The central recommendation is:

1. Keep simulation mechanics authoritative.
2. Use authored content to provide voice, moral context, local texture, and meaningful branch
   points, not to override outcomes invisibly.
3. Model oaths and honor as constraints that can be broken, repaired, or exposed, not as a simple
   morality meter.
4. Separate truth, legal status, public reputation, and player knowledge.
5. Let every crisis have multiple defensible and indefensible outcomes.
6. Use rumors, incomplete reports, and institutional bias to create Badab-style uncertainty.
7. Do not ship a literal Badab campaign until the generic crisis system can produce a comparable
   political structure without canon-specific code.

## 2. What the Badab benchmark actually demonstrates

The useful Badab lessons are structural:

- Several Chapters can hold incompatible claims while sharing Imperial legitimacy.
- A Chapter's political position can be created by institutional neglect, not only personal evil.
- Imperial authority is fragmented among competing institutions and Commands.
- A dispute over material obligation can become a struggle over legitimacy and survival.
- Force is effective but does not automatically settle legitimacy.
- Negotiation can fail through misreading, mistrust, delay, and incompatible goals.
- Third parties can exploit a civil war without becoming the main antagonists.
- Succession and leadership legitimacy can matter more than conventional battle strength.
- A crisis can continue because no actor can credibly force total resolution.
- The player can be a protagonist, opportunist, witness, opportunist ally, or spoiler.
- The aftermath matters more than the final territorial state.

These are simulation requirements. They should be expressed through generic actors, grievances,
obligations, goals, alignments, and decisions.

## 3. Canon versus simulation

The project needs an explicit canon policy.

### Canon facts

Facts that should not vary in a canonical campaign:

- Named Chapter identities.
- Founding and successor relationships.
- Broad doctrinal and historical traits.
- Fixed institutions and their general jurisdictions.
- The existence and identity of major characters.

### Simulation facts

Facts determined by play:

- Exact troop and fleet counts.
- Territory at a given date.
- Which promises were made.
- Who supported whom.
- Whether a battle occurred or was negotiated.
- Exact casualties.
- The player's side.
- Which rumors became true.

### Canon variation

Some canonical events should allow bounded variation:

- Which Chapter acted first.
- Whether a meeting was accepted.
- Which minor world changed hands first.
- Whether an ultimatum was refused or delayed.
- Whether the player supported a side.

A canonical scenario should state which facts are fixed and which are variable. Otherwise generated
outcomes can contradict canon in ways that feel arbitrary.

## 4. Narrative layers

The game should distinguish four narrative layers.

### Fact

What happened in the simulation.

### Report

What a source claims happened. A report can be true, exaggerated, incomplete, or false.

### Rumor

An uncertain report circulating among actors or the player.

### Interpretation

The political meaning assigned to a fact by an actor.

For example, a Chapter may have withdrawn its fleet from a frontier. The fact is neutral. The
Inquisition calls it insubordination. The Chapter calls it conservation of forces. A governor calls
it abandonment. These interpretations can drive reputation, suspicion, and negotiation without
changing the fact.

## 5. Knowledge and perception

The diplomacy review recommends observer-specific knowledge. Narratively, this is essential. An
actor should not react to a secret fact it has not learned.

Recommended knowledge states:

- Unknown.
- Rumored.
- Suspected.
- Confirmed.
- Refuted.

The player should not receive a complete strategic map. However, the player should be able to
inspect why an actor believes something. A report can include its source and confidence.

The UI should never show the full truth about an actor unless the player has earned that knowledge.
An exact opinion number without confidence and source would be false precision.

## 6. Legality versus legitimacy

Legal status asks whether an authority recognizes a claim or action. Legitimacy asks whether enough
relevant actors regard that claim or authority as morally or politically valid.

The distinction creates the central Badab ambiguity:

- A secessionist Chapter may be legally criminal but politically persuasive.
- A loyal Chapter may be legally recognized but morally isolated.
- The player may preserve formal order at the cost of practical collapse.
- A negotiated recognition may be lawful, tolerated, resented, and incomplete.

Legal status should therefore be authority-scoped and jurisdiction-specific. Legitimacy and
recognition should be held by observers and audiences.

## 7. Honor and oaths

Honor is not a morality meter. It is a structured set of preferences and obligations.

Possible honor dimensions:

- Fidelity to an oath.
- Respect for formal authority.
- Fair conduct.
- Protection of the weak.
- Avengement of blood debt.
- Public reputation.
- Restraint when strong.
- Consistency between speech and action.

Honor can create hard constraints and soft preferences. A Chapter may reject an offer because its
terms insult its dignity. It may accept a costly settlement because it preserves an oath. It may
break an oath and repair legitimacy later through restitution or public apology.

The system should permit dishonorable choices, but show their social and political costs.

## 8. Player agency

The player should have meaningful influence without omnipotence.

Useful agency layers:

- Choose whether to act.
- Choose which actor to support.
- Choose the method: diplomacy, force, economy, sponsorship, rumor, or abandonment.
- Choose whether to honor a promise.
- Choose whether to reveal the truth.
- Choose which faction to alienate.
- Choose whether to pursue reform, autonomy, or order.
- Choose whether to make a limited exception to achieve a larger goal.

The game should not treat every option as morally equivalent in outcome, but it should avoid one
correct path. A successful campaign can contain costly compromises and broken ideals.

### Agency without perfect knowledge

The player must sometimes decide without complete facts. This creates tension but requires fairness:

- The UI must show what is known and what is suspected.
- Consequences must refer to information the player could have obtained.
- Important ambiguity should be resolvable through investigation or negotiation.
- Random hidden failure should not decide the moral outcome of a major choice.

## 9. Decision design

A major decision should answer more than "which branch wins."

Each decision needs:

- Stakes.
- Parties and incentives.
- Immediate options.
- Likely consequences.
- Deadline.
- Default outcome.
- A way to inspect relevant evidence.
- A way to prepare, negotiate, gather support, or create leverage before choosing.
- Durable consequences.
- A possible explanation and retrospective.

Options should be combinations of strategic verbs, not moral labels:

- Recognize.
- Compensate.
- Delegate.
- Threaten.
- Reveal.
- Sponsor.
- Delay.
- Withdraw.
- Publicly endorse.
- Offer a blood debt.

## 10. Reusable narrative templates

The proposal names templates such as `chapter_schism`, `succession_crisis`, `fleet_raid`, and
`failed_parlay`. They should be extended into reusable dramatic structures.

### Chapter schism

Phases:

1. Private grievance.
2. Imperial request or ultimatum.
3. Competing offers to internal factions.
4. Public rupture.
5. Mobilization.
6. Mediation or civil war.
7. Recognition, purge, secession, or destruction.

### Succession crisis

Phases:

1. Leader uncertainty.
2. Competing claimants.
3. Institutional involvement.
4. Tests of legitimacy.
5. Intervention.
6. Resolution and inherited claims.

### Failed parlay

Phases:

1. Negotiation opens.
2. Mistrust or incompatible terms.
3. Counteroffer.
4. Leak, delay, or breakdown.
5. Retaliation.
6. Peace attempt or war.

### Honour defection

Phases:

1. Oath or obligation.
2. Provocation or impossible demand.
3. Private justification.
4. Public breach.
5. Reputation split.
6. Reconciliation, atonement, or exile.

### Xenos opportunism

Phases:

1. Distraction or weakness.
2. External offer.
3. Limited contact.
4. Opportunist action.
5. Imperial or Chapter response.
6. New distrust or uneasy balance.

Each template should define mechanics, state transitions, available actions, and possible endings.
It should not prescribe one canonical story.

## 11. Tone

The tone should convey institutional decay, doctrinal rigidity, scarcity, and tragic political
logic without turning every Imperial institution into a cartoon villain.

Useful tone rules:

- Bureaucracy can be slow, contradictory, and self-justifying.
- Violence is politically meaningful and expensive.
- Astartes are not mindlessly obedient, but their discipline shapes their response.
- Xenos should be strategic actors, not automatic corruption triggers.
- Ambiguity should arise from competing legitimate duties.
- Grimdark consequences do not require every choice to be hopeless.
- Hope can exist as stubborn institutional or personal commitment.

## 12. Rumor and gossip

The current gossip system shows that Chapter Master already uses rumor as player-facing flavor.
It can be integrated with the political simulation, but rumor cannot be an untracked random string.

A rumor should have:

- Source actor or channel.
- Subject and object.
- Claimed fact or interpretation.
- Confidence.
- Audience reach.
- Creation turn.
- Possible confirmation or refutation.
- Effects on knowledge when heard.

A rumor can cause suspicion, alter a negotiation, or create a grievance if believed. It should not
change authoritative world state until confirmed or acted upon.

## 13. Log and chronicle

The event log should become a political chronicle, not just a list of mechanical messages.

Recommended categories:

- Diplomacy.
- Orders.
- Obligations.
- Battle.
- Territory.
- Economy.
- Internal Chapter affairs.
- Rumor and intelligence.
- Imperial response.
- Player decision.

Entries should link to actors, locations, and conflicts. A dedicated crisis view can provide a
chronological summary while the general log remains chronological.

The chronicle should distinguish confirmed fact from claim. This is essential for ambiguity.

## 14. Narrative consequences

Long-term consequences can include:

- Casualties and veterans.
- Trauma.
- Relics and artifacts.
- Blood debts.
- Broken oaths.
- Reputation scars.
- Political suspicion.
- Succession changes.
- Renamed or lost territories.
- Changed doctrine.
- New traditions.
- Chronic debt.
- Institutional reform.
- Grants of autonomy.
- Excommunication.
- New successor Chapters.
- Long-term Imperial suspicion.
- Generational grievances.

A consequence should be persistent, inspectable, and connected to its cause. A scar without an
origin is noise.

## 15. Canon Badab content boundary

The first canonical content should be a compact, original or closely analogous crisis, not the
complete Badab War. A sensible first authored arc should include:

- Three Chapters or comparable political actors.
- One institution.
- One planetary governor.
- A tithe or resource obligation.
- A disputed domain.
- A succession or legitimacy issue.
- A mutable player alignment.
- One external opportunist.
- A settlement with multiple outcomes.

A literal Badab campaign can follow only after the generic template passes the same structural
tests without relying on canon-specific effects.

## 16. Narrative vertical slice

### Setup

An Imperial Chapter refuses or defers a tithe after suffering losses without Imperial support. A
rival Chapter sees an opportunity to challenge the local governor. The player learns of the dispute
through a rumor and receives a request for support.

### Beats

1. The player learns the Chapter's position through a governor, a peer, and the Chapter itself,
   with conflicting claims.
2. The Chapter requests a specific concession: recognition, delayed tithe, or military support.
3. The player negotiates a counteroffer.
4. The player can investigate the disputed casualty record or spend influence on a public
   endorsement.
5. The player chooses a side or remains neutral.
6. Off-screen actors respond to the choice.
7. A short aggregate front develops.
8. The crisis can end through compromise, recognition, secession, or Imperial victory.
9. The postwar record identifies what the player promised, what they did, and who remembers it.

### Narrative acceptance criteria

- At least two major interpretations of the initial dispute are supported by in-world facts.
- The player can uncover one fact that changes leverage without requiring hidden randomness.
- No option is presented as morally neutral by default.
- Every option has a clear deadline and durable consequence.
- The ending reflects prior commitments, not only the final battle.
- The chronicle distinguishes fact, claim, and rumor.
- The same broad structure can be authored without Badab names or canon-specific code.

## 17. Content-authoring balance

The project should combine authored and systemic content:

### Authored

- Names, voice, and local context.
- Doctrinal distinctions that matter.
- Key scenes.
- Canon facts.
- Specific stakes of a template instance.
- Emotional consequences.

### Systemic

- Actor selection.
- Goal and grievance generation.
- Negotiation terms.
- Alignment changes.
- Front outcomes.
- Economic obligations.
- Consequences.

The authored layer should customize systemic states, not bypass them. A key scene can select which
negotiation terms are plausible, but the outcome and persistent effects should use the same engine.

## 18. Failure modes

| Failure | Symptom | Mitigation |
| --- | --- | --- |
| Canon pastiche | The game copies Badab's exact events | Use Badab as a structural test and keep mechanics actor-agnostic. |
| Procedural mush | Events feel interchangeable | Add authored voice, local facts, and instance-specific stakes. |
| Hidden moral answer | One option is always secretly correct | Make causes and consequences visible; allow costly compromise. |
| Fake ambiguity | The game hides information it could fairly provide | Track knowledge sources and allow investigation. |
| Dialogue overrides simulation | Text contradicts mechanical outcome | Resolve first, present second. |
| Rumor becomes truth | A rumor silently mutates state | Keep rumors in knowledge state until confirmed or acted upon. |
| Infinite consequence chain | Every choice creates dozens of effects | Bundle consequences into a small number of durable causes and scars. |
| Imperial monoculture | All institutions act as one villain | Give institutions distinct goals, authority, and reputation. |
| Player omnipotence | The player controls every Chapter | Influence must be mediated by legitimacy, force, debt, and consent. |
| Canon contradiction | A generated event violates fixed history | Mark canon facts and campaign variation explicitly. |
| Grimdark nihilism | Every path ends in meaningless ruin | Permit meaningful repair, recognition, limited autonomy, and institutional change. |

## 19. Deferred scope

- A full canon Badab campaign before the generic system is validated.
- Generative dialogue that decides mechanics.
- Simulating every Imperial institution and noble.
- A comprehensive moral reputation system.
- Fully emergent laws and institutions.
- Automatic generation of complex literary plots.
- Exact simulation of every rumor and information channel.
- A final campaign with no authored scenes.

## 20. Final recommendation

`RECOMMENDED`: use Badab as a benchmark for political structure, not as a template for hardcoded
events.

`RECOMMENDED`: keep fact, report, rumor, legal status, legitimacy, reputation, and knowledge
separate. This is the foundation of ambiguity and trustworthy consequences.

`RECOMMENDED`: make oaths and honor structured constraints and causes that can be broken and
repaired, not a morality score.

`RECOMMENDED`: author local voice and stakes while keeping simulation authoritative for outcomes
and persistence.

`RECOMMENDED`: delay literal Badab content until a non-canon crisis proves the same structural
capabilities.

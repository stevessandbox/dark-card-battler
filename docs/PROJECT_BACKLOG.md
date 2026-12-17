# Auto Battler --- Project Backlog

*Last consolidated: 16 December 2026 (playable 3v3 card battle and combat HUD milestone recorded)*

This is the working backlog for the auto-battler project. It
distinguishes implemented work, approved design direction, and ideas
that still need design decisions. Update it as milestones are completed.

## Current project checkpoint

-   **Engine:** Godot 4.7.2
-   **Project path:** `D:\\GitHubRepos\\auto-battler`
-   **Latest reported card-prototype tests:** card-battle suite 290 checks, 0 failed; full regression suite 1,999 checks, 0 failed (after the combat HUD implementation). The older real-time branch last reported 1,999 checks, 0 failed separately. The full-suite blood-rain warning about missing `blood_pool.png` remains an existing unrelated message.
-   **Cursor usage:** Check the current allowance before starting the next implementation task; the previously recorded usage figure is stale.
-   **Development approach:** functional systems first, then gameplay
    feel and balance, then visual polish. Keep implementation prompts
    tightly scoped and inspect architecture before larger changes.

------------------------------------------------------------------------

## 1. Previous milestone: Unit Variety (historical record)

### Completed

**Stage 1 --- Unit Classification Foundation**

-   [x] Added `UnitClassification`, extending `GameDefinition`.
-   [x] Added seven classifications: Colossal, Stalker, Siege, Soldier,
    Specialist, Arcane and Monstrosity.
-   [x] Added `classification_ids: Array[StringName]` to `UnitData`.
-   [x] Added GameData loading, lookup and validation.
-   [x] Confirmed classifications are descriptive metadata only and do
    not affect gameplay.
-   [x] Existing unit resources remain unclassified.

**Stage 2 --- Body Radius and Standoff Behaviour**

-   [x] Added configurable `UnitData.body_radius`, defaulting to 14.
-   [x] Copied body radius into runtime `BattleUnit`.
-   [x] Updated engagement spacing to account for both bodies.
-   [x] Added per-unit preferred engagement distances.
-   [x] Made formation anchor holding distance consistent with
    individual soldier holding distance.
-   [x] Updated relevant threat calculations to use runtime body radii.
-   [x] Preserved existing targeting preferences, formation cohesion and
    slot leashes.

### Configurable collision footprints

**Approved design direction to explore:** not every unit necessarily has
a circular ground footprint. Support configurable collision shapes where
a unit's actual ground-contact area is meaningfully wider, longer or more
directional than a circle.

-   [ ] Keep gameplay collision footprints separate from sprite dimensions,
    visual scale, animation bounds and camera zoom.
-   [ ] Define footprints from the unit's ground-contact area, not the full
    visible silhouette. Raised arms, weapons and other parts that do not
    occupy ground space should not automatically block movement.
-   [ ] Explore a small set of reusable footprint shapes, such as circles,
    ellipses, capsules and rectangles, rather than bespoke collision code
    for every unit.
-   [ ] Allow dimensions and, where useful, orientation to be configured
    per unit. Decide whether directional footprints rotate with the unit
    or use a simpler fixed/aligned representation.
-   [ ] Use the Scumqueen as an initial candidate for a wider, shallower
    oval footprint to better represent the cauldron's ground-space
    clearance. The current proposed radius increase remains the immediate
    fix; do not block that task on a new shape system.
-   [ ] Consider suitable footprints for mounted units, siege engines,
    Giants and other large creatures as those units are implemented.
-   [ ] Ensure collision, movement avoidance, engagement spacing and
    attack-position selection all interpret the chosen footprint
    consistently.
-   [ ] Keep footprints expressed in world-space units, independently of
    sprite scale, screen resolution and camera zoom.
-   [ ] Validate performance and crowded-battle behaviour before making
    more complex shapes the default. Prefer circles where they are
    sufficiently accurate and materially simpler.

**Design guardrail:** a more accurate footprint should improve spacing
without making units unnaturally difficult to surround, approach or
navigate around. Begin with the simplest useful shape; rotated ellipse
and polygon collision can remain optional complexity until a real unit
requires it.

### Remaining stages

-   [ ] **Stage 3 --- Alchemist:** a separate future family, not an
    Archer evolution. Define its family identity, recruitment and
    specialist behaviours before implementation.
-   [ ] **Stage 4 --- Archetypes and instincts:** reusable behaviour
    foundation.
-   [ ] **Stage 5 --- Wolf, Boar and Brute:** creature bodies and agreed
    behaviours.
-   [ ] **Stage 6 --- Archer branches:** 2 Archers → 1 Crossbowman; 4
    Archers → 1 Ballista. Define the Crossbowman's mobile ranged role
    and the Ballista's heavy siege role before implementation. Ballista
    access may require a rare technology/quest unlock.

Goblin roster work is tracked separately below. The former
Grunt/Hobgoblin/Orc tree is superseded. The implemented recruitable
Goblin unit id is `slimebug` (display name Slimebug), using the former
Goblin Grunt stats. Further Goblin recipes are not implemented.

### Agreed archetype / instinct scope

-   Archetype target preference: nearest or wounded.
-   Trample as a reusable behaviour.
-   Leap as a separate ability/action with range and cooldown; no damage
    inherent to Leap.
-   Healing-on-hit and healing-on-kill as optional ability effects.
-   Basic attack remains the first ability; Leap may be represented as
    the supported additional action.
-   Avoid implementing slow or regeneration in this milestone.
-   Keep classifications separate from archetypes and combat behaviour.

------------------------------------------------------------------------

## 2. Battle Trials (previous real-time development infrastructure)

### Completed --- Stage 1: Trial Data Foundation

-   [x] Added `TrialData` and `TrialBlock`.
-   [x] Added GameData loading and lookup for `res://data/trials/`.
-   [x] Added trial definition validation.
-   [x] Added `BattleSetup.create_defined_trial()` using the existing
    simulation and formed-block setup path.
-   [x] Trial blocks define team, unit, count, formation, doctrine,
    centre and facing.
-   [x] Optional terrain, environment and objective references are
    supported.
-   [x] Added `loader_fixture.tres` as a test fixture, not a
    player-facing scenario.

### Completed --- Stage 2: Battle Integration and Campaign Isolation

-   [x] `BattleView.begin_trial()` launches data-driven trials.
-   [x] Preserved all eight existing scripted development trials.
-   [x] Integrated data-trial environment presentation.
-   [x] Added plain-ground fallback when no environment is specified.
-   [x] Trial completion skips campaign casualty commits and campaign
    node resolution.
-   [x] Trial completion does not grant campaign rewards.
-   [x] Restart rebuilds the original trial configuration.
-   [x] Returning to the main menu clears trial state and discards the
    trial session.
-   [x] Added `plain_fixture.tres` for testing the no-environment
    fallback.

### Development-only trial infrastructure

-   [x] Keep Battle Trials as developer testing infrastructure.
-   [x] Retain `TrialData`, `TrialBlock` and data-driven battle setup where useful.
-   [x] Keep trial scenes/tools under `scenes/dev/` and do not expose a player-facing Trials menu.
-   [x] Do not add a `TRIALS` GameManager state or player-facing Trials selection screen.
-   [ ] Continue adding focused development scenarios when they materially improve testing.

### Development scenario coverage

Keep repeatable trials and field scenes developer-only. Add focused scenarios when they materially improve verification of movement, combat, environmental effects or large-scale performance. Do not create a player-facing Trials menu.

### Later Trials improvements

-   [ ] Pause controls.
-   [ ] Battle-speed controls.
-   [ ] More formation matchups.
-   [ ] Environment and weather trials.
-   [ ] Large-scale performance trials.
-   [ ] Boss and special-objective trials.
-   [ ] Consider migrating scripted development trials to data or
    retaining them as developer-only tools.

------------------------------------------------------------------------

## 3. Previous real-time combat mechanics and battlefield systems

> **Major direction update — 16 December 2026:** The project is now prioritising a compact, turn-based, card-driven 2D survival battle. The current sample uses staged opposing units, a shared shuffled card pool and no free battlefield movement. The older real-time systems and the intervening grid-based individual-unit concept remain documented as project history and possible sources of reusable ideas/technology, but neither defines the immediate prototype. Do not continue expanding real-time formation, melee-navigation or command systems by default. Preserve existing character art, animations, unit data, special behaviours, factions, campaign and narrative work wherever useful; this is not a complete restart.


### Melee engagement capacity, target distribution and opportunistic attacks

**Approved design direction; architecture investigated on 15 December 2026.** Engagement capacity and autonomous opportunistic melee remain separate systems. Direct player-issued Attack orders take precedence over opportunistic behaviour: while such an order is active, the designated enemy is the unit's exclusive combat target. Do not replace the existing movement or combat model.

#### A. Footprint-based melee engagement capacity

-   [ ] Replace grouped melee target-selection headcount preference with a soft engagement-capacity budget based on target and attacker battlefield footprints.
-   [ ] Use runtime `BattleUnit.radius` as the initial footprint measure, not `UnitData.SizeClass` (which represents knockback class).
-   [ ] Larger targets should accommodate more attackers; larger attackers should consume more engagement capacity.
-   [ ] Count units already assigned to a target, including units still approaching. The existing `target_id` assignment acts as the reservation; do not add physical/angular slots in the first version.
-   [ ] Apply capacity preference only when choosing a new target. Existing engagements remain sticky even if the target subsequently becomes full.
-   [ ] Prefer viable, less-crowded targets while retaining existing proximity and target-priority behaviour.
-   [ ] If all viable candidates are full, allow overflow rather than leaving units idle.
-   [ ] Exclude ranged units from the melee capacity budget. Keep ranged target selection unchanged.
-   [ ] Preserve Human Slave's separate leash and one-claim targeting path.
-   [ ] If footprint-based capacity is implemented, begin with grouped melee selection paths. Do not assume ungrouped melee needs the same change: current battlefield observation suggests ungrouped target acquisition works acceptably. Revisit only if testing demonstrates a concrete crowding or target-distribution problem.
-   [ ] Keep the formula simple and tunable. Do not build a packing simulation, angular reservations or a hard physical attacker cap.

**Architecture findings:** `_attacker_counts` is rebuilt each tick and includes living soldiers assigned to a target, including units walking towards it. `_retain_target` provides sticky engagement behaviour. `BattleUnit.radius` is the practical initial footprint. Existing grouped selection uses headcount preference in `_flexible_prefers` / `_prefers_engagement`; ungrouped `_find_nearest_enemy` has no crowd term. Slave claims are separate. Cursor's proposed first stage extends the existing tally with summed attacker radii and compares it with a target-radius-derived budget.

#### B. Formation doctrine

**Approved design direction:** Disciplined and Flexible formations should represent fundamentally different command philosophies.

-   [ ] **Disciplined:** player-directed; do not autonomously acquire or pursue targets/objectives.
-   [ ] Disciplined formations maintain their assigned formation and positions and follow explicit player-issued objectives until changed or invalidated.
-   [ ] Disciplined units retain basic self-preservation, but immediate defence must not cause them to independently abandon their assigned objective or walk away from their formation.
-   [ ] **Flexible:** autonomously acquire viable targets, distribute attackers according to engagement capacity and allow individual members to split from the group when useful.
-   [ ] Preserve remaining formation slots when individual Flexible members peel off; do not use Charm's member-removal mechanism for ordinary tactical splitting.
-   [ ] Allow doctrine defaults to be configured on the Army screen, then allow doctrine to be selected or overridden for individual units/formations during battlefield deployment.
-   [ ] Treat the Army-screen doctrine as a default and the deployment choice as the active battle instruction.
-   [ ] Later provide in-battle group selection and direct commands; do not require the command UI to be part of the initial targeting implementation.

**Implementation status:** Disciplined and Flexible doctrine semantics, in-battle selection, and Attack/Move/Defend commands are now implemented. Complete Disciplined selections receive formation-level orders; partial Disciplined selections, ungrouped soldiers and selected Flexible members receive individual overrides. Flexible formations do not receive formation-level orders. `objective_group_id` remains distinct from player-issued orders and is reserved for reinforcement assignment.

#### C. Opportunistic melee engagement

**Approved design direction:** opportunistic melee is part of autonomous combat only. It lets units exploit enemies already within immediate attack range without changing their primary target or movement objective. It is explicitly disabled while a player-issued direct Attack order is active.

-   [ ] During autonomous combat with no active direct Attack order, a melee unit may attack another viable hostile already within normal attack range when its primary target is outside attack range.
-   [ ] Opportunistic attacks must not change the unit's assigned `target_id`, primary objective, formation assignment or movement destination.
-   [ ] Never pursue an opportunistic target. The unit only takes advantage of proximity.
-   [ ] When no suitable opportunistic target remains in range, resume pursuit of the primary target.
-   [ ] Keep one attack cooldown per soldier; do not grant extra attacks.
-   [ ] Use deterministic selection (nearest in-range hostile, stable ID tie-break) and do not change a queued strike's target.
-   [ ] Skip opportunistic attacks during charge-closing, active attack clips, root/impale/flee/invocation states and other movement/action locks as appropriate.
-   [x] Disable opportunistic melee completely while an individual or formation-level player-issued Attack order names a living enemy. The designated enemy is the exclusive combat target: do not retaliate against, acquire, or strike another enemy, even if that enemy is already in weapon reach.
-   [x] Continue pursuing the designated enemy and attack it as soon as it is in range. Preserve the Attack order while the target is temporarily unreachable; clear it when the designated enemy dies or becomes invalid, then restore normal doctrine/autonomous acquisition and opportunistic attacks.
-   [x] Apply exclusive Attack targeting consistently to Disciplined and Flexible formations, including individual overrides.
-   [ ] Keep this separate from the existing ranged weapon target-swap behaviour.

**Architecture note:** `_commit_melee` can accept an explicit target ID, and a committed `MeleeStrike` stores its target. The active Attack order must govern both target assignment and combat commitment; merely preserving `target_id` is insufficient if autonomous strategic focus or opportunistic combat can still redirect the unit.

#### Implementation status and remaining considerations

-   [ ] **Footprint-based engagement capacity:** still an approved design direction to evaluate, but not the immediate priority. First establish whether current grouped target distribution exhibits a measurable problem; do not implement a capacity formula merely to complete the old sequence.
-   [x] **Opportunistic melee:** implemented for autonomous combat. Direct Attack orders suppress it completely until the designated target dies or becomes invalid.
-   [x] **Disciplined doctrine and tactical orders:** player-directed Disciplined behaviour, Flexible autonomous behaviour, and individual/formation order handling are implemented.
-   [x] **Player selection and command UI:** selection plus Attack, Move and Defend commands are implemented.
-   [x] **Exclusive direct Attack targeting:** verified across individual overrides and Disciplined/Flexible formation orders; 1,990 checks, 0 failed.
-   [ ] **Ungrouped engagement capacity:** do not treat this as a required follow-up. Current observation is that ungrouped melee works acceptably. Reopen only if a reproducible target-distribution issue appears.

Keep any future capacity work independently testable. Preserve sticky targets, overflow, ranged behaviour and Slave claims. Do not combine capacity changes with navigation improvements.

Keep each stage independently testable. Preserve deterministic simulation and existing tests; rewrite tests only where the intended Disciplined behaviour deliberately changes.

### Unit/formation selection and contextual status UI

**Approved future UX direction:** reduce battlefield visual noise by moving detailed buff/debuff information into a contextual panel shown when a unit or formation is selected.

-   [ ] Default to a clean battlefield with no permanent overhead buff/debuff icons; retain existing health-bar presentation unless separately redesigned.
-   [ ] When an individual unit is selected, show its active buffs and debuffs in a selection information panel.
-   [ ] Include useful duration/remaining-time information and stack counts where relevant.
-   [ ] When a formation is selected, show formation-level information while preserving individual differences; make clear which members are affected rather than implying the whole formation shares a status.
-   [ ] Offer an optional player setting to show status indicators overhead on the battlefield.
-   [ ] Consider display modes such as Minimal (default), Selected and Everything; exact modes and interaction remain open.
-   [ ] Integrate this with future unit/formation selection and command UI rather than building a disconnected status screen.

**Design principle:** information remains available without forcing all of it to be permanently visible. The player may opt into detailed overhead status display when desired.


### Tactical command layer (previous real-time direction; superseded)

The following command-layer requirements document the previous real-time
auto-battler direction. They are retained as implementation history only.
They do not define the new card-driven combat loop. Reuse individual
components only if they remain useful and compatible.

The intended experience is a command-driven autonomous battle: the
player prepares the army, deploys formations and establishes tactical
priorities, then watches individual soldiers execute those priorities
autonomously. Player intervention should influence behaviour without
requiring direct control of every soldier.

-   [x] Implement player-issued tactical orders that guide autonomous
    behaviour rather than dictate exact movement or positions.
-   [x] Implement **Attack** orders against a designated enemy target.
-   [ ] Explore **Support** orders that ask a unit/group to assist a
    friendly target.
-   [ ] Explore **Protect** orders that prioritise defending a friendly
    target.
-   [x] Implement **Move** orders to a battlefield point.
-   [x] Implement **Defend** orders to a battlefield point, using the
    existing 180px defensive zone.
-   [x] Implement unit/formation selection and direct command input.
-   [ ] Define whether a **Retreat** order belongs in the initial
    command set.
-   [ ] Establish a clear behaviour priority: immediate
    survival/self-preservation first, player tactical orders next,
    default autonomous behaviour when no order applies.
-   [ ] Make defensive instincts context-sensitive and unit-specific.
    For example, threatened Archers may evade or withdraw despite a
    Support order, while a durable melee unit may stand its ground or
    turn to confront the threat.
-   [ ] Explore support relationships and synergies between unit
    roles/families: Archers supporting Footmen, Footmen protecting
    Alchemists, Wardens intercepting threats near Archers, and Giants
    disrupting enemy formations.
-   [ ] Explore slower, more deliberate, unit-specific movement speeds
    so positioning and tactical choices matter; do not apply one blanket
    speed reduction to every unit.
-   [ ] Allow formation doctrine to be configured during battlefield deployment, not only on the Army screen. Army-screen doctrine provides defaults; deployment allows per-unit or per-formation selection/override before combat.
-   [ ] Prototype a tactical pause that freezes combat while the player
    inspects the field and issues or revises orders, then resumes
    autonomous execution.
-   [ ] Consider optional auto-pause triggers for major events only if
    they improve clarity without interrupting flow.

-   [x] Right-click a living enemy to issue Attack; right-click empty
    ground to issue Move.
-   [x] Alt+right-click empty ground to issue Defend at that point.
-   [x] Show a location marker at each active Defend point; hovering it
    highlights the living soldiers whose effective order defends that
    point, including members inheriting a formation order.
-   [x] Complete Disciplined selections receive a formation order;
    partial Disciplined selections, ungrouped soldiers and selected
    Flexible members receive individual overrides. Flexible formations
    do not receive formation-level orders.
-   [ ] **Player-facing mechanics explanation:** when designing the
    tutorial, help text, command tooltips or other UX/UI that explains
    tactical commands, explicitly tell players that issuing a direct
    Attack command disables opportunistic attacks for the commanded
    unit(s) until the designated target dies or the Attack order otherwise
    becomes invalid. During that order, they focus exclusively on the
    designated target rather than striking nearby enemies.

**Current direct-command behaviour (15 December 2026):** Attack, Move and
Defend are implemented. A direct Attack order is intentionally stricter
than autonomous combat: the designated living enemy is the exclusive
combat target. The unit does not attack or retaliate against anyone else,
even if another enemy is already in weapon reach, and it continues pursuing
the designated target rather than switching to a nearer enemy when
blocked. The order clears when that target dies or its ID becomes invalid;
normal doctrine and autonomous opportunistic attacks then resume. The
150px opportunistic-attack cutoff was removed; the last-step adjustment
that closes a small weapon-range shortfall remains. This behaviour covers
individual overrides and Disciplined/Flexible formation orders. Latest
reported full suite: 1,990 checks, 0 failed.

**Historical design guardrails:** these applied to the previous real-time
auto-battler and are not constraints on the new turn-based card combat.

### Battlefield size, camera and deployment orientation

-   [ ] Revisit the playable battlefield dimensions; the current arena
    is a starting point, not a locked final size.
-   [ ] Prototype larger, connected battlefields that the player can
    pan across; use encounter-specific scale rather than enlarging every
    battle uniformly.
-   [ ] Add player-controlled camera panning and optional zoom; assess
    how distant action and objectives remain readable.
-   [ ] Initially let combat continue while the player pans. Evaluate
    event notifications, directional indicators or optional camera
    focus assistance without taking control away unnecessarily.
-   [ ] Test compact skirmishes, medium multi-objective engagements and
    large multi-stage battles as distinct encounter formats.
-   [ ] Evaluate more room for flanking, cavalry manoeuvres, rear-line
    support, hazards, objectives and reinforcement entry.
-   [ ] Consider encounter-specific battlefield dimensions rather than
    enlarging every encounter uniformly; a ruined fortress chokepoint
    may remain compact while an open-field encounter can be broader.
-   [ ] Preserve the current East--West deployment as the baseline while
    exploring diagonal deployment layouts for additional space and
    variety.
-   [ ] Prototype diagonal opposing-corner deployments and assess camera
    framing, formation placement, pathing, combat duration,
    reinforcement entry and tactical readability.
-   [ ] Keep logical combat coordinates and simulation rules independent
    of presentation/orientation where practical, so deployment layouts
    can vary without rewriting movement and targeting.

**Current direction:** do not prioritise North--South deployment for
now. The current character artwork is primarily designed for the
existing viewing direction; supporting a substantially different
orientation could require rear-facing unit artwork and additional
animation work across the roster. Diagonal layouts should first be
tested within the existing visual direction. This is a scope-conscious
preference, not a permanent technical prohibition.

These battlefield and command ideas are approved directions to explore,
not finalized mechanics or implementation commitments. Prototype
selectively after the current core milestones rather than expanding
scope immediately.

### Battlefield exploration, territorial control and forward deployment

**Approved design direction to prototype:** battles may unfold across a
larger map that is initially only partly visible. The player advances,
discovers what lies ahead, secures ground and expands the areas from
which additional friendly forces can be deployed. This makes reserves,
reconnaissance, objectives and narrative pacing meaningful parts of battle.

-   [ ] Prototype a battlefield with three connected sections: initial
    deployment area, contested middle ground and enemy stronghold/objective.
-   [ ] Add fog of war or equivalent visibility so unexplored areas
    conceal enemy positions and encounter details.
-   [ ] Let friendly units reveal nearby territory as they advance;
    define visibility radius and possible scouting differences by unit.
-   [ ] Distinguish **discovered** territory from **secured** territory.
    Seeing an area does not automatically grant deployment rights.
-   [ ] Define contested and secured states, including what enemy
    presence or objective conditions prevent an area being secured.
-   [ ] Expand friendly deployment zones as the army advances and
    secures suitable ground.
-   [ ] Allow the player to hold units in reserve and deploy them into
    newly available zones, making timing and placement meaningful.
-   [ ] Prevent deployment into invalid, occupied or actively contested
    positions unless a specific mechanic permits it.
-   [ ] Explore multi-stage objectives distributed across the map:
    secure an approach, rescue prisoners, destroy supplies, confront
    an enemy commander, and similar narrative objectives.
-   [ ] Support triggers tied to reaching, revealing or securing
    locations: ambushes, reinforcements, defensive lines and discoveries.
-   [ ] Provide clear feedback for revealed areas, secured ground,
    expanded deployment zones and available reserves.
-   [ ] Ensure important events remain legible when the camera is
    elsewhere; test subtle alerts or optional camera focus.
-   [ ] Tune travel time so larger maps create meaningful advances
    rather than long stretches of uneventful walking.

**Important distinction:** visibility is not ownership. A unit can scout
an enemy position from a distance, revealing it to the player, while the
ground remains contested and unavailable for friendly deployment until
the army advances and secures it.

**Initial prototype:** use a three-section map and limited reserves.
Test the loop advance → reveal → contest → secure → expand deployment
→ commit reinforcements. Whether the camera automatically focuses on
important events remains an open UX decision.

### Area-of-effect (AoE) damage and multi-target attacks

**Approved design direction to explore:** not every unit should be limited to single-target damage. Give selected units attacks or abilities that can affect multiple enemies, with each attack's shape, reach, target selection and damage distribution matching its role.

-   [ ] Establish reusable support for attacks that affect multiple targets, while keeping single-target attacks as the default where appropriate.
-   [ ] Define distinct AoE patterns as needed: wide melee arcs, cleaves, small-radius impacts, splash around a primary target, lines, cones or other unit-specific shapes.
-   [ ] Define how an attack selects its primary target and determines which additional enemies are caught within its area.
-   [ ] Make damage falloff or secondary-target damage configurable per attack rather than assuming every affected target receives full damage.
-   [ ] Ensure AoE attacks interact correctly with formations, friendly units, obstacles and battlefield positioning; decide separately whether each attack can damage allies.
-   [ ] Add clear visual and audio feedback so players can understand the attack's affected area and distinguish primary from secondary hits.
-   [ ] Test AoE attacks against clustered formations as well as scattered units, and balance their value against single-target damage, attack frequency and opportunity cost.

**Illustrative unit concepts — not finalized mechanics or balance values:**

-   **Knight:** occasionally performs a broad weapon swing that can hit multiple nearby enemies in its arc, rather than every attack being a single-target strike.
-   **Ballista:** deals full damage to its primary target, with a proposed 50% of that damage applied to enemies adjacent to the primary target. Define adjacency/radius and whether the secondary damage is reduced further by armour or other defenses during implementation.
-   Other units may receive AoE attacks where they reinforce the unit's identity; do not give every unit AoE merely for variety.

Exact attack patterns, proc frequency, cooldowns, damage ratios, friendly-fire rules, target limits and visual effects remain open for prototyping and balance.

### Physical interactions and formations

-   [ ] Design and implement mass and push resistance.
-   [ ] Design and implement physical pushing / displacement.
-   [ ] Introduce formation cohesion or structural integrity.
-   [ ] Implement formation-breaking conditions.
-   [ ] Support flanking interactions.
-   [ ] Test large-unit interactions against disciplined formations.

**Design principle:** size alone should not determine battlefield
dominance. A Colossus may push a Knight Phalanx slightly without
immediately breaking or scattering it. Formation discipline, mass,
positioning, damage and attacks from multiple directions should
interact.

Potential shared concepts to investigate:

-   Body mass.
-   Push strength.
-   Push resistance.
-   Formation cohesion.
-   Displacement recovery.

### Global melee attack-range experiment

- [x] Increase configured attack ranges for all melee units by 15%.
      Ranged-unit ranges remain unchanged. Reported examples: standard
      melee range 18 → 20.7, Ravager 14 → 16.1, Warden 36 → 41.4, and
      Human Slave 8 → 9.2.
- [x] Keep movement speed, body size and formation spacing unchanged.
      Combat engagement, target search and formation contact use the
      updated `attack_range`.
- [ ] Continue evaluating battlefield overlap and melee spacing in
      actual battles. Watch for units engaging at visually awkward
      distances or formations stopping earlier than intended.

### Melee navigation, target approach positioning and congestion

**Previous real-time workstream (15 December 2026; no longer the immediate project priority):** improve melee navigation when a designated enemy is positioned behind or within a tightly packed group. In current battles, attackers can struggle to reach such targets and repeatedly attempt to push/walk through intervening soldiers, producing prolonged shuffling and congestion. The issue is especially noticeable when the designated target is close to other units.

**Investigation first — no implementation assumptions yet:**

-   [ ] Inspect how melee units calculate movement destinations while pursuing a target: enemy centre, attack position, formation slot, or another reference point.
-   [ ] Inspect current collision separation, local steering, obstacle avoidance, detour sampling, waypoint smoothing and stall recovery.
-   [ ] Reproduce direct Attack orders against enemies positioned behind and within dense formations, including targets surrounded by both friendly and hostile soldiers.
-   [ ] Determine whether attackers are blocked by friendly units, hostile units, or both, and whether multiple attackers pursuing one target amplify congestion.
-   [ ] Determine whether units can distinguish temporary blockage from a genuinely unreachable target.
-   [ ] Trace shared and distinct movement paths for individual orders, formation orders, Disciplined units and Flexible units.
-   [ ] Identify the smallest architectural improvement before changing movement code.

**Potential approaches to compare during the investigation:**

-   [ ] Local steering and obstacle avoidance around moving soldiers.
-   [ ] Selecting viable attack positions around the target rather than navigating to its centre.
-   [ ] Dynamic local pathfinding around moving units.
-   [ ] A hybrid approach combining target approach-position selection with lightweight local steering.
-   [ ] Evaluate route/position scoring using travel distance, obstruction, occupancy, reachability and available weapon range.
-   [ ] Avoid recalculating destinations every simulation tick if that would cause oscillation; define when a chosen approach point should be reconsidered.

**Behavioural requirements and guardrails:**

-   [ ] A unit should seek a reachable position from which it can attack, not treat the enemy's centre as the only valid destination.
-   [ ] A unit pursuing a direct Attack order must retain exclusive target semantics: navigation may route around intervening units, but it must not attack another enemy while the designated living target remains valid.
-   [ ] Do not solve congestion by allowing ordinary infantry to push through other soldiers as though they were passable.
-   [ ] Consider how multiple attackers distribute themselves around available attack positions instead of forming a queue behind one another.
-   [ ] Preserve sticky target assignments, engagement capacity behaviour, formation doctrine and order persistence.
-   [ ] Preserve Move and Defend order semantics; do not unintentionally change ranged-unit movement or target selection.
-   [ ] Keep the first solution local and lightweight unless the investigation demonstrates that a broader navigation system is necessary.
-   [ ] Treat mass-based exceptions (for example Giants or Colossi pushing through congestion) as a separate future design decision, not a default pathfinding shortcut.

**Regression and field validation:**

-   [ ] Test a single attacker reaching a target behind a line of blockers.
-   [ ] Test a target embedded in a dense enemy formation.
-   [ ] Test friendly blockers, hostile blockers and mixed blockers.
-   [ ] Test several attackers converging on one target and verify they do not endlessly push against one another.
-   [ ] Test a moving target and moving blockers so route updates remain stable.
-   [ ] Test target death/invalidity during a detour and confirm the Attack order clears normally.
-   [ ] Verify exclusive Attack targeting remains intact while navigating around other enemies.
-   [ ] Verify Disciplined/Flexible formations, individual overrides, Move, Defend and ranged units retain their existing behaviour.
-   [ ] Run large-scale performance tests if the chosen approach adds per-unit route or candidate-position evaluation.

**Design goal:** a short, sensible detour around a crowded formation is preferable to repeatedly trying to occupy blocked space. The navigation system should find a practical attack opportunity while leaving combat target selection authoritative and unchanged.

**Latest implementation report (16 December 2026):** Cursor implemented a blocked-approach contact-position solution. A clear straight approach remains unchanged; when another soldier blocks the approach, melee pursuit selects a contact point around the target at weapon reach and temporarily enables enemy-aware local steering, excluding the designated target and same-formation soldiers. The selected point is stored relative to the target and reconsidered under defined conditions. Cursor reports coverage for single and multiple attackers, three-body blocker walls, Disciplined/Flexible behaviour, ranged attacks, Defend, target death and related cases; full suite: **1,999 checks, 0 failed**. Cursor notes this is local steering rather than full routing through deep formations, and dense crowds may still cause stalls. Keep this implementation as completed work in the previous branch; do not spend further effort extending it until the new tactical prototype is assessed.


### Weight-driven combat and presentation

**Approved design direction:** a unit's physical weight, mass, equipment and anatomy should matter both in combat interactions and in visual presentation. Weight should be communicated through movement, impacts, recovery and death, not merely through scale or damage numbers.

-   [ ] Establish reusable unit properties or presentation profiles for mass/weight, push strength, push resistance and recovery behaviour; coordinate these with the physical-interaction system rather than creating a disconnected animation-only system.
-   [ ] Make acceleration, deceleration and changes of direction reflect a unit's mass and movement type. Heavy units should generally take longer to build or shed momentum; mounted units should have movement appropriate to their mount.
-   [ ] Make hit reactions reflect the force received relative to the target's mass, armour, stance and resistance. A light soldier may stagger or be displaced substantially, while a Giant may barely react to a minor hit.
-   [ ] Separate the visual hit reaction from actual simulation displacement. The simulation determines whether and how far a unit is pushed; presentation communicates recoil, stagger, bracing and recovery.
-   [ ] Design dedicated impact/collision presentation for significant attacks and interactions, including cavalry charges, trample and large-unit collisions. Treat these as later combat-presentation work, not a requirement to finish every unit's basic animation set.
-   [ ] For charge impacts, coordinate attacker and target presentation: target hit reaction and displacement, attacker recoil or follow-through, and appropriate recovery/transition back to movement or combat.
-   [ ] Make death and collapse reflect the unit's mass, equipment, anatomy and any mount or crew relationship. Heavy bodies should fall and settle with convincing weight; mounted units should have the mount and rider respond as one connected event where appropriate.
-   [ ] Explore weight-appropriate footfalls, landing effects, dust, ground disturbance and sound as reusable presentation layers.
-   [ ] Ensure presentation remains readable and does not imply displacement, damage or collision outcomes that the simulation did not produce.

Examples to guide the design, not finalized rules:

-   Light infantry can react quickly and be displaced more readily.
-   Heavily armoured infantry can stagger more slowly and recover with deliberate effort.
-   Cavalry movement and impacts should account for the combined horse-and-rider unit; a charge may push through light infantry, lose momentum against heavier targets or be stopped by something enormous.
-   Giants should convey enormous momentum and mass, and smaller attackers should not easily move them.

Keep this principle reusable across the roster. Exact values, formulas, animation timing, collision rules and effects remain to be prototyped.

### Unit-specific impact reactions and knockback

**Approved design direction:** use a shared impact-resolution foundation while allowing each unit type to express hits through its own animation, displacement response, stagger and recovery. A universal hit animation or identical knockback response should not erase unit personality.

-   [ ] Build on the separation between simulation displacement and visual hit reaction described above; do not encode actual knockback distance solely in an animation sheet.
-   [ ] Let attack/impact strength determine whether a hit causes only a reaction, a stagger/interruption, physical displacement, or a combination of these.
-   [ ] Make displacement depend on the impact relative to the target's mass, resistance, armour/stance and relevant attack properties.
-   [ ] Give unit types distinct reaction profiles and, where useful, distinct animations. Examples: a Scumbucket may recoil while clutching its bucket; a Slimebug may fall onto its backside; a Hobgoblin may stagger behind its shield; a Giant may barely react to a minor hit.
-   [ ] Define stagger separately from displacement: a unit may be interrupted or briefly lose its action without being pushed a significant distance.
-   [ ] Define recovery behaviour so the unit transitions back into movement, attacking or formation behaviour cleanly.
-   [ ] Support impact-specific exceptions and resistance rather than assuming every attack produces the same result on every target.
-   [ ] Keep animation, displacement, stagger and recovery coordinated so presentation never implies a stronger gameplay result than the simulation actually resolved.

**Illustrative Scumbucket response:** retain the generated hit-reaction animation in which he becomes startled and clutches his bucket. For sufficiently heavy impacts, pair that reaction with a separate short backwards slide/knockback. The slide is a simulation/presentation displacement result, not movement that must be baked into the hit animation. Ordinary hits need not cause displacement.

Exact impact thresholds, distances, interruption durations, resistance rules and per-unit animation choices remain to be prototyped.

### Ranged attacks and projectile presentation

**Approved design direction:** ranged character animations communicate the firing action, while projectile creation, travel and impact are handled independently. This should be a shared configurable foundation for all ranged units, not a Ballista-only exception.

-   [ ] Identify and document the projectile release frame/event for every ranged attack animation.
-   [ ] Trigger projectile creation independently from the character animation, using the configured release frame/event rather than hardcoding timing into unit-specific logic.
-   [ ] Keep projectile movement, collision and impact resolution independent of the firing animation so the character can complete its recovery animation while the projectile remains in flight.
-   [ ] Allow an attack animation to define multiple release events when an attack launches more than one projectile.
-   [ ] Build a reusable trajectory layer using a launch position, destination/target position, flight duration and configurable arc/gravity parameters.
-   [ ] Make trajectory height and flight duration respond to travel distance where appropriate: shorter shots can use shallower arcs, while longer shots can use higher/longer trajectories.
-   [ ] Account for target movement where appropriate so projectiles can travel toward a valid predicted or updated target position rather than always aiming at a stale location.
-   [ ] Give each projectile a configurable profile for relevant properties such as speed, visual scale, mass/weight and impact force. Keep mass distinct from speed; a heavy projectile can still travel quickly.
-   [ ] Add special projectile behaviours only when a unit requires them, such as viscous movement, homing, bouncing, splitting or distinctive trails. Do not build every special behaviour into the initial shared system.
-   [ ] Keep projectile collision, impact effects and resulting damage/displacement separate from the character's firing animation.

**Illustrative projectile identities — not finalized physics or balance rules:**
-   Scumbucket sludge: a lobbed, irregular glob with a heavier/viscous feel and an appropriate splatter on impact.
-   Archer arrow: a relatively direct ballistic arc.
-   Crossbow bolt: fast and comparatively flat.
-   Ballista bolt: heavy and powerful, with a more pronounced trajectory/drop over distance.
-   Witch spell: unit-specific magical travel behaviour.
-   Dragon fireball: potentially curved or homing if that behaviour suits the eventual design.

Use convincing, readable trajectories rather than a detailed physics simulation. Exact formulas, projectile profiles, release timings, target-leading rules and special behaviours remain to be prototyped.

### Obstacles

-   [ ] Define logical obstacle geometry independently of scenery.
-   [ ] Add collision and movement constraints.
-   [ ] Add obstacle-aware pathfinding / routing.
-   [ ] Add destructible obstacles where appropriate.
-   [ ] Design cover mechanics.
-   [ ] Handle formation interactions with obstacles.
-   [ ] Make AI obstacle-aware.

**Known current state:** environment obstacle data and visual blockouts
exist, but the battle simulation does not currently use obstacles for
collision, pathfinding, cover or destructibility.

### Hazard awareness and avoidance
### Unit behavioural identity and tactical AI

**Approved design direction to prototype:** distinguish units through
behaviour and battlefield decisions as well as stats, equipment and
animations. Prefer reusable AI capabilities with family- and unit-specific
configuration or exceptions over wholly separate AI implementations.

#### Shared ranged-unit threat response

- [ ] Establish a shared threat-response foundation for ranged units.
- [ ] Ranged units should try to maintain their preferred distance from
      pursuers and retreat toward their friendly side when threatened.
- [ ] If retreat toward their own side is blocked or unsafe, evaluate
      lateral escape routes and, if necessary, routes toward or through the
      enemy side rather than remaining trapped.
- [ ] Account for battlefield boundaries, nearby threats, viable routes
      and tactical context when selecting an escape direction.
- [ ] Allow family- or unit-specific exceptions to the shared behaviour.
- [ ] Prototype the Witch exception: at 1 HP, a Witch may burn herself
      and the surrounding ground rather than attempt to flee. Exact
      effects and implementation remain open.

#### Crossbowman special ammunition

- [ ] Give Crossbowmen a special-attack opportunity every 20 seconds.
- [ ] Proposed special ammunition types are fire arrows and poison arrows.
- [ ] The interval creates an opportunity, not a forced shot: respect
      valid targets and firing conditions.
- [ ] Decide later whether ammunition selection is random or
      context/target-dependent.
- [ ] Define selection rules, damage, status effects, durations, visuals
      and balance during prototyping.

Crossbowmen also use the shared ranged-unit threat-response behaviour.
Their greater range and slower movement should inform preferred
engagement distance and positioning.

#### Flanking capability

- [ ] Add reusable active flanking behaviour to the AI.
- [ ] Units configured to flank should deliberately seek routes and
      positions that let them attack enemies from the side or rear, rather
      than relying only on incidental positioning.
- [ ] Keep flanking capability separate from flank damage bonuses: a unit
      may seek flanks without receiving bonus damage, and a unit may
      receive a positional bonus without requiring sophisticated
      flanking behaviour.
- [ ] Define target selection, approach routes, flank positions,
      interruption rules and recovery when a flank opportunity disappears.
- [ ] Make flanking work with battlefield geometry, obstacles and other
      movement constraints as those systems are implemented.

#### Warden behaviour

- [ ] Give Wardens active flanking behaviour.
- [ ] Apply a proposed +20% damage bonus whenever a Warden attacks an
      enemy from its side or rear. Keep the positional damage check
      conceptually simple; exact flank-position definitions remain to be
      implemented and tested.
- [ ] Allow individual Wardens to make independent target-selection
      decisions rather than requiring every Warden in a group to share
      one target.
- [ ] When a Warden is not currently engaged or being threatened by an
      enemy, allow it to identify nearby vulnerable/high-priority enemies
      and move to attack them.
- [ ] A Warden should abandon its current target only when the alternative
      represents a greater tactical threat or higher-priority opportunity
      than the enemy it is currently attacking. Do not switch merely
      because another enemy has lower health.
- [ ] Prototype threat scoring, search radius, priority thresholds and
      target-switch interruption rules. These are not finalized.

**Design principle:** unit personality should emerge from understandable
battlefield decisions. Shared systems provide common capabilities;
individual units decide which capabilities they use and may have
distinctive exceptions.


-   [ ] Extend hazard awareness beyond dodging the initial Fire Bomb
    telegraph.
-   [ ] Make soldiers avoid entering persistent Burning Ground where a
    viable safer route exists.
-   [ ] Make soldiers recognise and avoid Poison Clouds rather than
    treating them as harmless space.
-   [ ] Support escape behaviour for soldiers already inside a damaging
    hazard, when a safe exit is available.
-   [ ] Make movement and target-seeking account for active hazard
    areas, not just immediate projectile impact points.
-   [ ] Define how hazard avoidance interacts with formation cohesion,
    objectives, pursuit and narrow routes.
-   [ ] Add tests for entering, crossing, remaining inside and escaping
    hazard areas.

**Observed current behaviour:** soldiers can dodge the initial Fire Bomb
blast, but may subsequently walk into the Burning Ground it leaves
behind. Poison Clouds currently do not cause avoidance. The desired
improvement is persistent, spatial hazard awareness: soldiers should
consider the danger zone while choosing where to move, not merely react
to the initial impact.

**Design guardrail:** avoid making units freeze or abandon combat
whenever a hazard appears. Prefer a safe alternative route or a brief
reposition when practical; allow deliberate risk when no safe route
exists or when tactical priorities justify it. Keep this separate from
projectile-telegraph evasion so both immediate reactions and ongoing
hazard navigation can be tuned independently.

### Environmental immunities, ground clearance and elemental vulnerability

**Approved design direction:** some units should have environmental immunities that follow naturally from their anatomy, equipment or battlefield position, rather than relying only on generic status resistance.

-   [x] Scumqueen and Scumbucket have individual-unit poison immunity in the current implementation.
-   [ ] Extend Scumqueen's protection consistently to toxic environmental damage, including Toxic Pools and Poison Clouds.
-   [ ] Explore a distinct ground-clearance property for units whose bodies or mounts do not physically contact the ground. Scumqueen's floating cauldron is the initial example: ground-bound sludge/toxin hazards should not affect her where the hazard requires ground contact.
-   [ ] Keep ground clearance distinct from toxin immunity. A hovering unit may avoid ground-only hazards without being immune to airborne toxins or direct poison attacks.
-   [ ] Preserve Scumqueen's vulnerability to fire. Ground-based fire zones may affect her if their flames can reach the elevated cauldron; define this per hazard rather than assuming all ground effects behave alike.
-   [ ] Consider reusable environmental interaction traits for future flying, hovering, burrowing or elevated units.
-   [ ] Document immunities and vulnerabilities at the individual unit level and ensure gameplay checks and player-facing feedback agree.

**Scumqueen rationale:** she lives in her own toxic filth and rides in a floating cauldron that does not touch the ground. Toxin immunity and protection from ground-contact hazards reinforce her identity, while fire remains a plausible counter. The exact distinction between ground-only and airborne hazards still needs implementation design.

### Per-unit status effects and presentation

**Approved design direction:** status effects are communicated at the
individual soldier level within formations. Affected soldiers change
their behaviour and presentation while unaffected members continue
fighting; formations adapt to the active members that remain.

-   [ ] Establish reusable per-unit visual states/effects for burning,
    freezing, poisoning and future status effects.
-   [ ] Prefer reusable overlays, particles and status-driven presentation
    over separate full animation sheets for every unit/status combination.
-   [ ] Apply effects individually within formations; unaffected soldiers
    continue their normal behaviour.
-   [ ] Make formation movement, cohesion and combat strength respond
    appropriately as individual members become impaired.
-   [ ] Keep gameplay status state authoritative; visuals must communicate
    actual status rather than imply unimplemented effects.
-   [ ] Define each status's rules, duration, stacking, resistance,
    cleansing and counterplay during its own design pass.

### Combat immunity and resistance feedback

**Approved design direction:** clearly communicate when an attack or environmental effect fails because a unit is immune, and explain the relevant immunity where useful.

-   [ ] Add a reusable combat-feedback presentation for immunity events, usable by direct attacks and environmental effects.
-   [ ] Display a brief `IMMUNE` message above the affected unit's health bar when an effect is actually negated.
-   [ ] Where useful, identify the reason with specific text such as `IMMUNE TO POISON` or `IMMUNE TO TOXINS`.
-   [ ] Trigger feedback only when an applicable effect attempts to affect the unit; do not continuously display immunity text merely because the unit stands inside a hazard.
-   [ ] Add a short simulation-time cooldown/throttle so repeated pulses from the same effect do not flood the screen with identical messages.
-   [ ] Keep immunity feedback separate from existing status icons and health-bar presentation; avoid obscuring either.
-   [ ] Distinguish **immune** (no effect), **resisted** (reduced effect/damage) and **blocked** (prevented by a separate defensive interaction) in both logic and presentation.
-   [ ] Ensure fully negated attacks do not produce misleading damage numbers or hit reactions.
-   [ ] Make the presentation reusable for poison, toxins, fire, physical damage and future immunity/resistance types.
-   [ ] Ensure feedback freezes during tactical pause by using simulation time.
-   [ ] Add tests for direct-attack immunity, environmental immunity, reason-specific messaging, repeated-event throttling and the distinction between immunity and partial resistance.

**Example:** when a Scumqueen is standing over a Toxic Pool and a pool pulse attempts to damage her, show a brief `IMMUNE TO TOXINS` message. Do not display it continuously between pulses. A poison projectile that fails to apply poison may similarly show `IMMUNE TO POISON`.

### Weather and surface conditions

-   [ ] Implement weather gameplay effects for rain, snow, ashfall, fog,
    wind and storms.
-   [ ] Use run seed + encounter identity for deterministic weather
    selection and stable retries.
-   [ ] Implement surface conditions such as wetness, puddles, mud, snow
    accumulation and scorching.
-   [ ] Explore water conducting lightning.
-   [ ] Explore wet units taking additional lightning damage.
-   [ ] Ensure weather creates opportunities as well as penalties.
-   [ ] Allow selected bosses to change weather.
-   [ ] Add atmospheric presentation.

**Architecture direction:** keep encounter configuration, environment,
permanent terrain, temporary surface conditions and atmospheric weather
as distinct concepts.

**Known current state:** weather options and presentation-related state
exist, but weather is currently presentation-only. Terrain currently
scales poison duration. Obstacles are not simulation-aware.

------------------------------------------------------------------------

## 4. Future unit roster

These are user-proposed roster and evolution concepts. Detailed stats,
body sizes, recruitment methods, abilities and balancing are not all
finalized. Earlier assistant-proposed numerical stat values are not
approved.

### Wolves

-   2 Wolves → 1 Direwolf.
-   2 Direwolves → 1 Greatwolf.
-   2 Direwolves → 1 Werewolf.
-   Greatwolf and Werewolf are alternative branches.

### Boars

-   3 Boars → 1 Snortbucket.
-   Alternative: 3 Boars → 1 Barb Flinger.
-   3 Snortbuckets → 1 Boarking.
-   2 Barb Flingers → 1 Boar Nomad.

### Elves

-   2 Elves → 1 Spellblade OR 1 Ranger.
-   3 Elf Guardians → 1 Elf Commander (guardian-oriented branch).
-   3 Elf Rangers → 1 Elf Commander (ranger-oriented branch).
-   The two Commander variants should have distinct internal identities
    and different behaviour/stat profiles, even if their display names
    are similar.

### Tinkers / Gnomes

-   3 Tinkers → 1 Experimentician (spelling/name to confirm).
-   6 Experimenticians → 1 Bombardier.
-   4 Experimenticians → 1 Techmagos.
-   Turret/node limits, duration, health, placement and other details
    remain to be designed.

### Centaurs

-   2 Centaurs → 1 Centaur Guardian.
-   2 Centaur Guardians → 1 Centaur Archer.
-   3 Centaur Guardians → 1 Centaur Champion.
-   10 Centaur Guardians → 1 Centaur Khan.
-   Khan aura should not stack with other Khans; exact limit and
    implementation remain to be designed.

### Drakes / Dragons

-   3 Drakes → 1 Adolescent Dragon.
-   5 Drakes → 1 Drake Tender.
-   8 Adolescent Dragons → 1 Dragon.
-   Dragon consumption/healing rules and vulnerabilities need careful
    balancing.

### Hags / Witches

-   4 Hags → 1 Witch.
-   3 Witches → 1 High Witch OR 1 Dark Witch.
-   Charm, fear, explosion and quicksand effects need precise rules
    before implementation.

### Burrow Worms

-   2 Burrow Worms → 1 Adolescent Worm.
-   3 Adolescent Worms → 1 Great Worm.
-   5 Adolescent Worms → 1 Wriggler.
-   Burrowing, acid, consumption and roaming/knockback behaviours need
    detailed design.

### Giants

-   Each Giant occupies **2 capacity slots** against the existing
    40-slot unit-type cap.
-   3 Giants → 1 Colossus.
-   3 Colossus → 1 Giant King.
-   Alternatively, 2 Colossus → 1 Giant Shaman.
-   Giant King and Giant Shaman are alternative branches.
-   Detailed stats and abilities remain open.

### Goblins

**Revised working evolution direction:** this supersedes the former
Grunt → Hobgoblin → Orc concept. Goblins are a grotesque, vicious,
mischievous dark-fantasy faction whose society is built around predation,
pillaging, trafficking, petty status and internal competition. The
Scumbucket branch represents money, debt, bribery and slavery/forced
labour. Handle trafficking and enslavement through grim implication and
narrative consequences rather than graphic depiction.

```text
                         SLIMEBUG
                         /      \\
                        /        \\
                SCUMBUCKET      HOBGOBLIN
                  /    \\             |
                 /      \\            |
           SCUMQUEEN  BUSINESS     CHIEFTAIN
                       GOBBER
```

-   **Slimebug:** basic low-status melee Goblin and menial member of
    Goblin society. The current `slimebug` resource is the renamed Goblin
    Grunt with the same combat stats. Once per combat, at 50% health or
    below, it stops attacking and flees for 5 simulation seconds, away
    from nearby enemies. While it actually moves it drops slime every
    28 px. Each patch has radius 16, lasts 6 seconds, and slows enemies
    who stand in it to 60% move speed for 0.5 seconds, refreshed rather
    than stacked. Those numbers are provisional.
-   **Scumbucket:** ranged Goblin that throws buckets of filth. Narratively
    a creditor/opportunist seeking quick profit. The Scumbucket lineage
    establishes the faction's distinctive big-nosed appearance. He is a
    combat unit in the Goblin family. Provisional stats, not final
    balance: 34 health, attack 6, defense 0, move 70, range 220, holds
    about 150 away, and throws every 1.8 seconds. Against no defense the
    throw deals 6. He is not recruitable. Slimebug → Scumbucket is the
    intended branch, and the quantity and Provisions cost are not set.
-   **Hobgoblin:** tougher melee Goblin armed with a scimitar and a shield.
    He is a combat unit in the Goblin family and uses the shared melee
    strike. Provisional stats, not final balance: 72 health, attack 6,
    defense 2, move 64, range 18, attack speed 1.1. The shared Strike
    adds 10 power, so a hit is 16 before defense, above a Slimebug's 14
    and below a Knight's 17. He is not recruitable. Slimebug → Hobgoblin
    is the intended branch, and the quantity and Provisions cost are not set.
**Scumqueen implementation status (8 December 2026):**

-   [x] Added Scumqueen combat unit with ranged Cauldron Throw.
-   [x] Added reusable per-soldier poison status. Cauldron Throw has a provisional 50% application chance after a successful, non-evaded hit; poison deals 2 damage every 1.0 second for 4.0 seconds. The first pulse waits one full second (four pulses total); defence does not reduce poison damage; reapplication refreshes duration while preserving the pulse clock. These values are balance placeholders.
-   [x] Scumqueen and Scumbucket are poison immune; immunity is per UnitData, not family-wide. Other units, including other Goblins and Human Slaves, remain vulnerable unless individually configured otherwise.
-   [x] Added a reusable placeholder poison mark near the health bar, with simulation-time expiry and redraw on application, refresh and clearing.
-   [x] Added the Scumqueen's death-triggered Toxic Pool using the dedicated cauldron-spill sheet and existing environmental-effect list. Provisional values: 200px radius, 0.8s ease-out expansion from 18% size, 20s duration, 4 damage every 1.0s. First pulse occurs after one second. Damage is flat environmental damage and does not apply the poison status. Snow does not shorten this pool's duration.
-   [x] Toxic Pool is created once at the Scumqueen's death position before battle resolution; only a unit with ID `scumqueen` triggers it.
-   [x] Added three real Human Slave units automatically for every Scumqueen. Slaves are ungrouped, stored by leader/unit IDs, use `data/units/slave.tres` and the existing Human Slave presentation, and are excluded from recruitment, family and population tracking.
-   [x] Implemented Slave escort movement with stable individual slots and an 8px follow dead zone. Current reported Slave speed is 66 world units/s versus Scumqueen 60 (10% faster); a proposed reduction to 63 (5% faster) and a forward-facing triangular formation are pending.
-   [x] Implemented opportunistic Slave combat: 200px engagement radius around their own Scumqueen, 300px maximum pursuit leash, target priorities for threats to the queen and Slave self-defence, and return-to-slot behaviour. Target-claim slack of 80 is provisional. A Slave may defend herself in immediate melee reach without pursuing indefinitely.
-   [x] Improved shared local movement avoidance with sampled travel, a 0.4s moving-blocker lookahead, committed detour side, smoothed waypoints and limited side reversal after a stall. This addresses moving-friendly route jitter; it is shared movement logic, not a Scumqueen-only workaround.
-   [x] Investigated apparent Slave/cauldron overlap with debug collision circles. Collision separation was respected: closest centre gap 58.2 against combined radii 50, leaving 8.2px clearance. The visible cauldron extends roughly 52–55 world units from the Scumqueen's ground point, and her arms reach about 58; Slave artwork also extends beyond its 14px collision radius. Shared draw order contributes to the visual overlap.
-   [x] Completed the Scumqueen collision-footprint/escort-spacing adjustment. The initial overlap/congestion task is considered complete for now; keep observing melee access and visual spacing during future battlefield testing.
-   [ ] After the radius adjustment, visually reassess sprite overlap and consider foot-position-based sprite sorting as a separate presentation improvement. Do not use draw order as a substitute for correct physical spacing.
-   [x] Implemented linked death: when a Scumqueen dies, her Toxic Pool is created first, then only her surviving linked Slaves are quietly killed before battle resolution. Their `unit_died` signal plays the death animation without `unit_damaged`, hit reactions or damage numbers. Already-dead Slaves are skipped; other Scumqueens' entourages remain independent.
-   [x] Visually tested the Scumqueen Field encounter, including three Slaves, poison, Toxic Pool and linked death. The pool appears at her death position before the Slaves' death clips; battle resolution occurs after their alive counts are updated.
-   [x] Restored the original 17-frame Slave death animation and recoloured its blood to a darker rusty brown. The exhaustion-collapse sheet remains unused.
-   [ ] Revisit Slave death playback speed only if further visual testing shows it is needed.

-   **Scumqueen:** evolves from multiple Scumbuckets (exact quantity
    undecided). Sits in a floating bucket of filth and commands broken
    human slaves who fight for her. On death, spreads poisonous filth
    over an area.
-   **Business Gobber:** evolves from multiple Scumbuckets (exact
    quantity undecided). Attacks with a suitcase; each eligible landed
    hit has a 30% chance to Charm an enemy unit for 6 seconds, temporarily
    changing its allegiance so it fights for the Goblins. On expiry it
    returns to its original allegiance. The Bribed handshake indicator
    is the sole Charm marker; no heart or countdown is shown over the unit.
-   **Goblin Chieftain:** 10 Hobgoblins → 1 Goblin Chieftain. High health
    and damage, with an aura that buffs nearby Goblins.

**Scumbucket branch identity and mechanics to explore:**
-   [ ] Develop money, debt, extortion, bribery and opportunistic profit
    as a coherent combat and narrative identity.
-   [ ] Explore Provisions interactions that make this branch distinct,
    such as generating, demanding or spending Provisions through
    battlefield abilities. No specific mechanic is approved yet.
-   [ ] Explore slavery/forced-labour mechanics through the Scumqueen's
    entourage and other suitable narrative or combat interactions.
-   [ ] Define whether slave fighters count toward the unit cap and how
    their deaths, persistence and control work.
-   [ ] Define Business Gobber bribery rules: eligible targets, allegiance
    and AI changes, repeat-bribe handling, boss/special-unit resistance,
    expiration and return to original allegiance.
-   [ ] Define Scumqueen entourage size, behaviour, survivability and
    death handling.
-   [ ] Define Scumqueen death-hazard radius, duration, damage/status
    behaviour and friendly-fire rules.
-   [ ] Decide exact Scumbucket quantities and Provisions costs for
    Scumqueen and Business Gobber evolutions.
-   [ ] Keep the Scumbucket economic/exploitative identity distinct from
    the Hobgoblin/Chieftain brute-force military branch.

### Future milestone: Projectile miss presentation

Approved future direction. This is not a finalized specification, and it is
not part of the poison status work. Exact visuals, lifetimes and mechanics
remain open.

Missed projectiles should produce a visible battlefield impact instead of
vanishing without feedback. The presentation is independent of projectile
damage and other gameplay.

-   **Thrown projectiles.** If a throw misses because its intended target
    moved out of the impact area, it lands at its actual impact position
    and leaves a small ground splatter appropriate to the material. The
    Scumqueen's sludge, for example, would leave a small muddy splatter.
    The same direction applies to Scumbucket throws.
-   **Arrows and bolts.** A missed arrow or bolt continues to its actual
    impact position and embeds in the ground. Its final angle follows the
    impact trajectory.
-   **Reusable configuration.** Projectile impact presentation should be
    configurable, with separate hit and miss effects, a configurable visual
    lifetime, and ground alignment. Impact animations and lifetimes use
    simulation time and freeze during tactical pause. Ground effects and
    embedded projectiles must not accumulate permanently.
-   **Intended coverage.** Archers, Crossbowmen, Scumbuckets, the Scumqueen
    and future siege units. Do not implement this while building poison,
    the Scumqueen's death pool, or her entourage.

**Named Goblin story characters and social hierarchy:**
-   Slimebug is the standard unit type; **Slimebug Smallwade-y** is a
    separate unique named special story character, a minor leader who
    gained status through shamelessly flattering the Chieftain.
-   **The Scapegoat** is a separate Goblin character repeatedly blamed
    for others' failures. He may eventually defect and join the Solace
    army after being abandoned by Smallwade-y; exact name, unit type and
    story events remain open.
-   A female rival Goblin leader is being developed, with a distinctive
    large/bulbous nose, an arrogant and status-conscious attitude, her
    own group/warband and a rivalry with Smallwade-y. Her name and exact
    role remain open.
-   The Goblin Chieftain is the faction's central tribal authority, but
    personality, intelligence and governing style are not finalized.
-   The wider social/military hierarchy and relationships between
    warbands remain open; do not assume named story characters are
    ordinary evolution units.

**Goblin campaign context:** Goblins prey on vulnerable settlements,
pillaging, terrorising and kidnapping children for trafficking. The
player's Reluctant Vessel has a traumatic history involving a Goblin
attack; she later recognises Smallwade-y by a distinctive feature he
does not remember her for. Keep the assault off-screen and non-graphic.
The unknown army that destroyed her home remains a separate unresolved
mystery; do not assume it is connected to Goblins or the player's
imprisonment.

### Existing related creature concepts

-   Wolf: Stalker + Monstrosity; wounded-target preference; Leap and
    Bite.
-   Boar: bipedal boar creature; prior concept included Bite with
    healing on kill.
-   Brute: Colossal + Monstrosity; Trample archetype; physical-contact
    displacement is a future mechanic.
-   Recruitment methods for Wolves, Boars and Brutes remain unresolved.
-   Beasts are a separate family from Goblin units.

------------------------------------------------------------------------

## 5. Counters and balancing

**Approved design direction:** document strengths and vulnerabilities at
both family level and individual unit-type level.

-   [ ] Create a Family Matchup Matrix.
-   [ ] Document each family's strengths and vulnerabilities.
-   [ ] Document each individual unit's strengths and vulnerabilities.
-   [ ] Explain why each counter works.
-   [ ] Distinguish hard counters, soft counters and situational
    counters.
-   [ ] Include limitations and counterplay.
-   [ ] Communicate this information in recruitment descriptions and
    unit inspection.
-   [ ] Display relevant matchup information in Army Management.

Known proposed relationship:

-   Dragons are vulnerable to Giants.
-   Giants are proposed to be effective against Dragons.

Do not assume all counters are simple bonus damage. They may emerge from
reach, armour, formation interaction, positioning, abilities or other
mechanics.

**Player-facing principle:** a player should be able to inspect a unit
and understand what it threatens, what threatens it, and why.

------------------------------------------------------------------------

## 6. Evolution discovery and campaign-gated progression

**Approved design direction:** unit evolutions and significant upgrades
should generally be earned through campaign events rather than appearing
as automatically available recipes. Battles, quests, NPCs, discoveries
and narrative events can unlock access to training, technology or
specialist knowledge.

Keep two steps distinct:

1.  **Discover/unlock an evolution:** a campaign event grants access to
    the training, technology, knowledge or tradition required for it.
2.  **Perform the evolution:** the player chooses to spend the required
    source units and Provisions to carry it out, subject to the normal
    evolution recipe and capacity rules.

An unlock does not automatically transform the player's army or grant
free destination units. It makes the evolution available as a new
option. This preserves the strategic choice of whether to sacrifice
existing soldiers and resources for the new capability.

### Example unlock concepts

-   **Footman → Knight:** after an early campaign battle, an old knight
    in the town offers to train the player's Footmen. This unlocks the
    Knight evolution; the player must still provide the Footmen and
    Provisions.
-   **Knight → Warden:** rescuing a trapped surviving cavalry contingent
    could establish or restore a cavalry tradition and unlock the Warden
    evolution. The rescue is a meaningful campaign event, not merely a
    recipe becoming available.
-   **Archer → Crossbowman:** potentially unlocked by discovering a
    weaponsmith, military workshop or crossbow-making tradition.
-   **Archer → Ballista:** potentially requires recovering siege plans,
    rescuing a siege engineer or completing another rare technology
    quest. Ballista access should feel like acquiring a new military
    capability, not an ordinary early upgrade.

These are illustrative unlock concepts, not finalized encounter scripts
or prerequisites. Exact unlock conditions, recipe costs and availability
remain open.

### Progression design principles
### Solace working roster and evolution tree

**Approved working direction:** the initial Solace military develops from
Footmen into two main branches, with later advanced units and campaign-
discovered epic/legendary evolutions.

- Footman → Archer OR Knight.
- Archer → Crossbowman OR Ballista.
- Knight → Warden OR Justiciar.
- Later in the campaign, introduce epic or legendary units derived from
  the advanced branches: Crossbowman, Ballista, Warden and Justiciar.

Implemented recipes today: Footman → Archer, Footman → Knight (3 Footmen,
the former Veteran ratio and combat stats, on `knight.tres`), and
Knight → Warden (2 Knights). Justiciar is not implemented. Ravager remains
as unit data and is reserved for a future darker-aligned Human faction,
not the current Solace roster. No Solace recipe produces Ravager.

### Solace Justiciar and Ordo Verus

-   The Justiciar belongs to **Ordo Verus** (working meaning: Order of
    Truth), a religious order serving the forgotten god associated with
    Solace. The deity, doctrine and iconography remain open.
-   The original Justiciar begins as a lone, distrusted outsider whose
    faith is rejected by the Solace army. During a defining battle he
    proves himself; the troops accept him and his faith, triggering an
    army-wide buff. Additional Justiciars become available afterwards.
-   **Divine Zeal / Divine Healing:** each landed attack converts 20% of
    actual health removed into a shared healing pool for up to 5 nearby
    wounded allies. Current range is 350px; the Justiciar is excluded.
    A brief gentle-heal visual and green heal number appear on every
    living friendly unit in range, including full-health allies (shown
    as +0); actual HP restoration is still limited to wounded allies.
-   **Reckless Zealot:** actively seeks combat and does not retreat
    simply because his health is low.
-   **Last Testament:** automatically activates below 30% health and
    grants a 150-HP barrier for 6 seconds. He resumes combat after the
    brief activation pose. The barrier absorbs incoming melee, ranged
    and AoE damage and prevents hostile status effects. If it breaks
    before the 6 seconds expire, the Justiciar dies immediately; excess
    damage does not spill into health. If it survives the full duration,
    the barrier disappears and fully restores his health. It can trigger
    again after a 60-second cooldown if he is still below the threshold.
-   Appearance direction: blackened steel, restrained antique gold,
    gold cross/sunburst chest insignia, black shoulder mantle,
    greatsword and small circular shield. Original and recruitable
    Justiciars share the same visual identity.

**Justiciar implementation and presentation status (14 December 2026):**

-   [x] Implemented Last Testament as a 150-HP barrier lasting 6 seconds,
    automatically triggered below 30% health, with a 60-second cooldown.
    Barrier-break damage kills without spilling into health; a fully
    absorbed hit displays gold `ABSORB (amount)` instead of ordinary
    damage text. The barrier has a golden orb status indicator and tooltip.
-   [x] Implemented Divine Healing at 350px range. The healing pool is
    20% of actual health removed and is distributed among up to five
    wounded allies. A green number, including `+0`, and a gentle-heal
    flash are shown for every living ally in range, including those at
    full health. The flash is ground/foot anchored and scaled relative
    to recipient size; continue to visually verify placement in crowded
    battles.
-   [x] Integrated the Justiciar walk loop using sheet cells 8–21.
    Current movement speed is 54, walk animation rate is approximately
    14.914 fps, and stride is 50.69 world units per cycle. Visual scale
    is 0.567; body radius is 20.286; the shadow is 162.288 × 35.88
    source units. The sprite ground offset is tuned to place the boots
    on the shadow. Revisit only if larger battlefield testing reveals
    foot sliding, overlap or navigation problems.
-   [x] Bribed, Blood Frenzy and Last Testament indicators share a
    centred row 8px above the health bar; the row shifts upward when
    burning/poison indicators require a second row.
-   [ ] Revisit the Business Gobber's immediate post-Charm attack
    transition: after a successful Bribe, prevent her from completing
    another attack against the newly charmed unit before she recognises
    the allegiance change. The exact timing/implementation remains open.
-   Exact healing radius/distribution, cast presentation, army-wide
    buff, unlock event and balance remain to be finalized.

The tree is a working roster direction. Exact recipes, unit counts,
Provisions costs, stats, abilities and unlock conditions remain open.
Preserve campaign-gated discovery: unlock the relevant training,
technology or tradition through narrative events before the player spends
source units and Provisions to perform an evolution.


-   [ ] Track discovered/unlocked evolutions separately from evolution
    recipes and available source populations.
-   [ ] Make campaign events the primary way to unlock important new
    training, technologies and military traditions.
-   [ ] Use battles, quests, NPCs, discoveries and narrative choices as
    possible unlock sources.
-   [ ] Keep the actual evolution operation player-controlled and paid
    for with the required source units and Provisions.
-   [ ] Let some unlocks be rare or quest-gated, especially major
    technologies such as Ballista construction.
-   [ ] Explore optional, mutually exclusive or choice-dependent unlocks
    where they create meaningful campaign consequences; do not force
    exclusivity without a clear narrative or gameplay reason.
-   [ ] Ensure unlocks expand the player's strategic options rather than
    automatically making the army stronger.
-   [ ] Communicate why an evolution is available and how it was
    discovered in the campaign and evolution interface.

**Related roster direction:** Alchemist is being considered as its own
future family rather than an Archer evolution. The Archer's provisional
branches are 2 Archers → 1 Crossbowman and 4 Archers → 1 Ballista.

------------------------------------------------------------------------

## 7. Special evolutions and Convergence

Ordinary evolution generally remains within a family. Convergence is an
exceptional, quest/discovery-gated transformation that can consume units
from multiple families and create a special unit or new family.

-   [ ] Design cross-family evolution recipes.
-   [ ] Design quest-gated transformations.
-   [ ] Design new families created through combinations.
-   [ ] Add discovery events and prerequisites.
-   [ ] Design unique legendary transformations.
-   [ ] Ensure the eventual recipe architecture can consume multiple
    source unit types and produce a destination in another family.

Example concept: Orc + Goblin Chief + quest completion creates a special
unit/family.

Do not implement Convergence during the current unit-variety milestone.

------------------------------------------------------------------------

## 7. New direction: card-driven survival combat prototype

**Current preferred direction (16 December 2026):** build a compact,
beautiful 2D survival game with a Slay-the-Spire-inspired card combat
structure, while retaining the project's atmospheric three-quarter
battlefield presentation, lighting, character sprites and animation
assets. Units face off on a staged battlefield and take turns through
cards. There is no free battlefield movement, grid occupancy, pathfinding
or formation simulation in the initial prototype. Target selection and
card effects provide the tactical decisions.

The wider journey remains: travel across maps, uncover who the player
and their companions are, survive difficult encounters, and make
bargains along the way. Keep the mysterious benefactor/goddess and
forgotten-memory story direction available, but do not let campaign
content delay validation of the first playable battle.

### First encounter and combat screen — implemented prototype milestone

- [x] Build the sample encounter with **two Archers and one Knight**
      against **two Hobgoblins and one Scumbucket**.
- [x] Present the encounter on the existing village battlefield using
      the three-quarter camera/presentation, environment art and lighting.
- [x] Stage all six units in readable opposing positions. No free
      movement, pathfinding, grid occupancy or formation simulation.
- [x] Reuse existing unit sprites, attack animations, projectile assets
      and visual effects wherever practical.
- [x] Add a main-menu **Card Battle** entry and launch the encounter from it.
- [x] Build a usable combat HUD in code in
      `scripts/presentation/card_battle_view.gd`: dark top bar with turn,
      energy and both sides' health; village battlefield; combat log; and
      bottom hand with Cancel and End Turn controls.
- [x] Cards display name, cost, faction, printed damage, short description
      and a reason when unavailable. Unplayable cards remain disabled;
      selected cards are highlighted gold.
- [x] Support selection cancellation via Escape, right-click or Cancel.
      Valid targets show the existing target marks.
- [x] Implement Slash targeting: mark the first enemy, then commit on a
      second enemy, or confirm Slash again to use one target.
- [x] Keep the HUD/presentation changes isolated from the authoritative
      rules engine, card definitions, enemy AI and the preserved real-time
      project. Latest report says only `card_battle_view.gd` changed for
      the HUD milestone.
- [ ] Recheck the revised combat-log spacing in the maximized game window;
      the latest offset adjustment was not visually rechecked.
- [ ] Capture and review an in-game screenshot for proportions, card
      readability, battlefield visibility and visual hierarchy.
- [ ] Complete and verify Victory/Defeat screens, including all-enemies-
      defeated and all-player-units-defeated outcomes, restart and return.
      These end states were not reached in the latest manual session.

**Latest manual smoke test:** with seed 1 in a maximized window, the
opening hand appeared; Shoot, Daze and Hamstring played and displayed
damage/status feedback; End Turn ran the enemy turn; a Hamstrung Hobgoblin
did not act; another Hobgoblin played Mental Deficiency; energy refilled
to 3/3 and the hand refilled to five; enemy cards remained hidden; and
Slash resolved against two Hobgoblins for 10 damage each. Remaining cards
showed unaffordable reasons. Prodigal Shot and Flames of Solace were not
drawn, so those plays were not manually verified in that session. Single-
target Slash confirmation is covered by the card-battle tests.

### Card-side architecture and deck lifecycle

**Approved direction:** each side has its own faction-specific deck
because cards should preserve player/enemy identity. Both sides use the
same underlying card schema and rules engine, but maintain separate draw
piles, hands and discard piles. Cards may have unit-eligibility
restrictions. Do not revert to one shared deck or expose the enemy's hand,
draw order or discard pile by default.

- [x] Implement separate player and enemy decks, hands, draw piles and
      discard piles.
- [x] Keep enemy card information hidden; reveal the card name in the
      combat log only when the enemy plays it.
- [x] Implement the deck/hand/discard lifecycle, including reshuffling a
      side's discard pile when its draw pile is exhausted.
- [x] Implement the prototype energy/hand rules: energy cap 3 per side
      turn, no energy carryover, hand limit 5, draw up to 5 cards at turn
      start, and unplayed cards remain in hand. Played cards are discarded.
- [x] Deal opening hands before the first player turn.
- [x] Keep card data and effects resolved through the central
      `CardBattle` rules object; presentation is handled separately by the
      battle view. Do not run the old `BattleSimulation` for card combat.
- [x] Keep `CardBattle` authoritative for health and status effects.
      Presentation plays animations and visual feedback after rules resolve.
- [x] Keep the staged battle's presentation lock from accepting another
      card while the current card's animation/effects are resolving.
- [ ] Add future campaign intelligence/sabotage opportunities that may
      reveal or interfere with enemy cards for a price. This is a later
      campaign feature, not part of the prototype; do not add scouting,
      enemy-card catalogue reveal or sabotage now.

### Turn, targeting and resolution rules

- [x] One turn is one complete side turn: player side, then enemy side.
      The player currently starts first.
- [x] Refresh energy and draw at the start of the side's turn.
- [x] Status durations are measured in the affected unit's own side turns.
- [x] Resolve card damage from explicit printed card values rather than
      deriving it automatically from unit attack/defence stats.
- [x] Use seeded/deterministic random resolution where applicable so
      probability mechanics can be tested reproducibly.
- [x] Multi-target Daze checks use one roll for the entire card: all
      targets are affected by the hit/miss outcome together.
- [x] For Daze misses, spend the card's energy and discard it, but stop
      resolution before damage, Poison, Bleeding, Hamstring or consumption
      of a pending damage buff. A miss does not consume the damage buff.
- [x] Cards targeting all enemies, all allies or the caster require a
      second press to confirm. Single-target cards play when a valid enemy
      is clicked. Slash has its dedicated two-target/one-target confirm
      behaviour described above.
- [ ] Continue reviewing enemy AI's card choice/target priorities through
      manual play; do not reveal enemy hand information to make this easier.

### Implemented card set and current prototype values

These are working prototype values, not final balance. Mark only cards
reported implemented; do not infer that a card is complete merely because
it appears in the earlier design list.

#### Player / Solace

- [x] **Shoot** — Archer; 10 damage, cost 1 (temporary prototype value).
- [ ] **Prodigal Shot** — guaranteed critical hit; +50% damage. It was not
      drawn during the latest manual HUD smoke test; implementation and
      behaviour still need explicit verification.
- [x] **Daze** — Archer attack clip, no projectile and no damage; applies
      Daze to one enemy. The affected unit's next damaging card has a 50%
      chance to miss. Daze persists through skipped turns and non-damaging
      cards, is consumed by the next damaging card whether it hits or
      misses, and is cleared on death. A multi-target card makes one roll
      for the whole card. Current cost is 0 because no cost was specified;
      do not treat that as a final balance decision.
- [x] **Strike** — Knight; 12 damage, cost 2.
- [x] **Hamstring** — Knight; 5 damage, cost 2; melee targets only; 50%
      chance to prevent the target from acting on its next side turn.
      Damage always applies. A successful application is pending until
      the target's next side turn, then prevents that unit from acting for
      that turn. It does not skip the entire enemy side turn. Reapplication
      does not extend it; death clears it. This replaces the earlier
      flavour-only description about movement preventing an attack.
- [x] **Slash** — Knight; two targets for 10 damage each, cost 3. The
      rules suite covers one-target confirmation as well as two targets.
- [ ] **Flames of Solace** — Solace soldiers have a 20% chance to hit the
      enemy twice on each of their next two attacks; cost 3. Not manually
      verified in the latest HUD session because it was not drawn.
- [ ] **Defensive Posture** — Solace soldiers take 10% less damage for
      five turns; cost 2. Not implemented yet. Scope of damage reduction
      (direct card damage versus status damage too) remains to be clarified
      before implementation.

#### Enemy / Goblin

- [x] **Hack** — Hobgoblin; 8 damage, cost 1.
- [ ] **Sand in the Eye** — Hobgoblin; blind selected enemy for one turn;
      cost 2. Not implemented yet.
- [x] **Mental Deficiency** — Hobgoblin; cost 2. Applies Bleeding to
      himself for 3 damage per affected side turn for 3 turns, and gives
      his next damaging card +50% damage. Bleeding and the damage buff are
      independent; the buff persists through skipped turns and
      non-damaging cards, is consumed on a successful damaging card, and
      is not consumed if Daze causes a miss. Multi-target damage bonus
      applies to all targets but is consumed once. Death clears the buff.
      Current implementation uses the existing Sand Throw clip because
      there is no scratch clip.
- [x] **Fling** — Scumbucket; 9 damage, cost 2. The 5% Poison chance is
      the intended design; verify the implementation details during the
      next card-specific audit rather than assuming the chance is tested.
- [x] **Bucket Violence** — Scumbucket; cost 3; each living enemy takes
      5 damage and independently has a 30% Poison chance. Existing sludge
      projectile visuals launch from the spin animation; projectiles are
      presentation-only and carry zero damage because `CardBattle.play()`
      applies card damage once. Dead enemies are not targeted. The attack
      clip release event triggers one projectile per living enemy.
- [ ] **Stir** — Scumbucket; 50% chance for attacks against him to miss
      for one turn; cost 2. Not implemented yet.
- [ ] **Bloody Hands** — Goblins deal 20% increased damage for two turns
      after a unit has been damaged; cost 3. Not implemented yet.
- [ ] **Wicked Thoughts** — lowest-health Goblin avoids a strike by
      moving behind a nearby comrade for two turns; cost 3. Not implemented.

### Implemented status/effect rules

- [x] **Poison:** independent stacks; each stack deals 2 damage at the
      start of the affected side's turn for 3 affected-side turns. New
      applications append stacks rather than refreshing/replacing them.
      Each stack has its own duration/tick. Death clears stacks. Poison-
      immune units still take the card's direct damage but cannot receive
      Poison.
- [x] **Bleeding:** independent stacks; each deals 3 damage at the start
      of the affected side's turn for 3 affected-side turns. Bleeding can
      coexist with Poison; Poison immunity does not block Bleeding. Death
      clears stacks.
- [x] **Hamstring:** 50% application chance on the Knight card; damage
      always applies; successful application skips the affected melee
      unit's next side turn only.
- [x] **Daze:** 50% miss chance on the affected unit's next damaging card,
      with the persistence/consumption rules above.
- [x] **Mental Deficiency damage buff:** +50% to the Hobgoblin's next
      damaging card; one successful card consumes it, including a
      multi-target card. A Daze miss does not consume it.
- [ ] **Blind**, defensive damage reduction, and other planned statuses
      remain unimplemented until their cards are added.

### Presentation and animation approach

- [x] Reuse existing character animation assets rather than requiring
      bespoke full animation suites for every card.
- [x] Use temporary numerical/status feedback where a bespoke animation
      does not exist.
- [x] **Daze:** reuse Archer attack clip; no projectile; show violet
      `Dazed` label above target.
- [x] **Hamstring:** show gold `Hamstrung` label and combat-log/turn
      feedback.
- [x] **Mental Deficiency:** show red `Bleed` and blue `Empowered` labels.
- [x] **Poison/Bleeding:** show green Poison indicators and red Bleed
      labels/damage feedback. Multiple independent stacks are represented
      by multiple indicators/labels as appropriate.
- [x] **Bucket Violence:** use Scumbucket's existing spin and one existing
      sludge projectile per living enemy. Use the existing projectile arc,
      spin, sprite sheet and settle presentation. Resolve each hit/death
      visual on arrival while keeping gameplay damage authoritative in
      `CardBattle` and preventing duplicate damage.
- [x] Make multi-target effects visibly resolve against affected enemies.
- [ ] Add bespoke animation/audio/VFX polish only where playtesting shows
      that current reused assets and feedback are insufficient.

### Combat HUD and UX follow-ups

- [x] Display turn, `Energy N / N`, both sides' health, combat log and
      player's hand.
- [x] Show card name, energy cost, faction, printed damage, short
      description and reason a card cannot currently be played.
- [x] Disable unavailable cards; highlight selected card in gold.
- [x] Support Escape, right-click and Cancel to clear selection.
- [x] Mark valid targets and provide the Slash confirmation interaction.
- [ ] Recheck combat-log/history band spacing after its latest offset
      change in the maximized window; latest report says this was not
      visually rechecked.
- [ ] Inspect a screenshot/in-game capture for overall layout, card
      dimensions, battlefield visibility, contrast and visual hierarchy.
- [ ] Review status-label placement in crowded situations. Dazed, Bleed
      and Empowered were readable together in the reported test, but more
      combinations and overlapping labels still need inspection.
- [ ] Consider improving confirmation cues for cards requiring a second
      press, so the required next action is obvious without adding clutter.
- [ ] Verify Victory/Defeat presentation, restart and return-to-menu flow.

### Test and verification checkpoint

- [x] Card-battle suite: **290 checks, 0 failed** (latest Cursor report).
- [x] Full regression suite: **1,999 checks, 0 failed** (latest Cursor report).
- [ ] Manually verify Prodigal Shot and Flames of Solace when drawn; they
      were not present in the latest test hand.
- [ ] Manually play through a complete battle to Victory and a separate
      battle to Defeat; neither terminal state was reached in the latest
      smoke test.
- [ ] Continue to note the existing full-suite warning about missing
      `blood_pool.png` as unrelated unless investigation shows otherwise.

### Survival journey and campaign direction

- [ ] Retain the journey across maps, gradually revealing the player's
      identity, companions' histories and the larger mystery.
- [ ] Build survival as the central pressure: health, resources, bargains
      and the risk of losing characters should matter between encounters.
- [ ] Explore bargains and offers along the route, with meaningful
      rewards, costs or unexpected consequences. Keep the benefactor's
      true motives mysterious initially.
- [ ] Preserve the mysterious goddess/benefactor and forgotten-memory
      concepts as working narrative directions, not finalized canon.
- [ ] Keep the first milestone focused on validating and refining one
      excellent sample battle before expanding campaign systems.

### Prototype scope and implementation sequence

1. [x] Inspect the current Godot architecture and report reusable,
       adaptable, conflicting and replaceable systems. Investigation was
       completed before implementation; preserve its findings as historical
       context rather than repeating broad scans.
2. [x] Write/settle the initial combat rules: side turns, energy, separate
       faction decks, hand/discard lifecycle, targeting and status timing.
3. [x] Implement the card/deck/energy/targeting/rules framework.
4. [x] Build the staged 3v3 encounter and connect it to the main menu.
5. [x] Add enemy card draws/plays, initial enemy decision-making and
       hidden enemy-card information.
6. [x] Integrate the initial card presentation, including Scumbucket's
       spinning multi-projectile Bucket Violence.
7. [ ] Playtest and refine card balance, readability, terminal states
       and battle pacing. This is the current milestone.
8. [ ] Expand the card pool, characters, encounters and VFX only where
       playtesting demonstrates a need.

### Earlier tactical-grid exploration (superseded for the immediate prototype)

The previous 16 December exploration considered independent units moving
on a square occupancy grid with movement/action point budgets, footprints,
side-based turns, self-preservation AI, permanent death, individual XP
and quest-gated class advancement. Those remain possible future design
ingredients, but the current immediate direction is the staged card
battle above: no free movement or grid is required for the first 3v3
prototype. Revisit grid movement only if later card-combat design
demonstrates a clear need.

- [ ] If revisited, retain the earlier principle that individual units
      should have distinct roles and cooperate through abilities and
      protection rather than mandatory formations.
- [ ] Treat the 6–7-character roster as a longer-term working target,
      not a requirement for the first battle.
- [ ] Treat permanent death, replenishment, individual XP and personal
      advancement quests as campaign systems to design after the combat
      prototype proves fun.

## 8. Campaign and progression systems

### Initial campaign and roster scope

**Earlier campaign scope exploration (not the current prototype target):**
approximately eight core unit families across a ten-map campaign was an
older production target. The current immediate priority is the compact 3v3
card-combat prototype; revisit campaign length and roster breadth only after
its core loop is validated.

- [ ] Define the initial set of approximately eight core families.
- [ ] Plan a ten-map campaign structure and the pacing of family/unit
      introductions.
- [ ] Introduce special units, advanced evolutions and additional roster
      options progressively through battles, quests, NPCs, discoveries and
      other narrative events.
- [ ] Let players encounter unfamiliar units before necessarily gaining
      access to recruit or evolve into them.
- [ ] Prioritise meaningful variety within a focused roster over broad
      family count at launch.
- [ ] Leave room for additional families or roster expansions after the
      initial campaign, without making them a launch requirement.


Outstanding features from the original game vision:

-   [ ] Princess encounter and branching decision (spare or kill).
-   [ ] Consequences and recurring effects of the princess decision.
-   [ ] Royal Heretic and Guardian unit families/rewards.
-   [ ] Narrative encounters.
-   [ ] Additional campaign regions.
-   [ ] More bosses and optional encounters.
-   [ ] Divine summons through sacrificing an entire family.
-   [ ] Relics and global equipment.
-   [ ] Unit-specific equipment.
-   [ ] Persistent unit experience and upgrades.
-   [ ] Inventory and item effects.
-   [ ] Camp healing.
-   [ ] Save/run persistence.
-   [ ] Further campaign failure and progression systems.

The princess encounter is intended to offer two morally ambiguous paths
with different rewards and consequences, not an obviously correct
choice.

------------------------------------------------------------------------

## 9. Presentation, UX, audio and polish

### Post-battle survivor presentation

-   [ ] After victory, keep surviving soldiers visible at their actual
    final battlefield positions during the transition/loading
    presentation.
-   [ ] Give survivors subtle, restrained ambient motion such as
    breathing, lowered weapons and occasional equipment/pose settling;
    avoid requiring elaborate full idle animation sheets for every unit.
-   [ ] Support unit-specific holding/resting presentation where
    appropriate: disciplined formations can remain composed, wounded
    units can appear exhausted or slumped, horses can shift their
    weight, Giants can breathe heavily, and undead can have restrained
    unnatural movement.
-   [ ] Keep this presentation-only; it must not alter combat simulation
    or survivor/casualty results.

### Unit death presentation, bloodstains and explosive deaths
### Solace Warden presentation assets

- [x] Create the mounted Solace Warden base illustration, with heavier rider armour, armoured horse, integrated forearm shield and deep-green livery.
- [x] Create Warden trot, gallop, lance-charge, idle and hit-reaction animation sheets.
- [ ] Create the Warden death animation, with the horse and rider collapsing as a connected mounted unit and the combined weight of horse, rider and armour communicated convincingly.
- [ ] Integrate the Warden artwork and animations into Godot.
- [ ] Prototype movement transitions between trot and gallop, with gradual acceleration as a later nice-to-have.
- [ ] Later, develop dedicated charge-impact presentation that coordinates the Warden's follow-through/recovery with the target's hit reaction and actual simulation displacement. Do not treat the existing lance-charge movement animation as the complete impact interaction.

### Goblin Scumbucket presentation assets

- [x] Create and approve the Scumbucket base character design, preserving the green Scumbucket lineage identity and distinctive large-nosed appearance.
- [x] Create Scumbucket idle, walk and attack animation sheets.
- [x] Create a Scumbucket hit-reaction animation in which he becomes startled and clutches his bucket; use this as the unit's reaction presentation, with heavy-hit sliding/knockback handled separately by the impact system.
- [x] Create the Scumbucket death animation, including an appropriate final pose and bucket/sludge presentation. Seventeen frames are on disk, ending with him on his back beside the spilled bucket.
- [ ] Create a separate painted sludge projectile asset. The prototype draws a placeholder blob, shadow and impact splatter. The attack sheet still contains its own splosh on frames 11–13.
- [x] Verify and document the sludge release frame. Attack frame 11 is the first frame where sludge leaves his hand. Frames 12 and 13 stay in the attack sheet as the throwing splosh. The sprite emits one release there, and the simulation timer matches 10/11 seconds if no view is playing.
- [x] Integrate the Scumbucket artwork and animations into Godot through the shared unit presentation. Scale 0.44, ground offset 119, shadow 58 by 20 offset (-24, 2), stride 39 at 9 fps. A retreat plays that walk cycle in reverse. Idle is 13 frames at 8 fps, walk 13 at 9, attack 13 at 11, hit 13 at 14, and death 17 at 24. The comparison scene places him beside Knight and Slimebug. The combat unit is `data/units/scumbucket.tres`; presentation tuning was not changed for that.
- [x] Integrate a reusable projectile flight, demonstrated with Scumbucket sludge. Direct shots stay straight. Arcs separate ground position from visual height. Impact deals a provisional 6 damage once and leaves a 22 px slime patch for 4 seconds. Arc height 72, launch height 46, flight 0.7 seconds. Archer arrows are unchanged. Other projectile types are not configured.
- [x] Field Scumbucket as a Goblin ranged soldier on the shared ranged movement. He holds about 150 away, backs off when crowded, and throws `data/projectiles/sludge.tres` from attack frame 11. The development trial `goblin_field` places a Knight, Slimebugs, and Scumbuckets against Slimebugs. No evolution recipe or cost was added. Scumqueen and Business Gobber are not implemented.
- [x] Field Hobgoblin as a Goblin melee soldier on the shared strike. Provisional stats: 72 health, attack 6, defense 2, move 64, range 18, attack speed 1.1. Presentation scale 0.414, ground offset 124, shadow 112 by 28 offset (4, 3), stride 72 at 9 fps. Idle is 9 frames at 8 fps, and attack, hit and death are 13 frames. The development trial `hobgoblin_field` places Hobgoblins and Slimebugs against Knights and Slimebugs. No evolution recipe or cost was added.

### Goblin Slave and Slimebug presentation assets

- [x] Create the Human Slave character animation sheets for the
      Scumqueen's entourage.
- [x] Create and approve the Slimebug character artwork and animation
      sheets.
- [x] Integrate the Human Slave artwork and five animation clips into Godot.
- [x] Add `data/units/slave.tres` and spawn three real, ungrouped Slave
      battle units for each Scumqueen; record ownership by unit IDs.
- [x] Implement escort movement, opportunistic melee combat and the
      200px engagement / 300px leash behaviour.
- [ ] Implement linked death when the associated Scumqueen dies.
- [x] Integrate the Slimebug artwork and animations into Godot through
      the shared unit presentation. Idle, walk, attack, hit and death
      are configured. Beside the Knight at scale 0.5, Slimebug uses
      scale 0.36, ground offset 107, and a 30 px walk stride at 9 fps.
- [x] Validate the Slimebug's 50%-health flee behaviour and five-second
      slime trail. Flee is once per combat and uses the normal move step.
      Patches are distance-based (28 px, radius 16, 6 s). Enemy slow is
      provisional: 60% speed, 0.5 s linger, no stacking. The ground mark
      is drawn by the existing hazard canvas and fades with the patch.

### Goblin Shaman presentation assets

The playable caster is the Goblin Shaman. Goblin Chieftain remains the name of a future legendary unit and is not this character.

- [x] Create the Goblin Shaman character artwork and core animation
      set. The working design is a tall, lean, feral-but-regal Goblin
      with a large axe for melee combat and three strung-together skulls.
- [x] Create and integrate the skull-raising magical cast animation,
      named **Invocation**. The Blood Pool activates at the dripping-skull
      moment (frame 19 of 21 at 10 fps).
- [x] Integrate the Shaman artwork and animations into Godot.
- [x] Replace the original falling-rain presentation with an animated
      blood pool using `assets/animation/blood_rain/blood_pool.png`.
      The sheet is 1280×1280: 5×5 cells of 256×256, with 21 populated
      frames played in row-major order at 8 fps.
- [x] Centre the pool beneath the Shaman, follow his movement, render
      it on the ground behind units and health bars, use 50% opacity, and
      advance it using simulation time so tactical pause freezes it.
- [x] Implement Blood Frenzy as a +5% attack-speed aura with a 250 px
      radius. The Shaman does not receive his own bonus; eligible nearby
      allies do. The bonus is suspended during Blood Ritual and resumes
      when the cast ends.
- [x] Replace the ground-ring aura presentation with a glowing dagger
      indicator above the Shaman, in the shared overhead status row
      (approximately 50 px tall and 8 px above the health bar). It is
      visible while the Shaman is alive and the aura is active, and hidden
      during Blood Ritual and on death. Its tooltip is **Blood Frenzy Aura**:
      "Emitting an aura that increases the attack speed of nearby allies by
      5%." It has no Alt-expanded details.
- [x] Preserve the plain dagger indicator on buffed allies, with the
      existing "Attack speed increased by 5%." tooltip and Alt details.
- [x] Update Dark Root Burst presentation: the original root remains
      behind each target; pixels overlapping the target's current sprite
      silhouette are redrawn at 37.5% opacity using the same animation
      frame, scale and position. The root and overlap overlay were moved
      10 px downward together so the base sits just beneath the target's
      feet. Per-target masks and normal depth sorting are preserved.
- [ ] Polish the Shaman's Death animation to preserve the blood-from-
      the-eyes detail established by Invocation.

### Knight animation integration and verification

- [x] Create the Knight character artwork and core animation sheets.
- [x] Integrate the Knight presentation resource while retaining its
      established visual scale and ground anchor.
- [x] Verify all five clips in-game: Idle, Walk, Attack, Hit and Death.
- [x] Slow the Knight's Walk animation to give him greater weight and
      presence while preserving movement/animation cadence synchronisation.
- [x] Verify attack contact timing, hit behaviour, death completion and
      final-pose handling; compare battlefield scale against Footman,
      Slimebug and Hobgoblin.

### Recent combat-feedback presentation updates (14 December 2026)

-   [x] Position status indicators in a centred row 8px above each
    unit's health bar. When burning/poison indicators occupy a second
    row, shift the primary row upward to avoid overlap.
-   [x] During Last Testament, show gold `ABSORB (amount)` instead of
    ordinary damage text when the barrier fully absorbs a hit. A hit
    that breaks the barrier kills the Justiciar and does not spill
    excess damage into health.
-   [x] Remove the extra heart and countdown display from charmed units;
    the Bribed handshake is the sole Charm indicator.

### Per-unit visual scaling and sprite integration

**Approved presentation requirement:** imported spritesheets may share
the same source canvas dimensions without implying that every character
should appear at the same in-game size. Establish each unit's visual
scale independently while preserving a consistent ground anchor.

- [x] Inspect the existing sprite import, animation and rendering
      pipeline before choosing where per-unit scale configuration belongs.
      The shared path is `UnitPresentation` plus `UnitBattleSprite`.
      Units without a presentation resource keep the placeholder circle.
- [ ] Establish a baseline in-game visual size using the Solace Footman.
- [x] Add configurable per-unit visual scale and ground-anchor/offset
      settings; keep source spritesheets unchanged. Knight, Slimebug and
      Scumbucket each have a `data/presentation` resource. Knight uses the
      previous battlefield values. Slimebug is tuned smaller: scale 0.36,
      ground offset 107, shadow 120 by 36 offset (-6, 3), stride 30 at 9 fps. Scumbucket
      stands between them: scale 0.44, ground offset 119, shadow 58 by
      20 offset (-24, 2), stride 39 at 9 fps. His head sits near the Knight's shoulder.
      Shadows are still ellipses, sized to each stance, and a texture can replace one later.
      Hobgoblin stands between Scumbucket and Knight: scale 0.414, ground offset 124,
      shadow 112 by 28 offset (4, 3), stride 72 at 9 fps.
- [ ] Explore silhouette-based unit shadows. The current per-unit procedural ellipses are an interim solution. Investigate generating rough character-shaped silhouettes from sprite alpha masks or using custom shadow textures. Shadows should better communicate each unit's body shape and ground footprint while remaining visually stable during animation.
- [ ] Compare units side by side in the actual battlefield and tune
      their relative visual sizes for silhouette, readability and
      believable proportions.
- [ ] Keep visual scale separate from gameplay body radius, collision
      footprint and engagement spacing. Change those gameplay values
      only when the unit's actual physical footprint warrants it.
- [ ] Record and validate final scale settings for each integrated unit.
- [ ] Test that scaling does not cause foot sliding, ground penetration,
      floating, animation jitter or inconsistent positioning between
      animation states.
- [ ] Tune the remaining roster the same way: add a presentation
      resource and frames, without new per-unit presentation code.
      Scumbucket's sludge throw is wired through this foundation. Other
      units still need their own presentation resources.

### Solace Ballista presentation assets

- [x] Create a compact, two-crew Solace Ballista base illustration.
- [x] Create Ballista movement, attack, idle, hit-reaction and death
      animation sheets.
- [x] Establish distinct crew roles in presentation: the upper crewman
      operates the firing mechanism, while the lower crewman handles the
      winding/stabilising work.
- [x] Use the final frame of the Ballista death animation as its static
      battlefield wreck; no separate wreck illustration is required.
- [x] Integrate the Ballista artwork and animations into Godot through
      the shared unit-presentation pipeline. The Ballista has idle, walk,
      attack, hit and death clips; the death clip's final frame is used as
      the static wreck state.
- [x] Configure the Ballista's projectile release through the ranged
      projectile system. The firing animation releases on its configured
      event/frame, independently of projectile travel and impact.
- [x] Add the Ballista projectile profile and combat integration:
      720 logical px/s projectile speed, 56px arc height, 800px attack
      range, 250px preferred distance, 4s cooldown, and a 125px splash
      radius. These are current working values, not necessarily final
      balance.
- [x] Implement primary-target damage and reduced splash damage to
      eligible nearby enemies, preserving friendly protection and the
      existing combat damage pipeline.
- [x] Integrate the lodged bolt and transient impact-cloud presentation.
      The bolt remains independently of the transient dust animation.
- [x] Add wheel-dust emitters for both wheels, triggered during movement
      rather than while the Ballista is stationary and firing.
- [x] Enlarge the foreground/near wheel by 18% and lower it by 4 source
      pixels across all 48 frames in idle, walk, attack, hit and death.
      Update the Ballista presentation ground offset to 105 and the near-
      wheel dust anchor to match the revised artwork. The rear wheel,
      chassis and crew remain unchanged.
- [ ] Fix near-wheel dust visibility in the actual battle scene. The
      far-wheel puff is visible, but the near-wheel puff is still obscured
      by the foreground tire. Adjust its presentation/depth and spread so
      dust visibly emerges around the tire without making it appear to
      float over the wheel. Keep the far-wheel effect working.
- [ ] Add persistent impact remnants around each lodged Ballista bolt.
      Keep the current impact cloud transient, then leave a small static
      scatter of dirt/rocks around the bolt's ground-entry point. Remnants
      should remain for the rest of that battle, be independently created
      for each impact, sit on the ground layer beneath units, and clear
      on battle restart/teardown. Verify at normal gameplay zoom.
- [ ] On a Ballista hit, combine the target's hit reaction with separate
      knockback/displacement. The proposed direction is heavy directional
      knockback on the direct-hit target and lighter directional knockback
      on splash victims, with displacement reduced by unit size/armour.
      Exact values and implementation remain undecided; do not implement
      until the current visual follow-ups are complete.
- [ ] Clean up the small stray white line in the Ballista idle sheet
      during sprite processing if it remains visible.


-   [ ] Add a reusable bloodstain presentation system that can be
    layered separately from character animation. Control stain shape,
    colour, opacity, placement and appearance timing independently of
    the sprite sheet.

-   [ ] For the Solace Footman, show a restrained dark rust-red stain
    spreading across the abdominal area of his off-white tabard as he
    collapses, with a small irregular ground stain beneath his face-down
    corpse. Avoid bright-red sprays, airborne droplets and cartoon-like
    splashes.

-   [ ] Keep ordinary death animations focused on the unit's distinct
    collapse, dropped equipment and final corpse pose; do not require
    PixelLab to generate blood effects as part of every death sheet.
-   [ ] Apply the weight-driven presentation principle to death animations
    across the roster: account for body mass, armour, anatomy, equipment
    and mounts/crew relationships when designing collapses and final
    settling poses.

-   [ ] Create a separate explosive-death variant for each unit type,
    with a visual treatment appropriate to that unit's body, equipment
    and theme.

-   [ ] Treat explosive deaths as distinct, relatively rare death
    variants rather than replacing ordinary deaths. Use unit-specific
    poses and silhouettes, with reusable particles, debris and
    blood/magical effects where appropriate.

-   [ ] Keep bloodstains, explosive effects and corpse presentation
    cosmetic; they must not change combat simulation, damage, casualties
    or targeting.

-   [ ] Consider environmental interaction with persistent bloodstains
    later, such as rain washing or dispersing them and snow partially
    covering them.

-   [ ] Improve Army Management and preparation UX.

-   [ ] Hide preparation UI while dragging a unit so the battlefield is
    not obstructed.

-   [ ] Fix formation picker remaining open when its family is
    collapsed.

-   [ ] Make formation options appear on hover over a unit row, whether
    or not that unit type is currently deployed; hovering should
    preview/select formation options without requiring deployment first.

-   [ ] Separate click-to-select from drag-to-deploy in the preparation
    roster: a click selects the unit type but does not place it on the
    battlefield; an intentional drag-and-drop performs deployment.

-   [ ] Ensure clicking or selecting a unit does not accidentally
    trigger deployment, and preserve existing deployment limits and
    formation assignment behaviour.

-   [ ] Improve reinforcement entry presentation so reinforcements spawn
    just outside the visible battlefield boundary and march in from the
    appropriate edge in their assigned formation, rather than appearing
    at the arena's starting edge.

-   [ ] Keep reinforcement spawn position distinct from the group's
    intended battlefield destination; preserve formation while entering
    and ensure off-screen spawning does not cause units to become stuck
    or excluded from combat.

-   [ ] Fix Main Menu label clipping on ultrawide displays.

-   [ ] Add more unit visual variety.

-   [ ] Improve battlefield scenery and environmental presentation.

-   [ ] Validate performance with large armies.

-   [ ] Improve battle feedback and readability.

-   [ ] Continue keeping presentation separate from simulation logic so
    art can be replaced later.

### Art direction and first character prototype

**Approved visual direction:** painterly grimdark 2D fantasy,
three-quarter battlefield view, simplified hybrid cutout animation.
Prioritise strong silhouettes, readable characters at actual gameplay
scale, muted earthy colours, worn materials and atmospheric lighting.
Keep animation deliberately lightweight so development time stays
focused on gameplay systems, weather and narrative.

-   [ ] Create a reusable character art specification and visual
    consistency guide.
-   [ ] Preserve clear family-wide visual cohesion: members of a family
    should remain recognisably related despite differences in role,
    equipment, silhouette and evolution.
-   [ ] Preserve faction/civilisation-level visual identity where
    applicable, while allowing shared units or technologies between
    factions when plausible.
-   [ ] Create the first Knight character illustration as a clean
    transparent-background asset.
-   [ ] Integrate the Knight into the existing Godot battlefield using
    Cursor-created scenes and scripts.
-   [ ] Validate the Knight's scale, perspective, silhouette and
    readability in actual battles.
-   [ ] Add a small set of reusable presentation animations: idle, walk,
    attack, hit and death.
-   [ ] Use simple cutout movement, pivots and occasional alternate
    poses; avoid elaborate skeletal rigs and exhaustive component
    extraction.
-   [ ] Keep combat simulation independent of character artwork and
    animation.
-   [ ] Once the Knight pipeline is validated, test the visual approach
    across a Goblin, Wolf and Giant before expanding production.

**Prototype animation targets (guidelines, not mandatory frame
counts):** idle 4 poses, walk 6, attack 5, hit 3 and death 6. Use fewer
frames or simpler movement wherever it looks convincing.

**Workflow:** generate/prepare artwork, integrate through project files
in Cursor, then open Godot to visually inspect the result. Manual editor
animation work should be avoided where it can be authored in scenes,
scripts or animation resources.

### Audio milestone reminder

Explore satisfying ASMR-style sound effects for the Black Reliquary:

-   Mechanical clicks and ratcheting.
-   Reel movement.
-   Locks engaging.
-   Symbols landing.
-   Reward sounds.

The Reliquary should feel tactile, ancient and mysterious.

------------------------------------------------------------------------

## 10. Recommended implementation order

This is the current suggested sequence for the card-driven survival
combat direction. The core 3v3 card battle and usable HUD now exist;
prioritise verification and playtesting before adding more content.

1. [x] **Architecture and rules foundation** — investigate reusable
       systems and settle the initial side-turn, energy, separate-deck,
       targeting and status rules.
2. [x] **Core card-combat framework** — implement deck lifecycle, hand,
       energy, card play, targeting, effects, enemy card play and turn
       resolution.
3. [x] **Sample 3v3 encounter** — two Archers and a Knight versus two
       Hobgoblins and a Scumbucket, launched from the main menu.
4. [x] **Initial presentation integration** — reuse character clips,
       projectile assets and Bucket Violence spectacle; add the combat HUD.
5. [ ] **HUD and battle-flow verification** — inspect layout in-game,
       verify log spacing and card confirmation cues, and complete both
       Victory and Defeat flows including restart/return.
6. [ ] **Full manual playtesting and balance** — verify cards not yet
       manually seen, test varied draws and enemy decisions, assess status
       readability and pacing, then tune values.
7. [ ] **Expand content** — add cards, characters, encounters and VFX only
       where playtesting demonstrates a need.
8. [ ] **Survival campaign foundation** — connect battles to map travel,
       bargains, attrition, persistent characters and replenishment.
9. [ ] **Veteran progression and wider narrative** — add individual
       progression, personal quests, relics and deeper story systems as
       justified by the campaign.

The previous real-time formation, navigation, obstacle, weather and
large-battlefield workstreams remain historical records and potential
sources of reusable assets/ideas. The previous square-grid tactical
movement concept is not required for the immediate card-battle prototype.

## 11. Working conventions and guardrails

-   Use Godot 4.7.2 and GDScript.
-   Run the full headless suite with:
    `godot --headless --path . -s res://tests/run_tests.gd`
-   Prefer small, scoped implementation prompts.
-   Inspect and plan before major changes.
-   Do not perform broad repository scans or repeatedly read unchanged
    files.
-   Keep functional systems ahead of visual polish.
-   Keep simulation logic separate from presentation.
-   Preserve existing systems and tests; investigate regressions rather
    than weakening tests.
-   Use Git checkpoints before major milestones.
-   Do not expand scope without a clear reason.
-   When directly modifying project files, provide complete contents of
    every modified file.
-   For Cursor reports, provide concise summaries rather than full
    source dumps.
-   Prefer FFmpeg whenever it is a suitable option for media work.
-   For videos: no more than five clips, prepare start and end frames
    for every clip before construction, and no more than three moving
    parts.
-   Do not spend additional Cursor usage until the allowance resets
    unless explicitly deciding that a task is worth the cost.

## Current next action

**Current focus: inspect and refine the playable card-battle screen, then
finish the complete battle lifecycle.**

The first 3v3 encounter, separate faction decks, card rules, enemy card
play, status effects and a usable HUD are implemented. The latest report
shows 290 card-battle checks and 1,999 full-regression checks passing.

Next, review an actual maximized-window screenshot before changing the
layout. Check the revised combat-log spacing, card sizing and readability,
battlefield visibility, status-label overlap and the confirmation cues for
multi-target/self/side-target cards. Then implement or verify Victory and
Defeat screens, restart and return-to-menu behaviour, and manually reach
both terminal outcomes. Also manually verify Prodigal Shot and Flames of
Solace when they appear in a hand. Do not broaden the card pool until this
playtest pass identifies what is missing.

**Repository guardrail:** all new card-battle work belongs in the new
card-battle repository. Do not modify the preserved old real-time project.


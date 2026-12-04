# Auto Battler --- Project Backlog

*Last consolidated: 5 December 2026 (updated with weight-based presentation, impact interactions and Warden artwork)*

This is the working backlog for the auto-battler project. It
distinguishes implemented work, approved design direction, and ideas
that still need design decisions. Update it as milestones are completed.

## Current project checkpoint

-   **Engine:** Godot 4.7.2
-   **Project path:** `D:\\GitHubRepos\\auto-battler`
-   **Latest reported test result:** 1,109 checks, 0 failed
-   **Cursor usage:** \$9.77 of the \$10 additional-usage allowance
    consumed; pause Cursor work until the allowance resets.
-   **Development approach:** functional systems first, then gameplay
    feel and balance, then visual polish. Keep implementation prompts
    tightly scoped and inspect architecture before larger changes.

------------------------------------------------------------------------

## 1. Current milestone: Unit Variety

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

### Remaining stages

-   [ ] **Stage 3 --- Alchemist:** a separate future family, not an
    Archer evolution. Define its family identity, recruitment and
    specialist behaviours before implementation.
-   [ ] **Stage 4 --- Hobgoblin:** 2 Goblin Grunts → 1 Hobgoblin;
    straightforward Soldier behaviour.
-   [ ] **Stage 5 --- Archetypes and instincts:** reusable behaviour
    foundation.
-   [ ] **Stage 6 --- Wolf, Boar and Brute:** creature bodies and agreed
    behaviours.
-   [ ] **Stage 7 --- Orc:** define and implement after the preceding
    foundations.
-   [ ] **Stage 8 --- Goblin Chief:** define leadership behaviour before
    implementation; do not infer it from Specialist classification.
-   [ ] **Stage 9 --- Archer branches:** 2 Archers → 1 Crossbowman; 4
    Archers → 1 Ballista. Define the Crossbowman's mobile ranged role
    and the Ballista's heavy siege role before implementation. Ballista
    access may require a rare technology/quest unlock.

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

## 2. Battle Trials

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

### Next --- Stage 3: Player-facing Trials Selection Screen

-   [ ] Add one **Battle Trials** button to the main menu.
-   [ ] Add a `TRIALS` GameManager state.
-   [ ] Create `scenes/trials/trials_screen.tscn`.
-   [ ] Create `scripts/presentation/trials_screen.gd`.
-   [ ] Load trials through GameData and group them by category.
-   [ ] Sort entries by `sort_order`.
-   [ ] Display each trial's name, description and category.
-   [ ] Add a Back action to return to the main menu.
-   [ ] Launch selected trials through the existing
    `start_development_trial()` pathway.
-   [ ] Add a data-driven player-facing visibility mechanism.
-   [ ] Exclude `loader_fixture` and `plain_fixture` from the
    player-facing list.
-   [ ] Preserve all eight existing development-trial buttons/builders
    until a later cleanup.
-   [ ] Test navigation, launch, restart, fixture exclusion and campaign
    isolation.

### Initial player-facing trials

  ----------------------------------------------------------------------
  Trial      Category    Intended focus
  ---------- ----------- -----------------------------------------------
  Shield     Formation   Phalanx behaviour and formation resilience
  Wall                   

  Colossus   Unit        Large body interactions against organised
                         formations

  Hunter     Unit        Target selection and pursuit

  Marksman   Unit        Ranged engagement distances and standoff
                         behaviour
  ----------------------------------------------------------------------

Use only existing units and mechanics for the first versions. Do not
imply that weather or obstacles affect simulation until those mechanics
are implemented.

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

## 3. Combat mechanics and battlefield systems

### Tactical command layer --- preserve the auto-battler identity

**Approved design direction to prototype:** retain autonomous real-time
auto-battler combat. Do not convert the game to turn-based combat as
part of the current direction. Preserve the existing simulation,
formation, targeting, reinforcement, casualty and battle systems rather
than replacing them with a new turn/action framework.

The intended experience is a command-driven autonomous battle: the
player prepares the army, deploys formations and establishes tactical
priorities, then watches individual soldiers execute those priorities
autonomously. Player intervention should influence behaviour without
requiring direct control of every soldier.

-   [ ] Explore player-issued tactical orders that guide autonomous
    behaviour rather than dictate exact movement or positions.
-   [ ] Explore **Attack** orders against an enemy target.
-   [ ] Explore **Support** orders that ask a unit/group to assist a
    friendly target.
-   [ ] Explore **Protect** orders that prioritise defending a friendly
    target.
-   [ ] Explore **Hold** orders that prioritise maintaining a position
    or formation.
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
-   [ ] Prototype a tactical pause that freezes combat while the player
    inspects the field and issues or revises orders, then resumes
    autonomous execution.
-   [ ] Consider optional auto-pause triggers for major events only if
    they improve clarity without interrupting flow.

**Design guardrails:** preserve the spectacle and accessibility of an
auto-battler. Avoid turning the experience into continuous
micromanagement or a hidden turn-based system. Orders are priorities,
not absolute control. These are design directions to prototype; exact
command vocabulary, targeting rules, priority details and balance values
are not finalized.

### Battlefield size and deployment orientation

-   [ ] Revisit the playable battlefield dimensions; the current arena
    is a starting point, not a locked final size.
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
- Knight → Warden OR Ravager.
- Later in the campaign, introduce epic or legendary units derived from
  the advanced branches: Crossbowman, Ballista, Warden and Ravager.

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

## 7. Campaign and progression systems

### Initial campaign and roster scope

**Approved working scope direction:** aim for approximately eight core unit
families across a ten-map campaign. Treat these numbers as a focused
production target to develop, not a finalized campaign structure or locked
launch roster.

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

## 8. Presentation, UX, audio and polish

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

### Solace Ballista presentation assets

- [x] Create a compact, two-crew Solace Ballista base illustration.
- [x] Create Ballista movement, attack, idle, hit-reaction and death
      animation sheets.
- [x] Establish distinct crew roles in presentation: the upper crewman
      operates the firing mechanism, while the lower crewman handles the
      winding/stabilising work.
- [x] Use the final frame of the Ballista death animation as its static
      battlefield wreck; no separate wreck illustration is required.
- [ ] Integrate the Ballista artwork and animations into Godot.
- [ ] Clean up the small stray white line in the Ballista idle sheet
      during sprite processing if it remains visible.
- [ ] Trigger the Ballista projectile independently from its firing
      animation, spawning it at the release frame.
- [ ] On a Ballista hit, combine the target's hit reaction with a separate
      knockback/displacement effect; tune displacement by unit size and
      resistance rather than baking movement into the hit animation.
- [ ] After the Ballista death animation, hold/use its final frame as the
      static wreck state.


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

## 9. Recommended implementation order

This is a suggested sequence, not a requirement to implement every item
before revisiting priorities.

1.  [ ] Battle Trials Stage 3 --- player-facing selection screen and
    four initial trials.
2.  [ ] Trial usability and additional repeatable scenarios.
3.  [ ] Define the evolution discovery/unlock framework before adding
    more campaign-gated evolution content.
4.  [ ] Alchemist as a separate family.
5.  [ ] Hobgoblin.
6.  [ ] Archetypes and instincts.
7.  [ ] Wolf, Boar and Brute.
8.  [ ] Orc, Goblin Chief and Archer branches (Crossbowman and
    Ballista).
9.  [ ] Prototype shared ranged threat response, active flanking and
    Warden/Crossbowman-specific behaviours.
10. [ ] Obstacle system.
11. [ ] Hazard awareness and persistent hazard avoidance.
12. [ ] Physical interactions and formation cohesion.
13. [ ] Larger roster and family/unit counter balancing.
14. [ ] Weather simulation and environmental gameplay.
15. [ ] Campaign expansion and progression.

Run large-scale battle and performance validation alongside obstacle and
physical-interaction development rather than leaving it until the very
end.

------------------------------------------------------------------------

## 10. Working conventions and guardrails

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

**Resume with Battle Trials Stage 3.** Use the prepared implementation
prompt for the Trials selection screen, main-menu entry, four initial
data-driven scenarios, and fixture exclusion. After that, prioritise
the campaign-gated evolution framework and prototype reusable unit
behaviour foundations before implementing the full Solace roster.

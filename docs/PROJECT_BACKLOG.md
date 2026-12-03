# Auto Battler — Project Backlog

_Last consolidated: 3 December 2026_

This is the working backlog for the auto-battler project. It distinguishes implemented work, approved design direction, and ideas that still need design decisions. Update it as milestones are completed.

## Current project checkpoint

- **Engine:** Godot 4.7.2
- **Project path:** `D:\\GitHubRepos\\auto-battler`
- **Latest reported test result:** 1,118 checks, 0 failed (reported after the Knight melee-range correction to 12; a proposed increase to 18 is not confirmed implemented or tested).
- **Cursor usage:** Pause further Cursor work until the allowance resets; current remaining allowance is unconfirmed.
- **Development approach:** functional systems first, then gameplay feel and balance, then visual polish. Keep implementation prompts tightly scoped and inspect architecture before larger changes.

---

## 1. Current milestone: Unit Variety

### Completed

**Stage 1 — Unit Classification Foundation**
- [x] Added `UnitClassification`, extending `GameDefinition`.
- [x] Added seven classifications: Colossal, Stalker, Siege, Soldier, Specialist, Arcane and Monstrosity.
- [x] Added `classification_ids: Array[StringName]` to `UnitData`.
- [x] Added GameData loading, lookup and validation.
- [x] Confirmed classifications are descriptive metadata only and do not affect gameplay.
- [x] Existing unit resources remain unclassified.

**Stage 2 — Body Radius and Standoff Behaviour**
- [x] Added configurable `UnitData.body_radius`, defaulting to 14.
- [x] Copied body radius into runtime `BattleUnit`.
- [x] Updated engagement spacing to account for both bodies.
- [x] Added per-unit preferred engagement distances.
- [x] Made formation anchor holding distance consistent with individual soldier holding distance.
- [x] Updated relevant threat calculations to use runtime body radii.
- [x] Preserved existing targeting preferences, formation cohesion and slot leashes.

### Remaining stages
- [ ] **Stage 3 — Alchemist:** Arcane + Specialist; Human Infantry; Fire Bomb; 2 Archers → 1 Alchemist.
- [ ] **Stage 4 — Hobgoblin:** 2 Goblin Grunts → 1 Hobgoblin; straightforward Soldier behaviour.
- [ ] **Stage 5 — Archetypes and instincts:** reusable behaviour foundation.
- [ ] **Stage 6 — Wolf, Boar and Brute:** creature bodies and agreed behaviours.
- [ ] **Stage 7 — Orc:** define and implement after the preceding foundations.
- [ ] **Stage 8 — Goblin Chief:** define leadership behaviour before implementation; do not infer it from Specialist classification.
- [ ] **Stage 9 — Crossbowman:** 2 Archers → 1 Crossbowman; heavier, slower bolt with armour-relevant damage.

### Agreed archetype / instinct scope
- Archetype target preference: nearest or wounded.
- Trample as a reusable behaviour.
- Leap as a separate ability/action with range and cooldown; no damage inherent to Leap.
- Healing-on-hit and healing-on-kill as optional ability effects.
- Basic attack remains the first ability; Leap may be represented as the supported additional action.
- Avoid implementing slow or regeneration in this milestone.
- Keep classifications separate from archetypes and combat behaviour.

---

## 2. Battle Trials

### Completed — Stage 1: Trial Data Foundation
- [x] Added `TrialData` and `TrialBlock`.
- [x] Added GameData loading and lookup for `res://data/trials/`.
- [x] Added trial definition validation.
- [x] Added `BattleSetup.create_defined_trial()` using the existing simulation and formed-block setup path.
- [x] Trial blocks define team, unit, count, formation, doctrine, centre and facing.
- [x] Optional terrain, environment and objective references are supported.
- [x] Added `loader_fixture.tres` as a test fixture, not a player-facing scenario.

### Completed — Stage 2: Battle Integration and Campaign Isolation
- [x] `BattleView.begin_trial()` launches data-driven trials.
- [x] Preserved all eight existing scripted development trials.
- [x] Integrated data-trial environment presentation.
- [x] Added plain-ground fallback when no environment is specified.
- [x] Trial completion skips campaign casualty commits and campaign node resolution.
- [x] Trial completion does not grant campaign rewards.
- [x] Restart rebuilds the original trial configuration.
- [x] Returning to the main menu clears trial state and discards the trial session.
- [x] Added `plain_fixture.tres` for testing the no-environment fallback.

### Next — Stage 3: Player-facing Trials Selection Screen
- [ ] Add one **Battle Trials** button to the main menu.
- [ ] Add a `TRIALS` GameManager state.
- [ ] Create `scenes/trials/trials_screen.tscn`.
- [ ] Create `scripts/presentation/trials_screen.gd`.
- [ ] Load trials through GameData and group them by category.
- [ ] Sort entries by `sort_order`.
- [ ] Display each trial's name, description and category.
- [ ] Add a Back action to return to the main menu.
- [ ] Launch selected trials through the existing `start_development_trial()` pathway.
- [ ] Add a data-driven player-facing visibility mechanism.
- [ ] Exclude `loader_fixture` and `plain_fixture` from the player-facing list.
- [ ] Preserve all eight existing development-trial buttons/builders until a later cleanup.
- [ ] Test navigation, launch, restart, fixture exclusion and campaign isolation.

### Initial player-facing trials
| Trial | Category | Intended focus |
|---|---|---|
| Shield Wall | Formation | Phalanx behaviour and formation resilience |
| Colossus | Unit | Large body interactions against organised formations |
| Hunter | Unit | Target selection and pursuit |
| Marksman | Unit | Ranged engagement distances and standoff behaviour |

Use only existing units and mechanics for the first versions. Do not imply that weather or obstacles affect simulation until those mechanics are implemented.

### Later Trials improvements
- [ ] Pause controls.
- [ ] Battle-speed controls.
- [ ] More formation matchups.
- [ ] Environment and weather trials.
- [ ] Large-scale performance trials.
- [ ] Boss and special-objective trials.
- [ ] Consider migrating scripted development trials to data or retaining them as developer-only tools.

### Added developer trial — Knight Battle
- [x] Added `data/trials/knight_battle.tres` as a normal data-driven trial using the existing `data/units/knight.tres` definition.
- [x] Fields 8 friendly Knights and 8 enemy Knights in Line formations on plain ground.
- [x] Isolated from campaign army, Provisions, casualties and node progression.
- [x] Temporary debug shortcut `Ctrl+Shift+K` launches `GameManager.start_development_trial(&"knight_battle")`.
- [x] Trial composition and isolation checks are included in the reported 1,118-check suite.
- [ ] Validate sprite overlap, attack transitions and formation readability in a live battle.
- [ ] Revisit melee spacing after visual inspection. Attack range 12 resolved the original separation/reach oscillation; increasing it to 18 was proposed but is not confirmed implemented or tested.

---

## 3. Combat mechanics and battlefield systems

### Physical interactions and formations
- [ ] Design and implement mass and push resistance.
- [ ] Design and implement physical pushing / displacement.
- [ ] Introduce formation cohesion or structural integrity.
- [ ] Implement formation-breaking conditions.
- [ ] Support flanking interactions.
- [ ] Test large-unit interactions against disciplined formations.

**Design principle:** size alone should not determine battlefield dominance. A Colossus may push a Knight Phalanx slightly without immediately breaking or scattering it. Formation discipline, mass, positioning, damage and attacks from multiple directions should interact.

Potential shared concepts to investigate:
- Body mass.
- Push strength.
- Push resistance.
- Formation cohesion.
- Displacement recovery.

### Obstacles
- [ ] Define logical obstacle geometry independently of scenery.
- [ ] Add collision and movement constraints.
- [ ] Add obstacle-aware pathfinding / routing.
- [ ] Add destructible obstacles where appropriate.
- [ ] Design cover mechanics.
- [ ] Handle formation interactions with obstacles.
- [ ] Make AI obstacle-aware.

**Known current state:** environment obstacle data and visual blockouts exist, but the battle simulation does not currently use obstacles for collision, pathfinding, cover or destructibility.

### Hazard awareness and avoidance
- [ ] Extend hazard awareness beyond dodging the initial Fire Bomb telegraph.
- [ ] Make soldiers avoid entering persistent Burning Ground where a viable safer route exists.
- [ ] Make soldiers recognise and avoid Poison Clouds rather than treating them as harmless space.
- [ ] Support escape behaviour for soldiers already inside a damaging hazard, when a safe exit is available.
- [ ] Make movement and target-seeking account for active hazard areas, not just immediate projectile impact points.
- [ ] Define how hazard avoidance interacts with formation cohesion, objectives, pursuit and narrow routes.
- [ ] Add tests for entering, crossing, remaining inside and escaping hazard areas.

**Observed current behaviour:** soldiers can dodge the initial Fire Bomb blast, but may subsequently walk into the Burning Ground it leaves behind. Poison Clouds currently do not cause avoidance. The desired improvement is persistent, spatial hazard awareness: soldiers should consider the danger zone while choosing where to move, not merely react to the initial impact.

**Design guardrail:** avoid making units freeze or abandon combat whenever a hazard appears. Prefer a safe alternative route or a brief reposition when practical; allow deliberate risk when no safe route exists or when tactical priorities justify it. Keep this separate from projectile-telegraph evasion so both immediate reactions and ongoing hazard navigation can be tuned independently.

### Death, corpses and battlefield aftermath
- [ ] Add hit reactions without changing combat calculations or attack timing.
- [ ] Add unit-specific death animations and grounded final poses.
- [ ] Separate corpse presentation from living `UnitView` and the combat simulation.
- [ ] Leave corpses at their death positions for a meaningful period during and after battle.
- [ ] Add directional blood splatters at the point of death.
- [ ] Add irregular, gradually spreading blood marks/pools beneath bodies; avoid perfect circular shapes.
- [ ] Vary aftermath by weapon impact, creature size and body type where appropriate.
- [ ] Explore rain washing/diffusing blood, snow partially covering bodies and blood, and fire affecting corpse presentation.
- [ ] Consider distinct aftermath for quadrupeds, Giants and undead.
- [ ] Define corpse lifetime, cleanup/fade policy and performance limits for large battles.

**Architecture direction:** simulation reports damage and death; presentation plays reactions/death animations, then leaves an independent cosmetic corpse. Corpses must not participate in targeting, formations, collision or combat calculations. Keep blood effects cosmetic initially.

**Visual direction:** prefer irregular directional splatter plus a smaller irregular pool/ground stain over a single clean circular pool. The battlefield should tell the story of the fight after combat ends.

### Weather and surface conditions
- [ ] Implement weather gameplay effects for rain, snow, ashfall, fog, wind and storms.
- [ ] Use run seed + encounter identity for deterministic weather selection and stable retries.
- [ ] Implement surface conditions such as wetness, puddles, mud, snow accumulation and scorching.
- [ ] Explore water conducting lightning.
- [ ] Explore wet units taking additional lightning damage.
- [ ] Ensure weather creates opportunities as well as penalties.
- [ ] Allow selected bosses to change weather.
- [ ] Add atmospheric presentation.

**Architecture direction:** keep encounter configuration, environment, permanent terrain, temporary surface conditions and atmospheric weather as distinct concepts.

**Known current state:** weather options and presentation-related state exist, but weather is currently presentation-only. Terrain currently scales poison duration. Obstacles are not simulation-aware.

---

## 4. Future unit roster

These are user-proposed roster and evolution concepts. Detailed stats, body sizes, recruitment methods, abilities and balancing are not all finalized. Earlier assistant-proposed numerical stat values are not approved.

### Wolves
- 2 Wolves → 1 Direwolf.
- 2 Direwolves → 1 Greatwolf.
- 2 Direwolves → 1 Werewolf.
- Greatwolf and Werewolf are alternative branches.

### Boars
- 3 Boars → 1 Snortbucket.
- Alternative: 3 Boars → 1 Barb Flinger.
- 3 Snortbuckets → 1 Boarking.
- 2 Barb Flingers → 1 Boar Nomad.

### Elves
- 2 Elves → 1 Spellblade OR 1 Ranger.
- 3 Elf Guardians → 1 Elf Commander (guardian-oriented branch).
- 3 Elf Rangers → 1 Elf Commander (ranger-oriented branch).
- The two Commander variants should have distinct internal identities and different behaviour/stat profiles, even if their display names are similar.

### Tinkers / Gnomes
- 3 Tinkers → 1 Experimentician (spelling/name to confirm).
- 6 Experimenticians → 1 Bombardier.
- 4 Experimenticians → 1 Techmagos.
- Turret/node limits, duration, health, placement and other details remain to be designed.

### Centaurs
- 2 Centaurs → 1 Centaur Guardian.
- 2 Centaur Guardians → 1 Centaur Archer.
- 3 Centaur Guardians → 1 Centaur Champion.
- 10 Centaur Guardians → 1 Centaur Khan.
- Khan aura should not stack with other Khans; exact limit and implementation remain to be designed.

### Drakes / Dragons
- 3 Drakes → 1 Adolescent Dragon.
- 5 Drakes → 1 Drake Tender.
- 8 Adolescent Dragons → 1 Dragon.
- Dragon consumption/healing rules and vulnerabilities need careful balancing.

### Hags / Witches
- 4 Hags → 1 Witch.
- 3 Witches → 1 High Witch OR 1 Dark Witch.
- Charm, fear, explosion and quicksand effects need precise rules before implementation.

### Burrow Worms
- 2 Burrow Worms → 1 Adolescent Worm.
- 3 Adolescent Worms → 1 Great Worm.
- 5 Adolescent Worms → 1 Wriggler.
- Burrowing, acid, consumption and roaming/knockback behaviours need detailed design.

### Giants
- Each Giant occupies **2 capacity slots** against the existing 40-slot unit-type cap.
- 3 Giants → 1 Colossus.
- 3 Colossus → 1 Giant King.
- Alternatively, 2 Colossus → 1 Giant Shaman.
- Giant King and Giant Shaman are alternative branches.
- Detailed stats and abilities remain open.

### Existing related creature concepts
- Wolf: Stalker + Monstrosity; wounded-target preference; Leap and Bite.
- Boar: bipedal boar creature; prior concept included Bite with healing on kill.
- Brute: Colossal + Monstrosity; Trample archetype; physical-contact displacement is a future mechanic.
- Recruitment methods for Wolves, Boars and Brutes remain unresolved.
- Beasts are a separate family from Goblin units.

---

## 5. Counters and balancing

**Approved design direction:** document strengths and vulnerabilities at both family level and individual unit-type level.

- [ ] Create a Family Matchup Matrix.
- [ ] Document each family's strengths and vulnerabilities.
- [ ] Document each individual unit's strengths and vulnerabilities.
- [ ] Explain why each counter works.
- [ ] Distinguish hard counters, soft counters and situational counters.
- [ ] Include limitations and counterplay.
- [ ] Communicate this information in recruitment descriptions and unit inspection.
- [ ] Display relevant matchup information in Army Management.

Known proposed relationship:
- Dragons are vulnerable to Giants.
- Giants are proposed to be effective against Dragons.

Do not assume all counters are simple bonus damage. They may emerge from reach, armour, formation interaction, positioning, abilities or other mechanics.

**Player-facing principle:** a player should be able to inspect a unit and understand what it threatens, what threatens it, and why.

---

## 6. Special evolutions and Convergence

Ordinary evolution generally remains within a family. Convergence is an exceptional, quest/discovery-gated transformation that can consume units from multiple families and create a special unit or new family.

- [ ] Design cross-family evolution recipes.
- [ ] Design quest-gated transformations.
- [ ] Design new families created through combinations.
- [ ] Add discovery events and prerequisites.
- [ ] Design unique legendary transformations.
- [ ] Ensure the eventual recipe architecture can consume multiple source unit types and produce a destination in another family.

Example concept: Orc + Goblin Chief + quest completion creates a special unit/family.

Do not implement Convergence during the current unit-variety milestone.

---

## 7. Campaign and progression systems

Outstanding features from the original game vision:

- [ ] Princess encounter and branching decision (spare or kill).
- [ ] Consequences and recurring effects of the princess decision.
- [ ] Royal Heretic and Guardian unit families/rewards.
- [ ] Narrative encounters.
- [ ] Additional campaign regions.
- [ ] More bosses and optional encounters.
- [ ] Divine summons through sacrificing an entire family.
- [ ] Relics and global equipment.
- [ ] Unit-specific equipment.
- [ ] Persistent unit experience and upgrades.
- [ ] Inventory and item effects.
- [ ] Camp healing.
- [ ] Save/run persistence.
- [ ] Further campaign failure and progression systems.

The princess encounter is intended to offer two morally ambiguous paths with different rewards and consequences, not an obviously correct choice.

---

## 8. Presentation, UX, audio and polish

- [ ] Improve Army Management and preparation UX.
- [ ] Hide preparation UI while dragging a unit so the battlefield is not obstructed.
- [ ] Fix formation picker remaining open when its family is collapsed.
- [ ] Make formation options appear on hover over a unit row, whether or not that unit type is currently deployed; hovering should preview/select formation options without requiring deployment first.
- [ ] Separate click-to-select from drag-to-deploy in the preparation roster: a click selects the unit type but does not place it on the battlefield; an intentional drag-and-drop performs deployment.
- [ ] Ensure clicking or selecting a unit does not accidentally trigger deployment, and preserve existing deployment limits and formation assignment behaviour.
- [ ] Improve reinforcement entry presentation so reinforcements spawn just outside the visible battlefield boundary and march in from the appropriate edge in their assigned formation, rather than appearing at the arena's starting edge.
- [ ] Keep reinforcement spawn position distinct from the group's intended battlefield destination; preserve formation while entering and ensure off-screen spawning does not cause units to become stuck or excluded from combat.
- [ ] Fix Main Menu label clipping on ultrawide displays.
- [ ] Add more unit visual variety.
- [ ] Improve battlefield scenery and environmental presentation.
- [ ] Validate performance with large armies.
- [ ] Improve battle feedback and readability.
- [ ] Continue keeping presentation separate from simulation logic so art can be replaced later.

### Environment rendering and combined battlefield presentation
- [ ] Bring existing environment presentation resources into live battles; validate Village Outskirts, Forest Clearing and Ruined Fortress.
- [ ] Verify backgrounds, ground textures, roads, scenery, obstacle blockouts and atmosphere render in the correct projected space and depth.
- [ ] Preserve logical battlefield coordinates and keep environment presentation separate from simulation.
- [ ] Add visible weather presentation for authored states where appropriate: rain, fog, snow, blizzard, ashfall, wind and storms.
- [ ] Render temporary surface conditions distinctly from permanent terrain and atmospheric weather: wetness, puddles, mud, snow accumulation and scorched/burning ground.
- [ ] Connect existing hazard presentation (Fire Bomb, Burning Ground and Poison Cloud) to environment visuals.
- [ ] Create a repeatable environment/weather visual test scenario, or extend developer trials, so the same army can be inspected across conditions without entering the campaign.
- [ ] Test Knights and later other character types against scenery, weather, ground conditions, shadows and hazards together.
- [ ] Validate visual layering, sprite ground contact, projection, camera composition and readability in each environment.
- [ ] Keep weather presentation distinct from gameplay effects until simulation rules are implemented.

**Suggested test set:** Village Outskirts (rain/mud), Forest Clearing (fog), Ruined Fortress, and a snowy/blizzard test using an appropriate environment. These are test combinations, not a commitment that every weather type can occur in every region.

### Art direction and character animation pipeline

**Approved direction:** grimdark fantasy character art with readable silhouettes, worn materials and restrained colours, presented in the existing three-quarter battlefield perspective. Current experimentation has produced detailed pixel-art Knight sprites; validate this approach in-game before committing the entire roster to one production style. Prioritise readability at actual battlefield scale.

#### Knight prototype — completed
- [x] Generated transparent Knight source artwork and separate walking/attack sprite sheets.
- [x] Extracted and organised individual transparent PNG frames under `assets/units/human/knight/animations/`.
- [x] Created an isolated Knight animation test scene with idle, walk, attack, facing flip and adjustable scale.
- [x] Identified and removed the two neutral standing frames from the walking loop; `walk_02` through `walk_08` form the continuous loop. `walk_01` remains idle; `walk_09` is unused.
- [x] Added a battlefield scale laboratory with 2×, 1.5×, 1×, 0.75× and 0.5× presets, ground reference, shadow and placeholder soldiers.
- [x] Integrated Knight presentation into `UnitView`; other unit types retain placeholder circles.
- [x] Added attack presentation through the existing `play_attack()` event path.
- [x] Added movement/stride synchronisation based on actual logical displacement. Current prototype uses a 48-logical-pixel stride, approximately 9 FPS at 60 px/s; below 8 px/s it returns to idle.
- [x] Kept simulation authoritative: presentation follows actual movement and does not alter movement, damage or cooldowns.
- [x] Added the data-driven 8v8 Knight Battle trial for live presentation testing.
- [ ] Validate Knight sprite overlap, attack recovery and formation readability in a live trial.
- [ ] Revisit Knight attack range: 12 is the last confirmed tested value; 18 was proposed to increase visible spacing but is not confirmed implemented.

#### Reusable character pipeline — remaining
- [ ] Create a reusable character art specification and visual consistency guide.
- [ ] Establish configurable per-unit sprite scale, ground anchoring and presentation offsets.
- [ ] Generalise stride synchronisation so cadence and footstep phase correspond to actual distance travelled for each unit/body type; avoid foot sliding or apparent over/under-travel.
- [ ] Add hit reactions and death animations.
- [ ] Add a lightweight stationary/holding presentation: use a static pose as the default rather than requiring a dedicated idle animation sheet for every unit.
- [ ] Add a post-battle presentation state for victory/aftermath screens: surviving units remain at their actual final battlefield positions and show subtle breathing or other restrained life; wounded units may have slumped poses, mounted units/animals may shift weight, and unusual unit types may have fitting ambient motion.
- [ ] Keep post-battle breathing/ambient motion cosmetic only; the battle simulation is finished and must not be affected.
- [ ] Keep combat simulation independent of character artwork and animation.
- [ ] Introduce the Footman as the baseline Human Infantry character, then validate the pipeline across Goblin, Wolf and Giant before expanding production.
- [ ] Preserve distinct visual identities for evolved units (e.g. Knight, mounted Warden, Ravager), while retaining a recognisable shared visual language within their originating family.
- [ ] Maintain a cohesive Human family look across human units: shared design language, materials, palette, heraldry/cultural details and worldbuilding cues, while allowing each unit's role and evolution to have its own silhouette and equipment.

**Animation philosophy:** use a small number of well-chosen frames, simple cutout movement, pivots and occasional alternate poses. Avoid elaborate skeletal rigs and exhaustive component extraction. Adjust frame selection and cadence before regenerating artwork. Units may have a target yet remain stationary while holding a disciplined formation, so distinguish movement from animation state. A static holding pose is sufficient for most ordinary pauses; reserve subtle breathing/ambient animation for presentation moments where it adds life, especially post-battle. Do not spend production effort on full idle sheets for every unit unless a unit's personality calls for it.

#### Human family identity and mounted-unit taxonomy — design decision
- [ ] Create a Human family visual guide and keep a consistent recognisable look across its roster, even as equipment, roles and silhouettes vary.
- [ ] Clarify the distinction between a unit's originating family (e.g. Human) and its battlefield role/classification (e.g. Infantry, Cavalry, Ranged, Specialist).
- [ ] Treat a mounted Warden as cavalry by battlefield role; mounted troops are not ordinarily infantry. Decide whether Warden belongs to a broader Human family with a Cavalry branch, or whether the current “Human Infantry” grouping should be renamed/split. Do not force a mounted unit into the Infantry category merely because it is human.
- [ ] Preserve Warden's established mounted identity and the lore that surviving horses are scarce and reserved for important warriors.

**Workflow:** generate/prepare artwork, integrate through project files in Cursor, then inspect in Godot at actual gameplay scale. Prefer scene/script/resource-authored animation setup over repetitive manual editor work.

### Audio milestone reminder
Explore satisfying ASMR-style sound effects for the Black Reliquary:
- Mechanical clicks and ratcheting.
- Reel movement.
- Locks engaging.
- Symbols landing.
- Reward sounds.

The Reliquary should feel tactile, ancient and mysterious.

---

## 9. Recommended implementation order

This is a suggested sequence, not a requirement to implement every item before revisiting priorities. Reassess against the current playable build and available development budget.

1. [ ] Confirm/adjust Knight attack range after visual inspection; preserve the last validated melee behaviour.
2. [ ] Validate Knight Battle trial live, including attack transitions, spacing and formation readability.
3. [ ] Environment rendering in live battles; verify existing environment resources and projection.
4. [ ] Weather and surface-condition visual presentation.
5. [ ] Repeatable environment/weather visual test scenario.
6. [ ] Hit reactions, death animation, corpse persistence and blood aftermath.
7. [ ] Footman baseline character and reusable character animation pipeline.
8. [ ] Battle Trials Stage 3 — player-facing selection screen and four initial trials.
9. [ ] Trial usability and additional repeatable scenarios.
10. [ ] Alchemist and Hobgoblin.
11. [ ] Archetypes and instincts; Wolf, Boar and Brute.
12. [ ] Orc, Goblin Chief and Crossbowman.
13. [ ] Obstacle system and hazard awareness/persistent hazard avoidance.
14. [ ] Physical interactions and formation cohesion.
15. [ ] Larger roster and family/unit counter balancing.
16. [ ] Weather simulation and environmental gameplay.
17. [ ] Campaign expansion and progression.

Run large-scale battle and performance validation alongside obstacle and physical-interaction development rather than leaving it until the very end.

---

## 10. Working conventions and guardrails

- Use Godot 4.7.2 and GDScript.
- Run the full headless suite with:
  `godot --headless --path . -s res://tests/run_tests.gd`
- Prefer small, scoped implementation prompts.
- Inspect and plan before major changes.
- Do not perform broad repository scans or repeatedly read unchanged files.
- Keep functional systems ahead of visual polish.
- Keep simulation logic separate from presentation.
- Preserve existing systems and tests; investigate regressions rather than weakening tests.
- Use Git checkpoints before major milestones.
- Do not expand scope without a clear reason.
- When directly modifying project files, provide complete contents of every modified file.
- For Cursor reports, provide concise summaries rather than full source dumps.
- Prefer FFmpeg whenever it is a suitable option for media work.
- For videos: no more than five clips, prepare start and end frames for every clip before construction, and no more than three moving parts.
- Do not spend additional Cursor usage until the allowance resets unless explicitly deciding that a task is worth the cost.

## Current next action

**After the Cursor allowance resets, validate the Knight Battle trial and proceed with combined battlefield presentation:** first render existing environments in live battles, then add weather/surface-condition presentation and a repeatable environment test scenario. Keep hit/death/corpse aftermath and the Footman pipeline queued behind those validation steps. Battle Trials Stage 3 remains planned and can be reprioritised against the current visual milestone.

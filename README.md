# Auto Battler

An indie auto-battler built with **Godot 4** and **GDScript**, intended for a future Steam release.

This repository contains the project foundation (main menu, game-flow manager, data-driven content pipeline), the **Milestone 1 battle prototype** (automatic battles with health bars, victory/defeat detection and a Restart button) and an **Army Management screen** where you choose which unit types to deploy. Recruitment, evolution, inventory, items, saving and campaign progression are not implemented yet.

## Running the project

1. Install Godot 4.4 or newer (the standard build, not .NET). The project is also verified on 4.7.
2. Open Godot, click **Import**, and select `project.godot` in this folder.
3. Press **F5** (Play). The main menu is the main scene.

Command line alternative:

```
godot --path . 
```

No plugins or third-party dependencies are required.

## Folder structure

```
res://
├── project.godot
├── scenes/            Gameplay-level scenes (one folder per feature)
│   ├── main_menu/       main_menu.tscn  (main scene)
│   ├── army/            army_screen.tscn (army management)
│   ├── game/            game.tscn       (battle screen: HUD + battle view)
│   └── battle/          battle_view.tscn, unit_view.tscn
├── scripts/
│   ├── autoload/        Global singletons (EventBus, GameData, GameManager)
│   ├── logic/           Pure gameplay logic. No nodes, no UI.
│   │                      battle_unit.gd, battle_simulation.gd, battle_setup.gd,
│   │                      army_state.gd, game_session.gd
│   └── presentation/    Scripts attached to scenes/UI. Display only.
│                          battle_view.gd, unit_view.gd, game_scene.gd, ...
├── tests/             Automated tests (run_tests.gd)
├── data/              Content instances (.tres), one folder per category
│   ├── units/
│   ├── abilities/
│   ├── items/
│   └── enemies/
├── resources/
│   └── definitions/     Custom Resource classes that define the data schema
├── ui/
│   ├── themes/          Shared Theme (default_theme.tres)
│   ├── settings/        Settings overlay scene
│   └── components/      Reusable UI widgets (empty for now)
├── assets/
│   ├── art/             Sprites and textures
│   └── fonts/
└── audio/
    ├── music/
    └── sfx/
```

## Architecture

### Logic is separate from presentation
- `scripts/logic/` holds plain classes (`RefCounted`) with no dependency on scenes or UI. `GameSession` is the first one and represents the state of one playthrough.
- `scripts/presentation/` holds scripts that only display state and forward user input. They never contain game rules.
- Rule of thumb: logic should be runnable and testable without loading any scene.

### Data-driven content
- Schemas live in `resources/definitions/`. Every definition extends `GameDefinition` (`id`, `display_name`, `description`, `icon`). Concrete types: `UnitData`, `AbilityData`, `ItemData`, `EnemyData`.
- Content instances are `.tres` files under `data/<category>/`.
- The `GameData` autoload scans those folders at startup and provides lookups: `GameData.get_unit(&"knight")`, `GameData.get_all(GameData.CATEGORY_ITEMS)`, etc.
- **To add content:** create a new Resource of the right type in the Godot editor (or copy an existing `.tres`), give it a unique `id`, and save it in the matching `data/` folder. No code changes are needed.
- Definitions reference each other by `id` (for example, a unit lists `ability_ids`), not by direct object reference. This avoids load-order and circular-reference problems.
- Definitions are immutable content. Runtime state (current HP, cooldowns) belongs in logic classes, never on the resources.

### Battle prototype (Milestone 1)
Press **New Game** to open the Army Management screen (see below), then **Start Battle**. The default army is 3 Footmen against 5 enemy Goblins. Every soldier has a team halo, blue for yours and red for the enemy, so your Goblins and the enemy Goblins can be told apart. The fight begins after a one-second pause so you can see the starting formations. Use **Restart Battle** to replay it, or **Main Menu** to leave. The VICTORY / DEFEAT text appears in the top bar, outside the arena, so it never covers the soldiers.

- **Logic** (`scripts/logic/`): `BattleSimulation` runs the fight in fixed 1/60 s ticks, so results are identical regardless of frame rate. `BattleUnit` is one soldier's runtime state. `BattleSetup` builds a simulation from `GameData` and lays units out in formation; it holds the hard-coded first battle, which later encounters will replace.
- **Presentation** (`scripts/presentation/`): `BattleView` owns the simulation, feeds it frame time, and creates one `UnitView` per soldier. `UnitView` draws placeholder shapes and a health bar and plays cosmetic effects: a lunge and slash arc for an attack, a white flash, recoil and floating damage number for a hit, and a grey shrinking fade for a death. Neither makes any gameplay decision.
- **Rules:** each soldier targets the nearest living enemy and keeps that target until it dies, walks until the target is within `attack_range`, then attacks whenever its cooldown allows. The battle ends in Victory when all goblins are dead, or Defeat when all footmen are dead (Defeat wins if both happen on the same tick).
- **Damage** is computed in one place, `BattleSimulation.calculate_damage()`. Rebalance there.
- **Unit stats** (`UnitData`): `move_speed` is walking speed in pixels per second and `attack_range` is the gap between body edges in pixels. `attack_speed` is a multiplier on the ability's cooldown (effective cooldown = ability cooldown / `attack_speed`). Walking and attacking never affect each other.
- **Crowding:** soldiers closer than their body size plus `PERSONAL_SPACE` (10 px) are pushed apart using a spatial hash, so the cost grows with the number of units rather than the number of pairs. `PERSONAL_SPACE` must stay below every unit's `attack_range` (currently 18 px). A soldier that is walking but not getting closer for 0.4 s picks another target if one exists and strafes briefly, so nobody stays stuck.
- **Army size:** nothing assumes 8 soldiers. An earlier headless run of 150 vs 150 finished correctly at roughly 1.3 ms per tick (measured before the spacing change); the permanent tests cover 8 vs 8 and 40 vs 40. Targeting still scans every unit when a soldier needs a new target, which will need a faster lookup for much larger armies.

To add a new unit or enemy, add `.tres` files under `data/units/` and `data/enemies/`; to change the battle, edit `BattleSetup.create_first_battle()`.

**Balance** lives in the data files: `data/units/footman.tres`, `data/units/goblin_grunt.tres` and `data/abilities/strike.tres` (health, attack, defense, `move_speed`, `attack_range`, `attack_speed`, ability cooldown and power). The damage formula itself is `BattleSimulation.calculate_damage()`.

### Army Management
- **Rules** live in `ArmyState` (`scripts/logic/army_state.gd`, pure logic). There is exactly one population number per unit type: the total owned, including any deployed soldiers. Owning 25 Footmen means 25 whether or not they are deployed. The cap is 40 owned per type, and there are 3 deployment slots.
- **Deploying** a unit type puts it into a slot and sends its **entire** owned population into battle; undeploying returns it to reserve without changing how many are owned. The cap limits ownership, not how many deploy.
- **The army belongs to the session** (`GameSession.army`), so it survives battles and Restart. `BattleSetup.create_battle(content, army)` only reads it. A new run starts with 3 Footmen (deployed) and 5 Goblins (in reserve). The enemy side is still a fixed group of 5 Goblins. `BattleSetup.create_first_battle()` is unchanged.
- **Flow:** Main Menu, New Game, Army Management, Start Battle. The battle screen's **Army** button returns to the army screen without changing anything.
- **Development / testing controls:** the orange panel on the army screen (+/- population buttons) is a temporary stand-in for recruitment so the cap can be tried. It is not part of the intended game and should be deleted once real recruitment exists.
- **Saving:** nothing is written to disk. `ArmyState.to_dict()` and `from_dict()` give a plain, JSON-friendly form for a future save system; `from_dict()` clamps or ignores anything invalid.
- **Known limits:** large armies are visually busy because every soldier draws its own health bar, and formations start to overflow the arena past roughly 100 soldiers on one side.

### Running the tests
`tests/run_tests.gd` is one small script with about 85 checks: data loading, victory, defeat (including both sides dying on the same tick), deterministic results, the damage formula, `attack_speed` vs `move_speed`, spacing, first-battle balance (casualties on both sides), crowd safety, and the real game scene (restart, Main Menu, result label placement, real-time progress). Run it from the project folder:

```
godot --headless --path . -s res://tests/run_tests.gd
```

It prints PASS or FAIL for each check and exits with the number of failures, so 0 means everything passed. After adding new scripts, run `godot --headless --path . --import` once first so Godot registers them. Godot may print "ObjectDB instances leaked" warnings when the script exits; they have not affected any result.

### Loose coupling
- `EventBus` is a signals-only autoload. Systems emit and subscribe to events there instead of referencing each other directly. Add new signals as new systems appear.
- `GameManager` owns high-level flow (`MAIN_MENU` / `IN_GAME`) and is the only code that changes scenes. UI calls `GameManager.start_new_game()`, `return_to_main_menu()` and `quit_game()`.

### Autoloads (Project Settings > Globals)
| Name | Purpose |
|------|---------|
| `EventBus` | Global signal hub |
| `GameData` | Loads and serves content definitions |
| `GameManager` | Scene transitions and the current `GameSession` |

## Conventions
- Files and folders use `snake_case`; classes use `PascalCase` via `class_name`.
- Scenes live in `scenes/` (or `ui/` for UI-only scenes); their scripts live in `scripts/presentation/`.
- Use `%UniqueName` nodes in scripts instead of long node paths.
- Commit the generated `*.uid` files that Godot 4.4+ creates next to scripts. Do not commit the `.godot/` folder (it is git-ignored).

## Suggested next steps
1. Replace `BattleSetup.create_first_battle()` with data-driven encounters.
2. Add `EventBus` signals (e.g. battle started/ended) once other systems need to react to battles.
3. Add battle speed controls and a skip option (the simulation already takes plain time deltas).
4. Build real settings (audio/video) in `ui/settings/`.

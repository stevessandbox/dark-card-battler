# Auto Battler

An indie auto-battler built with **Godot 4** and **GDScript**, intended for a future Steam release.

This repository contains the project foundation (main menu, game-flow manager, data-driven content pipeline), the **Milestone 1 battle prototype** (automatic battles with health bars, victory/defeat detection and a Restart button) an **Army Management screen** where you choose which unit types to deploy, and a **Campaign Map** with one playable region (Battle, Camp and Boss encounters). Battle rewards and trading Provisions with camp vendors are in. Evolution, inventory, items, persistent HP, saving to disk, narrative events and further regions are not implemented yet.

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
│   ├── campaign/        campaign_map.tscn, camp_screen.tscn
│   ├── game/            game.tscn       (battle screen: HUD + battle view)
│   └── battle/          battle_view.tscn, unit_view.tscn
├── scripts/
│   ├── autoload/        Global singletons (EventBus, GameData, GameManager, DisplaySettings)
│   ├── logic/           Pure gameplay logic. No nodes, no UI.
│   │                      battle_unit.gd, battle_simulation.gd, battle_setup.gd,
│   │                      army_state.gd, campaign_state.gd, game_session.gd
│   └── presentation/    Scripts attached to scenes/UI. Display only.
│                          battle_view.gd, unit_view.gd, game_scene.gd, ...
├── tests/             Automated tests (run_tests.gd)
├── data/              Content instances (.tres), one folder per category
│   ├── units/
│   ├── abilities/
│   ├── items/
│   ├── enemies/
│   └── regions/         region_1.tres (the campaign map)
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
Press **New Game** to open the Campaign Map (see below) and choose a battle node. The default army is 3 Footmen; the number of enemy Goblins depends on the node. Every soldier has a team halo, blue for yours and red for the enemy, so your Goblins and the enemy Goblins can be told apart. The fight begins after a one-second pause so you can see the starting formations. Use **Restart Battle** to replay it, or **Main Menu** to leave. The VICTORY / DEFEAT text appears in the top bar, outside the arena, so it never covers the soldiers.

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
- **Flow:** the campaign map's **Army** button opens the army screen and **Back to Map** returns to the map. The battle screen's **Army** button also opens it without changing anything.
- **Recruiting:** the army screen does not edit populations. Soldiers are acquired by trading Provisions with camp vendors (see Provisions, rewards and trading below). The old temporary debug +/- controls have been removed.
- **Saving:** nothing is written to disk. `ArmyState.to_dict()` and `from_dict()` give a plain, JSON-friendly form for a future save system; `from_dict()` clamps or ignores anything invalid.
- **Known limits:** large armies are visually busy because every soldier draws its own health bar, and formations start to overflow the arena past roughly 100 soldiers on one side.

### Campaign Map and encounters
- **Data:** a region is a `RegionData` resource (`data/regions/region_1.tres`) holding `MapNodeData` entries: `id`, `display_name`, `type` (BATTLE, CAMP or BOSS), `next_ids` (where you can go next), `map_position` (screen layout) and, for fights, `enemy_id`, `enemy_count` and `enemy_stat_multiplier`. Region 1 has 11 nodes and three routes that split after the first fight and rejoin at the crossroads. `RegionData.validate()` checks unique ids, the start node, every exit, exactly one boss with no exits, no dead ends, every node reachable and no cycles; `GameData` reports problems at startup.
- **Rules** live in `CampaignState` (`GameSession.campaign`, pure logic). At the start only the start node can be entered. While the current encounter is unfinished only that node can be entered (so you can visit the army screen and retry after a defeat). Once it is resolved, only the nodes it leads to are available. Entering a node completes the previous one; completed and bypassed nodes can never be entered, so there is no going back. Resolving the boss completes the region.
- **Battles:** winning resolves the node and shows **Continue to Map**. Losing records nothing; **Restart Battle** and **Army** let you retry the same node, with no limit on retries. `BattleSetup.create_encounter_battle()` builds the fight from the node. The boss reuses the Goblin unit and enemy data with `enemy_stat_multiplier` 1.5 (it stacks on the enemy definition's own multiplier). With the starting army the boss cannot be beaten by the 3 Footmen alone; deploy the reserve Goblins too.
- **Camps** open a vendor (see Provisions, rewards and trading below). **Leave Camp** resolves the node and returns to the map; a camp pays no reward. There is no healing yet because soldier HP is not kept between battles.
- **Region complete:** after the boss the map shows a Region Complete banner with a return-to-menu button. There is no second region yet.
- **Saving:** nothing is written to disk. `CampaignState.to_dict()` and `from_dict(data, GameData)` give a JSON-friendly form for a future save system.

### Provisions, rewards and trading
- **Provisions** are the currency. They live on `GameSession` (`provisions`, starting at 60) and are shown on the campaign map and the camp screen.
- **Rewards:** winning an ordinary battle pays 15 Provisions and beating the boss pays 30 (`GameSession.BATTLE_REWARD` and `BOSS_REWARD`). Camps pay nothing and a defeat pays nothing. The battle screen shows the amount, for example "VICTORY  +15 Provisions".
- **A reward is paid once per encounter.** `GameSession.resolve_current_encounter()` is the single authoritative function: it marks the current node resolved and pays the reward only if that transition really happened just now. A resolved node cannot be entered again, a defeat never calls it, and a second call returns 0, so retrying or revisiting an encounter can never farm Provisions.
- **Vendors are data:** `VendorData` (`data/vendors/`) lists `VendorOffer` bundles (`unit_id`, `quantity`, `cost`). A camp `MapNodeData` names its vendor with `vendor_id` (default `camp_basic`). Test stock: 5 Footmen for 20 Provisions and 5 Goblins for 25 Provisions. Stock is unlimited; Provisions and the population cap are the only limits.
- **Trades** go through `GameSession.trade(offer)`. The player trades Provisions with the vendor for soldiers. It validates everything first (valid offer, recruitable unit, enough Provisions, room under the cap of 40) and only then changes Provisions and the owned population together; any failure changes nothing. A bundle that would pass the cap is rejected whole, never trimmed, so you are never charged for soldiers who do not arrive. `check_trade()` answers the same question without changing anything and drives the Trade buttons.
- **Deployment is never touched by trading.** New soldiers wait in reserve unless their type is already deployed, in which case the whole larger population fights.
- **Saving:** Provisions have no save form yet (`GameSession` itself is not saved).

### Display and scaling
- **Design resolution** stays 1280x720. Godot scales everything to the window: `display/window/stretch/mode` is `canvas_items` (crisp scaling of all 2D content and UI) and `aspect` is `expand` (the 16:9 design area keeps its proportions and wider or taller windows get extra room instead of black bars or cropping).
- **Default window** is 1920x1080 (`window_width_override` / `window_height_override`), shrunk at startup to 90% of the usable screen on small monitors. **Minimum** is 1280x720. The window is resizable.
- **`DisplaySettings` autoload** (`scripts/autoload/display_settings.gd`) owns all of this and is separate from gameplay and campaign logic. It offers three distinct modes, selectable in the Settings panel (each shows a one-line description). The choice is **not saved** yet; every run starts Windowed.
  - **Windowed:** the normal decorated, resizable window (title bar, minimise, maximise, close). Its size, position and maximised state are remembered when you leave it and restored when you return from either other mode.
  - **Borderless Windowed:** the borderless window flag, sized and placed to cover the usable desktop area (the screen minus the taskbar). No fullscreen mode is used.
  - **Exclusive Fullscreen:** Godot's exclusive fullscreen window mode, covering the whole monitor at its resolution. Switching goes through a plain window first because asking for it straight from the borderless window did not work in testing.
  - Godot's other fullscreen mode is not used; it looked almost identical to the exclusive one in an exported build.
- **Centring:** the battle arena and the campaign map use fixed 1280x720 coordinates, so on 16:10 or ultrawide windows `BattleView` and the map layers are shifted by `DisplaySettings.design_offset()` to stay centred. Simulation coordinates, arena size and node positions are unchanged. Full-screen UI (menus, army, camp, HUD) stretches by anchors and needs no offset.
- **Headless and editor safety:** window calls are skipped under the headless display server (the tests) and when the game is embedded in the editor, where the editor owns the window.
- **Editor tip:** if the game looks small inside the editor's Game tab, that tab is showing the game window at its own size. Set its size mode to stretch, or turn off game embedding (Editor Settings > Run > Window Placement) to run in a normal window.

### Running the tests
`tests/run_tests.gd` is one small script with about 269 checks: data loading, victory, defeat (including both sides dying on the same tick), deterministic results, the damage formula, `attack_speed` vs `move_speed`, spacing, first-battle balance (casualties on both sides), crowd safety, the real game scene (restart, Main Menu, result label placement, real-time progress), the army screen, region validation, campaign rules, the scene flow from map to battle, camp and boss, vendor trades, encounter rewards (paid once, never on defeat or at camps), and display configuration (window limits, display modes, layout offsets for 16:9, 16:10 and ultrawide). Run it from the project folder:

```
godot --headless --path . -s res://tests/run_tests.gd
```

It prints PASS or FAIL for each check and exits with the number of failures, so 0 means everything passed. After adding new scripts, run `godot --headless --path . --import` once first so Godot registers them. Godot may print "ObjectDB instances leaked" warnings when the script exits; they have not affected any result.

### Loose coupling
- `EventBus` is a signals-only autoload. Systems emit and subscribe to events there instead of referencing each other directly. Add new signals as new systems appear.
- `GameManager` owns high-level flow (`MAIN_MENU`, `CAMPAIGN_MAP`, `ARMY_MANAGEMENT`, `IN_GAME`, `CAMP`) and is the only code that changes scenes. UI calls `start_new_game()`, `open_map()`, `open_army_screen()`, `select_node()`, `resolve_current_node()`, `return_to_main_menu()` and `quit_game()`.

### Autoloads (Project Settings > Globals)
| Name | Purpose |
|------|---------|
| `EventBus` | Global signal hub |
| `GameData` | Loads and serves content definitions |
| `GameManager` | Scene transitions and the current `GameSession` |
| `DisplaySettings` | Window size limits, display mode (Windowed / Borderless Windowed / Exclusive Fullscreen) and layout centring |

## Conventions
- Files and folders use `snake_case`; classes use `PascalCase` via `class_name`.
- Scenes live in `scenes/` (or `ui/` for UI-only scenes); their scripts live in `scripts/presentation/`.
- Use `%UniqueName` nodes in scripts instead of long node paths.
- Commit the generated `*.uid` files that Godot 4.4+ creates next to scripts. Do not commit the `.godot/` folder (it is git-ignored).

## Suggested next steps
1. Retune the encounters, rewards and vendor costs now that Provisions can be earned.
2. Add persistent soldier HP, then real camp healing.
3. Build Region 2 and the boss-to-next-region transition.
4. Add `EventBus` signals (e.g. battle started/ended) once other systems need to react to battles.
3. Add battle speed controls and a skip option (the simulation already takes plain time deltas).
4. Build real settings (audio/video) in `ui/settings/`.

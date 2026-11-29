# Auto Battler

An indie auto-battler built with **Godot 4** and **GDScript**, intended for a future Steam release.

This repository currently contains only the project foundation: a main menu, a placeholder game scene, a game-flow manager, and a data-driven content pipeline. Combat, inventory and progression are not implemented yet.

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
│   └── game/            game.tscn       (placeholder gameplay scene)
├── scripts/
│   ├── autoload/        Global singletons (EventBus, GameData, GameManager)
│   ├── logic/           Pure gameplay logic. No nodes, no UI.
│   └── presentation/    Scripts attached to scenes/UI. Display only.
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
1. Add a battle logic module in `scripts/logic/` (turn/tick simulation) that works from `UnitData` and `AbilityData`.
2. Add a board/battle view in `scenes/game/` that renders that simulation.
3. Add events to `EventBus` for the new systems.
4. Build real settings (audio/video) in `ui/settings/`.

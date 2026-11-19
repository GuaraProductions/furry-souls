# CLAUDE.md

Souls-like action RPG in Godot, inspired by Dark Souls 3.

MVP scope: `docs/ESCOPO.md`. Do not build anything outside it without user approval.

## Stack

- Godot 4.7, GDScript 2.0, 3D, Forward Plus renderer, Jolt Physics, D3D12 driver on Windows.
- GUT 9.7.1 for tests. `gdscript-linter` 3.3.0 for static analysis.
- Code goes in `game/`. Tests go in `test/`.

## Project layout and dependency direction

Layers, from top to bottom:

```
game/level  ->  game/ui  ->  game/entity  ->  game/system  ->  game/data
```

- `level`: level scenes (arenas, areas). They assemble entities, UI and systems.
- `ui`: HUD, menus, prompts.
- `entity`: player, enemies, bosses, interactables.
- `system`: combat, stamina, lock-on, camera, checkpoints.
- `data`: `Resource` classes and `.tres` files (stats, weapons, attacks).

Rules:
- A layer imports only from layers below it. Lower layers never import upper layers.
- A lower layer talks upward only through signals.

## Rules

- **Signals up, calls down.** Children emit signals. Parents call methods on children. Siblings go through the parent or a shared resource.
- **Signal naming.** Events use past tense (`health_changed`). Handlers use `_on_<source>_<signal>`. Disconnect or free anything that outlives its owner.
- **One responsibility per script.** Build behavior from small component nodes.
- **Scene unique names.** Use `%NodeName`. Do not use absolute or long relative node paths.
- **Instantiation.** Do not add raw base nodes (`Label.new()`) to the tree. Use component scenes.
- **Resource loading.** Load scenes and resources by `uid://`, not by path. UIDs survive file moves.
- **No `preload()` of GDScript files.** `class_name` classes are global.
- **No magic strings.** Group names (`Groups`), animation names (`AnimNames`), and physics layers (`PhysicsLayers`) are `const` or enums. A typo in a string fails at runtime. A constant fails at parse time.
- **Input actions come from `PlayerControls`.** `game/data/player_controls.tres` holds one `StringName` per InputMap action. Consumers receive it with `@export var controls: PlayerControls` and check `controls.missing_actions()` in `_ready()`. `test/test_player_controls.gd` fails when an action is not in the InputMap.
- **Export hygiene.** Group tunables with `@export_group`. Bound them with `@export_range`. Check every exported resource for null in `_ready()` and report with `push_warning` (or `GameLogger` when it exists).
- **Await safety.** After any `await`, check `is_instance_valid(self)` before you use state.
- **Performance.** Keep `set_process(false)` by default. Use `_physics_process` for movement and `_process` for visuals. Pool frequently spawned nodes. Use `queue_free()`, never `free()`, on nodes in the tree. Do not allocate arrays, dictionaries, or strings each frame in hot paths.
- **Autoloads.** Allowlist: none yet. Adding an autoload needs user approval and a one-line reason.
- **Editor tooling.** When a process needs resource analysis (balance checks, level validation, broken references), propose an editor plugin or `@tool` script. Ask the user first. It must run with one click or one headless command. Document how to run it here.

## Code style (GDScript 2.0)

- Static typing everywhere: `var name: Type = value`, `func name() -> void:`. Use typed collections (`Array[Enemy]`, `Dictionary[String, int]`). Do not use untyped `Variant` without a comment that says why.
- Use explicit `@onready` and `@export`.
- Godot 4 syntax only:
  - `callable.call_deferred(args)`, not `call_deferred("name", args)`.
  - `await signal_name`, not `yield(...)`.
  - `signal_name.emit(args)` and `signal_name.connect(callable)`, not `emit_signal(...)` or string `connect(...)`.

## Dependency injection (convention for code not yet written)

- Share state with `@export` `Resource` subclasses wired in the editor. Example: `@export var stats: CharacterStats`.
- The shared `Resource` must exist on disk as a `.tres` file. Godot loads a `.tres` once and gives the same instance to every reference. A sub-resource embedded in a scene, or a `Resource` from `new()` or `duplicate()`, is a separate instance and shares nothing.
- Each character has its own `.tres`. Two characters that point to the same `.tres` share the same state.
- Do not add an `EventBus` autoload until the user approves it.

## Logging (convention for code not yet written)

- The logger autoload is named `GameLogger`. Never name it `Logger`. Godot has a native `Logger` class, and the names collide.
- Until `GameLogger` exists, use `push_warning` and `push_error`. Do not leave `print` calls in `game/`.
- Test scripts report through GUT assertions, not through the logger.

## Planned features (not defined yet)

- Dev console with bug tracking by command. The user will define it later. Do not build it now.

## Task execution

`Edit -> Run Tests -> Lint -> Verify`. Lint every touched `game/` file.
Write a failing test first for each bug fix. Anything with logic needs a GUT test: state machines, damage and stamina math, lock-on target choice, scoring. Pure visuals and layout need no test.

## Godot CLI

- Binary: `GODOT4_BIN` env var. Fallback: PATH, then `C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe`. Use the headless/tools binary for CLI work.
- Tests (PowerShell): `& $env:GODOT4_BIN --headless -s res://addons/gut/gut_cmdln.gd -gexit`
- One test file: add `-gconfig= -gtest=res://test/test_x.gd`. Without the empty `-gconfig=`, GUT also reads the `dirs` in `.gutconfig.json` and runs every test.
- Import first: `& $env:GODOT4_BIN --headless --import`. Run it on a fresh checkout (`.godot/` is not in git) and after you add a `.tres`, `.tscn`, or asset. Without it, `uid://` paths do not load.
- Test files: `test/test_<class_snake_case>.gd`, one per class, extending `GutBaseTest`. Prefer GUT doubles over real autoloads.

## GDScript linter

```
& $env:GODOT4_BIN --headless --script res://addons/gdscript-linter/analyzer/analyze-cli.gd -- --top 15 game/<dir>/
```

- The `--` before the linter flags is required.
- Exit code: 0 clean, 1 warnings, 2 critical (blocking).
- Limits come from `gdlint.json`. `addons/` and `test/` are excluded.
- The linter sees a function only on a line that starts with `func `. It does not see `static func`, so it counts a static function as part of the function above it. Put static functions above the first `func` in the file.
- Suppress an intentional violation inline with `# gdlint:ignore-line:<rule-id>` (or `-next-line`, `-function`, `-file`). Never disable a check for the whole project.

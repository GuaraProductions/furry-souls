# CLAUDE.md

Souls-like action RPG in Godot, inspired by Dark Souls 3.

MVP scope: the [Furry Souls board](https://github.com/orgs/GuaraProductions/projects/3) and the archived [ESCOPO.md](https://github.com/GuaraProductions/furry-souls/blob/f2ecd8c6a46b17c2f768587566ce923f2f4d6145/docs/ESCOPO.md). The `docs` folder is only in the git history (`git show f2ecd8c:docs/ESCOPO.md`). Do not build anything outside it without user approval.

## Stack

- Godot 4.7, GDScript 2.0, 3D, Forward Plus renderer, Jolt Physics, D3D12 driver on Windows.
- GUT 9.7.1 for tests. `gdscript-linter` 3.3.0 for static analysis.
- Code goes in `game/`. Tests go in `test/`.

## Project layout and dependency direction

Layers, from top to bottom:

```
game/dev  ->  game/level  ->  game/ui  ->  game/entity  ->  game/system  ->  game/data
```

- `dev`: developer console, debug commands, bug reports. Nothing imports it.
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
- **One scene per feature.** Nodes that only talk to each other go in one scene, with a root script that wires them. The owner calls one method on the root (for example `bind(level)`). Example: `game/dev/dev_tools.tscn`.
- **Signal naming.** Events use past tense (`health_changed`). Handlers use `_on_<source>_<signal>`. Disconnect or free anything that outlives its owner.
- **One responsibility per script.** Build behavior from small component nodes.
- **Shallow call stacks.** Code must be easy to read and to debug. This rule applies to all code in `game/`, not only to state machines.
  - From an entry point (engine callback or signal handler) to the function that does the work: 3 calls or fewer. Check it with `call_depth.py` (see "Call depth check").
  - `super` calls, engine or addon frames, logger calls and pure queries (return a value, change nothing) do not count.
  - `State.enter` and `State.exit` end one count and start a new one.
  - Do not add a function that only forwards a call. Call the target directly.
  - Prefer queries to forwarding: the owner asks a child a question (`accepts_actions() -> bool`), then the owner does the call. The query returns, so it does not stay in the stack.
  - Do not hide depth with `call_deferred`, `await` or an extra signal. They remove the origin of the call from the stack.
  - Do not merge unrelated responsibilities or copy code to get to 3. If a flow needs more calls, write `# call-depth:ignore <reason>` above the entry point.
  - Existing code can be deeper. Reduce it when you change that flow, or in a separate refactor.
- **State machines.** States are child nodes of `StateMachine`. The node name is the state id.
  - States do not route input. The owner reads the input, asks the current state if it accepts actions, and calls `try_action`. Target flow: owner -> `try_action` -> `transition_to` -> `enter`.
  - Tunables of a state are `@export` on that state, not `const` and not on the owner. Keep `const` only for ids and message keys.
  - Variants of a state (attacks, combos) are child nodes of that state, not arrays in a resource. Examples: `BossAttack` (and subclasses like `BossGapCloserAttack`, `BossLeapAttack`, `BossGrabAttack`) under the boss `Attack` state, `EnemyAttack` under the enemy `Attack` state, `PlayerAttack` / `PlayerLeapAttack` under `AttackState`. The state reads its children in `_ready()` and delegates attack-specific execution and animation events to the active attack node.
- **Scene unique names.** Use `%NodeName`. Do not use absolute or long relative node paths.
- **Cache scene-tree nodes with `@onready`.** Get each node once in a typed `@onready` var (`@onready var _health: HealthComponent = %Health`). Do not use `%NodeName` or `get_node()` in function bodies. Exception: `_enter_tree()` runs before `@onready` vars are set, so use `%NodeName` there.
- **Instantiation.** Do not add raw base nodes (`Label.new()`) to the tree. Use component scenes.
- **Resource loading.** Load scenes and resources by `uid://`, not by path. UIDs survive file moves.
- **No `preload()` of GDScript files.** `class_name` classes are global.
- **No magic strings.** Group names (`Groups`), animation names (`AnimNames`), and physics layers (`PhysicsLayers`) are `const` or enums. A typo in a string fails at runtime. A constant fails at parse time.
- **Closed sets of ids are enums.** Commands, subcommands and modes are an `enum`, not one `const` per id. When more than one file uses the set, put the enum in a `RefCounted` class with `name_of()` and `parse()` helpers. Example: `DevCommandId`.
- **One source of truth.** When data drives UI or help text (names, labels, usage lines), keep it in one place: an `@export` or a `.tres`. Add a test that fails when the code and the data do not match. Example: `command_help` and `test_dev_commands.gd`.
- **Input actions come from `PlayerControls`.** `game/data/player_controls.tres` holds one `StringName` per InputMap action. Consumers receive it with `@export var controls: PlayerControls` and check `controls.missing_actions()` in `_ready()`. `test/test_player_controls.gd` fails when an action is not in the InputMap.
- **Export hygiene.** Group tunables with `@export_group`. Bound them with `@export_range`. Check every exported resource for null in `_ready()` and report with `push_warning` or `GameLogger.warn`.
- **Await safety.** After any `await`, check `is_instance_valid(self)` before you use state.
- **Performance.** Keep `set_process(false)` by default. Use `_physics_process` for movement and `_process` for visuals. Pool frequently spawned nodes. Use `queue_free()`, never `free()`, on nodes in the tree. Do not allocate arrays, dictionaries, or strings each frame in hot paths.
- **Autoloads.** Allowlist: `GameLogger` (`game/system/log/log_service.gd`): one log entry point for every layer, with the engine error tap. Adding an autoload needs user approval and a one-line reason.
- **Editor tooling.** When a process needs resource analysis (balance checks, level validation, broken references), propose an editor plugin or `@tool` script. Ask the user first. It must run with one click or one headless command. Document how to run it here.

## Code style (GDScript 2.0)

- Static typing everywhere: `var name: Type = value`, `func name() -> void:`. Use typed collections (`Array[Enemy]`, `Dictionary[String, int]`). Do not use untyped `Variant` without a comment that says why.
- Use explicit `@onready` and `@export`.
- **Code regions (`#region` / `#endregion`)**: Use `#region` blocks in `game/` scripts with 50+ lines and multiple logical sections (skip short scripts and constant/enum-only files; never in `addons/` or `test/`). Include only non-empty regions in this order:
  1. `#region Constants & Signals`
  2. `#region Exports`
  3. `#region State` (state vars and `@onready` refs)
  4. `#region Static Helpers` (must stay above the first `func` for `gdscript-linter`)
  5. `#region Lifecycle` (`_enter_tree`, `_ready`, `_exit_tree`, `_process`, `_physics_process`, state `enter`/`exit`/`physics_update`)
  6. `#region Public API`
  7. `#region Helpers` (private `_` methods)
  8. `#region Signal Handlers` (`_on_` handlers)
- Godot 4 syntax only:
  - `callable.call_deferred(args)`, not `call_deferred("name", args)`.
  - `await signal_name`, not `yield(...)`.
  - `signal_name.emit(args)` and `signal_name.connect(callable)`, not `emit_signal(...)` or string `connect(...)`.

## Dependency injection (convention for code not yet written)

- Share state with `@export` `Resource` subclasses wired in the editor. Example: `@export var stats: CharacterStats`.
- The shared `Resource` must exist on disk as a `.tres` file. Godot loads a `.tres` once and gives the same instance to every reference. A sub-resource embedded in a scene, or a `Resource` from `new()` or `duplicate()`, is a separate instance and shares nothing.
- Each character has its own `.tres`. Two characters that point to the same `.tres` share the same state.
- Do not add an `EventBus` autoload until the user approves it.

## Logging

- The logger autoload is named `GameLogger` (class `LogService`). Never name it `Logger`. Godot has a native `Logger` class, and the names collide.
- New code logs with `GameLogger.debug/info/warn/error(LogCategory.X, text)`. Categories are `const` in `LogCategory`, levels in `LogEntry.Level`. Before you build an expensive text in a hot path, check `GameLogger.is_enabled(category, level)`.
- Existing `push_warning` and `push_error` calls stay. The engine tap copies them into the log as category `engine`.
- Do not leave `print` calls in `game/`.
- Test scripts report through GUT assertions, not through the logger.

## Developer console

Contract and scope (archived): `git show f2ecd8c:docs/dev/CONTRATOS.md`.

- Open with the key left of `1` (action `dev_console`). The game pauses. `help` lists the commands. Tab completes.
- `exec <name>` runs `game/dev/cfg/<name>.cfg` (or `user://cfg/<name>.cfg`). Example: `exec boss_p2`.
- `bug <note>` writes `reports/issues/<NNNN>-<slug>/issue.json` and `screenshot.png` (not in git). To fix a bug, read that folder first.
- `log <category> debug` shows a category in the console. The log file is `user://logs/game.log`.
- `game/dev/dev_tools.tscn` holds the console UI, `Commands` and `IssueRecorder`. `Main` only calls `%DevTools.bind(level)`.
- To add a command:
  1. Add a key to `enum Id` in `game/dev/dev_command_id.gd`. The typed name is the key in lower case.
  2. Add an entry to `command_help` on the `Commands` node in `dev_tools.tscn` (`name` → `"<arguments> - <description>"`).
  3. Add `func _cmd_<name>(arguments: PackedStringArray) -> PackedStringArray` to `dev_commands.gd`.
  `test_dev_commands.gd` fails when one of the three is missing. Refer to a command in code as `DevCommandId.Id.X`, never as a string.

## Task execution

`Edit -> Run Tests -> Lint -> Verify`. Lint every touched `game/` file. Run the call depth check after you change code in `game/`. Do not add new warnings.
Write a failing test first for each bug fix. Anything with logic needs a GUT test: state machines, damage and stamina math, lock-on target choice, scoring. Pure visuals and layout need no test.

### What is a test

The test suite has only two types of tests:

| Type | Tests | Examples |
|---|---|---|
| Unit test | One class or component and its behavior. | Damage math, state transitions, stamina regen, lock-on choice, signal emission. |
| E2E test | A full user flow through the menus. | Start a game from the main menu, pause and quit. |

Do not write tests for these items:

| Do not test | Example | Where it goes |
|---|---|---|
| Scene layout and positions | Spawn points are 8–12 m apart. | No check. |
| Asset and animation data | Each clip has one hitbox window, durations match a table. | Editor validator (`@tool`), with user approval. |
| Tunable default values | `total_time() == 9.0`. | No check. |
| Code conventions | `is_processing()` is false by default. | Linter or code review. |
| Trivial getters or loads | `get_camera()` is not null, a `.tres` loads. | No check. |
| Placeholders | `assert_true(true)`. | No check. |
| Level integration with real physics | Enemy walks to the player in the arena. | Manual playtest. |

Exception: `test/test_player_controls.gd` checks the InputMap. Keep it.

## Godot CLI

- Binary: `GODOT4_BIN` env var. Fallback: PATH, then `C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe`. Use the headless/tools binary for CLI work.
- Tests (PowerShell): `& $env:GODOT4_BIN --headless -s res://addons/gut/gut_cmdln.gd -gexit`
- One test file: add `-gconfig= -gtest=res://test/test_x.gd`. Without the empty `-gconfig=`, GUT also reads the `dirs` in `.gutconfig.json` and runs every test.
- Import first: `& $env:GODOT4_BIN --headless --import`. Run it on a fresh checkout (`.godot/` is not in git) and after you add a `.tres`, `.tscn`, or asset. Without it, `uid://` paths do not load.
- After you add a script with a new `class_name`, run the import **two times**. The first run does not update the class cache, so the tests fail with `Could not find type`.
- Smoke check: run the headless scene before and after the change. Filter `ERROR|WARNING`, not only `ERROR`. Report only the lines that are new.
- Boss fight test scene (manual playtest): open `game/level/test/boss_test.tscn` and press F6. Headless smoke run: `& $env:GODOT4_BIN --headless res://game/level/test/boss_test.tscn --quit-after 300`. Tune `BossTestArena` exports in `boss_test_arena.tscn`.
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
- The `todo-comment` rule reads `BUG` and `DEBUG` in code (an enum key, `LogEntry.Level.DEBUG`) as a `BUG:` tag. Suppress it in that file with `# gdlint:ignore-file:todo-comment`.

## Call depth check

```
python tools/lint/call_depth.py --setup   # one time: installs into tools/lint/.venv
python tools/lint/call_depth.py           # checks game/, limit 3
```

- It is separate from the GDScript linter, which reads one file at a time. It uses `sangsik-gdscript-graph` (fixed commit, without its MCP server) to resolve the calls.
- Exit code: 0 clean, 1 warnings, 2 the check could not run. Each warning shows the full path of the calls.
- It is a static check. It shows the longest possible path, not the path of one run. An `info` line shows a call that it cannot resolve.
- The code that existed before this check has warnings. Reduce them when you change that flow.
- After you change the tool, run its tests: `tools/lint/.venv/Scripts/python tools/lint/test_call_depth.py`. They are Python tests. GUT does not run them.

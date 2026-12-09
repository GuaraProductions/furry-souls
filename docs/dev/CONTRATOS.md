# Console de dev e logging: contratos entre os pacotes

Cada pacote entrega exatamente a API abaixo. Não mude um arquivo fora da coluna "Dono de" do seu pacote.
Se o contrato não basta, pare e relate. Código e comentários em inglês. Siga o `CLAUDE.md`.

Referência: o console do projeto `D:\code\cry-of-godot\game\dev\` (e os testes em `D:\code\cry-of-godot\test\`).
Leia o arquivo de lá antes de portar. Adapte às regras do `CLAUDE.md` deste projeto (uid, `%Nome`, sem `preload` de `.gd`, sem strings mágicas, `PlayerControls`).

## 0. Brief

- **Valor:** para o desenvolvedor, que perde tempo para chegar em cada situação de teste e perde o contexto dos bugs, isto dá um console que leva a qualquer situação em segundos e registra o bug com o contexto completo.
- **Fatia:** B (console + `bug` + GameLogger + comandos para chegar na situação).
- **Fora da fatia:** overlays visuais (hitbox, estado da IA), frame step, snapshots de save, console na cena `boss_test.tscn`, migrar os `push_warning` que existem para o `GameLogger`.
- **Sinal de sucesso:** do jogo aberto, `exec boss_p2` leva à fase 2 do boss em menos de 10 s; `bug <nota>` cria uma pasta com nota, estado, screenshot e log, e um agente usa a pasta para corrigir sem perguntar nada.

## 1. O que já existe (fase 0, não mudar)

| Arquivo | O que tem |
|---|---|
| `project.godot` | Ação `dev_console` (tecla física à esquerda do 1, `physical_keycode` 96) |
| `game/data/player_controls.gd` | `@export var dev_console: StringName = &"dev_console"`, também em `all_actions()` |
| `test/gut_base_test.gd` | `GutBaseTest extends GutTest`. Todo teste estende ele |

Camadas: `game/dev` é a camada **mais alta** (`dev -> level -> ui -> entity -> system -> data`). Nada abaixo importa `game/dev`.

## 2. Onda 1 (em paralelo)

### L Logging

**Dono de:** `game/system/log/*` (novo), `game/system/state/state_machine.gd`, a seção `[autoload]` de `project.godot` (só ela), `test/test_log_service.gd`, `test/test_log_entry.gd`, `test/test_engine_log_tap.gd`.

`LogCategory extends RefCounted` (`log_category.gd`)
- `const PLAYER, COMBAT, AI, BOSS, LEVEL, UI, DEV, ENGINE: StringName` (valores `&"player"`, `&"combat"`, ...)
- `const ALL: Array[StringName]` com todas, nessa ordem

`LogEntry extends RefCounted` (`log_entry.gd`)
- `enum Level { DEBUG, INFO, WARN, ERROR }`
- `var time_msec: int`, `var level: Level`, `var category: StringName`, `var text: String`
- `static func create(level, category, text) -> LogEntry` (usa `Time.get_ticks_msec()`)
- `static func level_name(level: int) -> String` → `"DEBUG"`, `"INFO"`, `"WARN"`, `"ERROR"`
- `static func parse_level(name: String) -> int` → sem diferença de maiúsculas; `-1` se não conhece
- `func format() -> String` → `"[%8.3f] %-5s %s: %s"` (segundos, nível, categoria, texto)

`LogService extends Node` (`log_service.gd`), autoload com o nome **`GameLogger`** (nunca `Logger`)
- `signal entry_logged(entry: LogEntry)`
- `const BUFFER_SIZE: int = 200`, `LOG_DIR = "user://logs"`, `LOG_FILE = "game.log"`, `KEEP_FILES: int = 5`
- `var write_file: bool = true` (os testes usam `false`)
- `debug(category, text)`, `info(...)`, `warn(...)`, `error(...)` → chamam `log_line`
- `log_line(level, category, text)`: descarta se `level < level_of(category)`. Senão: guarda no buffer circular, escreve uma linha no arquivo (flush em WARN e ERROR), faz `print` da linha formatada, emite `entry_logged`. **Não** chama `push_warning`/`push_error` (o tap do motor duplicaria a linha).
- `is_enabled(category, level) -> bool`: use antes de montar texto caro em caminho quente
- `set_level(category, level)`, `level_of(category) -> int` (padrão `INFO`), `reset_levels()`
- `tail(count: int) -> Array[LogEntry]` (mais nova por último), `tail_lines(count) -> PackedStringArray` (`format()` de cada)
- `clear()` limpa o buffer. `log_file_path() -> String`
- Arquivo: no início da sessão, gira `game.log` → `game.1.log` … até `KEEP_FILES`. Sem arquivo quando `write_file` é false.
- Erros do motor: registra um `EngineLogTap` com `OS.add_logger` e tira com `OS.remove_logger` em `_exit_tree`.

`EngineLogTap extends Logger` (`engine_log_tap.gd`), como `IssueLogTail` do cry-of-godot
- Só `_log_error` conta (avisos e erros de script, shader, motor). `_log_message` (prints) é ignorado.
- Godot chama de qualquer thread: guarda em fila com `Mutex`; nunca faz `print` (recursão).
- `var on_pending: Callable`: chamado com `call_deferred()` quando a fila sai de vazia.
- `func take_pending() -> Array[Dictionary]` (`{"warning": bool, "text": String}`), esvazia a fila.
- `LogService` drena a fila e registra cada item como `ENGINE` WARN ou ERROR (texto com arquivo:linha).

Instrumentação: `StateMachine.transition_to` registra `AI` DEBUG `"<owner>: <de> -> <para>"`, só quando `GameLogger.is_enabled(LogCategory.AI, LogEntry.Level.DEBUG)`.

Testes: nível e filtro por categoria, buffer circular (201 entradas guardam 200), `tail`, `parse_level`, `format`, sinal `entry_logged`, fila do tap (`_log_error` + `take_pending`). Sem arquivo nos testes.

### C Console (UI)

**Dono de:** `game/dev/dev_console.gd`, `game/dev/dev_console.tscn`, `game/dev/console_command_parser.gd`, `game/dev/console_completer.gd`, `test/test_dev_console.gd`, `test/test_console_command_parser.gd`, `test/test_console_completer.gd`.

Porte de `cry-of-godot/game/dev/` com a mesma API. Mudanças:
- `DevConsole extends CanvasLayer`, `layer = 100`, `process_mode = ALWAYS`.
- `@export var controls: PlayerControls`: a tecla vem de `controls.dev_console`. Confira `controls.missing_actions()` e `null` em `_ready()`.
- Abrir: pausa a árvore, mostra o mouse, foca a entrada, guarda `frame_on_open()` (imagem da tela antes de abrir). Fechar (tecla do console ou Esc): restaura pausa e modo do mouse. Esc e a tecla do console são consumidos (`set_input_as_handled`): Esc não pode chegar ao `quit_debug`.
- Mantém: histórico (↑/↓), Tab completa/cicla, lista de sugestões, `clear` local, `print_line(text)`, `recent_lines()`, `set_completions(commands, word_source: Callable)`, `submit(text)`, `signal command_submitted(line)`, `signal open_changed(open)`, `enabled_in_release`.
- O console não executa nada. Quem executa é o pacote D.

Testes: porte os testes do cry-of-godot (sem `preload` de cena: carregue por `uid://`).

## 3. Onda 2

### D Comandos, bug e integração

**Dono de:** `game/dev/dev_commands.gd`, `game/dev/dev_player_commands.gd`, `game/dev/dev_world_commands.gd`, `game/dev/dev_boss_commands.gd`, `game/dev/issue_recorder.gd`, `game/dev/issue_report.gd`, `game/dev/cfg/*.cfg`, `game/main.gd`, `game/Main.tscn`, `.gitignore`, e as ganchos de debug em `game/system/stats/health_component.gd`, `game/system/stats/stamina_component.gd`, `game/entity/boss/boss.gd`, `game/entity/boss/boss_attack_state.gd`, com os testes de cada arquivo (`test/test_dev_*.gd`, `test/test_issue_report.gd`, e casos novos nos testes que existem: não apague casos).

Ganchos (entity/system):
- `HealthComponent.invulnerable: bool` → `take_damage` não faz nada.
- `StaminaComponent.infinite: bool` → `spend` não baixa a estamina.
- `BossAttackState.attack_ids() -> PackedStringArray` (nomes dos filhos `BossAttack`), `find_attack(id) -> AttackData`.
- `Boss.force_attack(id: StringName) -> bool` (transição para `Attack` com a mensagem `MSG_ATTACK`), `Boss.attack_ids()`.

`DevCommands extends Node`: mesma forma do cry-of-godot (`signal printed`, `execute(line)`, `argument_words()`, `COMMANDS`, `HELP_LINES`, `exec` com `CFG_DIRS = ["user://cfg", "res://game/dev/cfg"]`). `bind(level: AreaPrincipal)`.

| Comando | Faz |
|---|---|
| `help [cmd]`, `clear` | Lista ou explica. `clear` é do console |
| `exec <cfg>` | Roda as linhas do `.cfg` |
| `bug <nota>`, `bugs` | Grava relatório. Lista os relatórios |
| `log` / `log <cat\|all> <nível\|off>` / `log tail [n]` | Mostra níveis. Muda o nível e passa a mostrar a categoria no console. Imprime as últimas n linhas |
| `getpos`, `setpos x y z [yaw]` | Lê e muda a posição do player |
| `goto <alvo>`, `find <texto>` | Teleporta para um `Node3D` da fase (marcadores, inimigos, boss, névoa). Lista os nomes |
| `kill <alvo\|all>` | Mata inimigo(s) ou o boss |
| `spawn enemy_basic [n]` | Cria inimigo 3 m na frente do player (stats com `duplicate()`, para estado próprio) |
| `god` | Liga/desliga `invulnerable` + `infinite` do player |
| `heal`, `sethp <n>`, `setstamina <n>` | Player |
| `boss start\|phase 2\|hp <n>\|attack <id>` | Inicia o encontro, leva à fase 2 (HP no limiar), muda HP, força um ataque |
| `rest` | `area_state.request_reset()` |
| `timescale <x>`, `freeze` | `Engine.time_scale` (0,05 a 4). Liga/desliga a IA do grupo `enemy` e do boss |

- Logger no console: o console mostra toda entrada WARN e ERROR, e toda entrada das categorias ligadas com `log`.
- `bug`: pasta `res://reports/issues/<NNNN>-<slug>/` (fallback `user://issues` em export) com `issue.json` e `screenshot.png`. O JSON tem: nota, hora, cena, posição e yaw do player, estado, HP, estamina, frascos, god, boss (estado, fase, HP, postura, encontro), inimigos (nome, estado, HP, posição), `Engine.time_scale`, últimas 20 linhas do console, `GameLogger.tail_lines(50)`. Adicione `/reports/` ao `.gitignore`.
- `cfg` de exemplo: `boss_p2.cfg` (`god`, `boss start`, `goto` na frente do boss, `boss phase 2`) e `example.cfg`.
- `Main.tscn`: instancia `DevConsole` (com `controls`) e `DevCommands`/`IssueRecorder`; `main.gd` liga sinais e chama `bind` depois de carregar a fase.

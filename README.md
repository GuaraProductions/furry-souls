# Furry Souls

> RPG de ação 3D estilo **Souls-like** desenvolvido na Godot Engine, inspirado em *Dark Souls 3*, com combate tático, sistema de postura, fogueiras (checkpoints) e batalha contra chefe.

**Versão do Godot:** Godot 4.8 (`Forward Plus` + `Jolt Physics`)

![Tela inicial de Furry Souls](docs/media/menu.png)

## Sobre o jogo

`Furry Souls` é um protótipo/MVP de ação 3D em terceira pessoa focado em combate metódico e responsivo:

- **Combate Souls-like:** ataques leves e pesados, bloqueio/defesa, quebra de postura (*posture break*), esquiva/corrida com gerenciamento de estamina e câmera em terceira pessoa com trava de mira (*lock-on*).
- **Inimigos e Chefe:** inimigos básicos com *moveset* próprio ([`enemy_basic.tscn`](game/entity/enemy_basic/enemy_basic.tscn)) e chefe com múltiplos padrões de ataque, agarrão e salto ([`boss.tscn`](game/entity/boss/boss.tscn)), protegidos por *fog gate* ([`fog_gate.tscn`](game/entity/fog_gate/fog_gate.tscn)).
- **Fogueiras e Cura:** descanso em fogueiras ([`bonfire.tscn`](game/entity/bonfire/bonfire.tscn)) para checkpoint e recarga do frasco de cura.
- **Arquitetura em camadas e testes automatizados:** código organizado em [`game/`](game/) (`dev` → `level` → `ui` → `entity` → `system` → `data`), suíte de testes unitários em [`test/`](test/) com **GUT**, linter em [`gdlint.json`](gdlint.json) e documentação de áudio em [`SOUND.md`](SOUND.md).

## Controles

| Tecla / Botão | Ação |
|---|---|
| `W` `A` `S` `D` | Mover |
| `Espaço` | Esquivar / Correr |
| `Botão Esquerdo do Mouse` | Ataque leve |
| `Shift` + `Botão Esquerdo` | Ataque pesado |
| `Botão Direito do Mouse` | Bloquear |
| `R` | Usar frasco de cura |
| `E` | Interagir (fogueira / névoa) |
| `Q` | Travar mira (*lock-on*) |
| `Scroll do Mouse` | Trocar alvo travado |
| `Esc` | Pausar |
| `` ` `` | Abrir console de desenvolvedor |

## Estrutura principal

- [`game/Main.tscn`](game/Main.tscn) — cena principal (menu inicial + fluxo do jogo)
- [`game/level/area_principal.tscn`](game/level/area_principal.tscn) — área principal jogável
- [`game/level/test/boss_test.tscn`](game/level/test/boss_test.tscn) — cena de teste direto contra o chefe
- [`game/entity/player/player.tscn`](game/entity/player/player.tscn) — personagem jogável
- [`game/ui/`](game/ui/) — HUD, menu principal, pause, tela de morte e vitória
- [`test/`](test/) — testes automatizados com GUT

## Como executar

1. Clone o repositório:
   ```bash
   git clone https://github.com/GuaraProductions/furry-souls.git
   ```
2. Abra o **Godot 4.8**, clique em **Importar** e selecione o arquivo [`project.godot`](project.godot).
3. Aguarde a importação inicial dos assets 3D/áudio e pressione `F5` para jogar.

## Licença

Consulte o arquivo [LICENSE](LICENSE) para mais detalhes.

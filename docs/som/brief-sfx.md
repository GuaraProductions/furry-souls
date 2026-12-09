# Brief: efeitos sonoros (M3 Som)

Quadro: https://claude.ai/artifact/G4htF3hwarvodu9dJ3QD7w

## Valor

> Para o jogador de souls-like, que quer **sentir cada golpe**, o som dá **peso e impacto** ao combate.

## Fatia escolhida: C, pacote completo (12 sons)

| Grupo | Sons |
|---|---|
| `combat` | Golpe leve, golpe pesado, impacto na carne, bloqueio no escudo, rolamento, morte do jogador |
| `boss` | Golpe do chefe, quebra de postura |
| `world` | Frasco de cura, névoa / fogueira, ambiente da área |
| `ui` | Menu e pausa |

**Fora desta fatia:** música do chefe (trabalho separado), vozes e grunhidos, passos, ligação na Godot.

## Sinal de sucesso

> Eu ouço os 12 sons numa página de amostras e aprovo cada um antes de ele entrar no jogo.

## Decisões

| Decisão | Alternativa | Razão |
|---|---|---|
| Foco: peso e impacto | Leitura dos golpes; atmosfera | Escolha do usuário |
| Fatia C (12 sons) | A (6 sons); B (9 sons) | Escolha do usuário. Inclui UI e ambiente, além dos SFX básicos do escopo |
| Aprovação numa página de amostras | Aprovar jogando; jogar o MVP inteiro | Aprova o som antes de gastar tempo na ligação |
| 3 takes por som | 1 take por som | Dá escolha real; o custo em créditos é aceito |
| Ligação na Godot depois | Na mesma entrega | Mantém a fatia pequena |

## Técnico (aceito)

| Área | Padrão | Risco |
|---|---|---|
| Gerador | Modelo de efeitos sonoros do ElevenLabs pelo MCP; um prompt em inglês por som | Cerca de 36 gerações de créditos |
| Guia de estilo | `SOUND.md` na raiz, pelo skill `sound-director` | Baixo |
| Takes | 3 por som; escolher 1 (golpes e impactos podem manter 2) | Takes parecidos |
| Formato | OGG Vorbis 44,1 kHz; SFX mono, ambiente estéreo; ffmpeg | ffmpeg ausente |
| Volume | Pico −1 dBFS; combate ~−16 LUFS; UI e ambiente −20 a −24 LUFS | Baixo |
| Loops | Névoa, fogueira, ambiente sem clique na emenda | Loop imperfeito |
| Pastas | `assets/audio/sfx/<grupo>/<nome>.ogg` | Baixo |
| Página de amostras | Artifact com um player por take e botão de aprovar | Baixo |
| Testes | Nenhum (assets) | Baixo |

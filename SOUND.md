# SOUND.md — Audio Style Guide

Brief (archived): [brief-sfx.md](https://github.com/GuaraProductions/furry-souls/blob/f2ecd8c6a46b17c2f768587566ce923f2f4d6145/docs/som/brief-sfx.md).

## Sonic Direction & References

Dark medieval souls-like, close to Dark Souls 3. The core value is **weight and impact**: each swing, hit, block and roll must sound heavy and physical.

## Music

- Genre / style: dark fantasy orchestral, close to Dark Souls 3.
- Instrument palette: low strings, brass, timpani and taiko, wordless choir, pipe organ for royal or sacred places, harp and solo cello for calm places.
- Avoid: lyrics, modern drums, synths, bright major keys in combat.
- Tempo range: boss fights 110–150 BPM (phase 2 is faster than phase 1). Exploration and rest 50–75 BPM, sparse.
- Key / mode tendency: minor (D, E, C minor). Victory and ending resolve to major.
- Loops vs. stingers: menu, exploration, bonfire, tension and boss phases loop. Death, victory, boss reveal and ending play once.
- Loudness: music loops −18 LUFS, so music sits under the SFX. Stingers −16 LUFS, peak −1 dBFS.
- Loop cut: `music_loop.py` (envelope match + 0.3 s crossfade). Check the seam by ear before approval.

| Context | File | Loop? | Notes |
|---|---|---|---|
| Main menu | music/menu_theme_loop.ogg | yes | A minor, 70 BPM, cello + choir |
| Bonfire | music/bonfire_loop.ogg | yes | D major, 60 BPM, lute |
| Before the fog gate | music/fog_gate_tension_loop.ogg | yes | D minor, 60 BPM, no melody |
| Boss (MVP) phase 1 / 2 | music/boss_phase1_loop.ogg, boss_phase2_loop.ogg | yes | D minor, 120 / 140 BPM. Crossfade at 50 % boss health |
| Boss 2 phase 1 / 2 | music/boss2_phase1_loop.ogg, boss2_phase2_loop.ogg | yes | Out of MVP. E minor, beast |
| Boss 3 phase 1 / 2 | music/boss3_phase1_loop.ogg, boss3_phase2_loop.ogg | yes | Out of MVP. C minor, fallen king, organ |
| Final boss phase 1 / 2 | music/final_boss_phase1_loop.ogg, final_boss_phase2_loop.ogg | yes | Out of MVP. D minor, full choir |
| Boss reveal | music/boss_intro_stinger.ogg | no | 20 s |
| Death | music/death_stinger.ogg | no | 10 s |
| Victory | music/victory_stinger.ogg | no | 15 s |
| Ending | music/ending_theme.ogg | no | 90 s |
| Exploration | not made yet | yes | Rejected once: too fast. Target 50–60 BPM, sparse, almost no percussion |

## SFX Character

- Realism level: realistic, slightly exaggerated (cinematic weight).
- Tone words: heavy, metallic, gritty, dark, physical.
- Space / reverb: dry to short stone room. No long cathedral tails on combat sounds.
- Frequency slots: boss impacts and player death own the low end. Swings and blocks sit in the low-mids and mids. UI sits in the mids and highs, quiet.
- Variation sets: 3 takes are generated for each sound. Swings, flesh impacts and shield blocks keep 2 takes for in-engine variation. Other sounds keep 1 take.
- In-engine variation: every repeated sound plays through an `AudioStreamRandomizer` in `game/data/audio/` (random take, pitch and volume). Swings: pitch 1.15, volume 2 dB. Sounds with 1 take: pitch 1.2. Impacts: pitch 1.12, volume 1.5 dB. Shield: pitch 1.1, volume 1.5 dB. Metal changes less, because a large pitch change sounds fake.
- Where to set a sound and its volume: `ActorAudio` in the fighter scene (states, footsteps, body fall), `CombatFeel` (swing, flesh, shield), `swing_sound` in the attack data, and the nodes `FogLoop`, `FogPass` and `Ambience`.

## Voice

- Needed: no (out of the MVP). No grunts or vocal sounds in SFX prompts.

## Technical Specs

| Category | Format | Sample rate | Channels | Loudness target | Max length |
|---|---|---|---|---|---|
| Combat SFX | ogg | 44.1 kHz | mono | peak −1 dBFS, ~−16 LUFS | 1.5 s |
| Boss SFX | ogg | 44.1 kHz | mono | peak −1 dBFS, ~−16 LUFS | 1.5 s |
| World SFX (flask, fog, bonfire) | ogg | 44.1 kHz | mono | peak −1 dBFS, ~−20 LUFS | 2 s / loop |
| UI | ogg | 44.1 kHz | mono | peak −6 dBFS, ~−22 LUFS | 0.3 s |
| Ambience | ogg | 44.1 kHz | stereo | ~−24 LUFS | loop |

- Loops (fog, bonfire, ambience): seamless wrap, no fade baked in, no click at the boundary.
- Looping is set in the Godot import settings, not in the file.

## File Layout & Naming

```
assets/audio/
  music/          <context>_loop.ogg, <name>_stinger.ogg, ending_theme.ogg
  sfx/
    combat/       swings, hits (flesh, stone), block, roll, player death
    player/       hurt, guard broken, stamina empty, heavy charge, armor move, flask empty
    enemy/        enemy swing, wooden shield block, guard break, death fall, heavy footsteps
    boss/         slam, posture break, wind-up, dash, leap, land, phase shift, ground crack, combo, defeated
    world/        footsteps per surface, bonfire, fog, doors, lever, torch loop, flask heal, area enter
    items/        pickup, chest, equip, souls, level up (out of MVP)
    magic/        spells, fireball, lightning, heal area, parry spark (out of MVP)
    ui/           menu sounds, pause, error, game start, you died, item obtained
    ambience/     <place>_loop.ogg (stereo)
  _inbox/         takes waiting for approval; has a .gdignore, so Godot skips it
```

- snake_case, English names. Variation suffix `_01`, `_02`. Loops end in `_loop`.
- Load from code by `uid://`, not by path.

## Mix Priorities

Player hit feedback (hit_flesh, block_shield) > boss attacks > player swings and roll > world > UI > ambience.

## Audio Log

| Date | Asset | Tool / Model | Notes |
|---|---|---|---|
| 2026-11-25 | sfx/combat/swing_heavy_01.ogg, _02.ogg | ElevenLabs `eleven_text_to_sound_v3` | Heavy greatsword whoosh, 1 s. Takes 1 and 3 |
| 2026-11-25 | sfx/combat/block_shield_01.ogg | `eleven_text_to_sound_v3` | Sword on steel shield, short ring, 1 s |
| 2026-11-25 | sfx/combat/roll_01.ogg | `eleven_text_to_sound_v3` | Armored roll on dirt, 0.8 s |
| 2026-11-25 | sfx/combat/player_death_01.ogg | `eleven_text_to_sound_v3` | Armored body falls on stone, 1.5 s |
| 2026-11-25 | sfx/combat/hit_stone_01.ogg | `eleven_text_to_sound_v3` | Was a flesh-hit take; user kept it as a stone hit |
| 2026-11-25 | sfx/boss/boss_slam_01.ogg | `eleven_text_to_sound_v3` | Giant weapon on stone, 1.5 s |
| 2026-11-25 | sfx/boss/posture_break_01.ogg | `eleven_text_to_sound_v3` | Metallic crack + stagger thud, 1 s |
| 2026-11-25 | sfx/world/fog_gate_loop.ogg | `eleven_text_to_sound_v3`, loop on | Fog hum, 6 s loop, seam checked |
| 2026-11-25 | sfx/world/bonfire_loop.ogg | `eleven_text_to_sound_v3`, loop on | Campfire, 8 s loop. Quiet (−33 LUFS): crackle pops cap the peak |
| 2026-11-25 | sfx/world/area_ambience_loop.ogg | `eleven_text_to_sound_v3`, loop on | Ruined courtyard wind, 15 s stereo loop |
| 2026-11-25 | sfx/ui/ui_move_01.ogg, ui_confirm_01.ogg, ui_back_01.ogg | `eleven_text_to_sound_v3` | Dry menu sounds, peak −6 dBFS |
| 2026-11-25 | sfx/combat/swing_light_01, hit_flesh_01; sfx/world/flask_heal_01, footstep_stone_01, area_enter_01; sfx/boss/boss_defeated_01 | `eleven_text_to_sound_v3` | Round 2 picks. Retakes from user notes: sword ring, unarmored cut, shimmer only |
| 2026-11-25 | music/boss_phase1_loop.ogg, boss_phase2_loop.ogg | `eleven_music_v2_5` | D minor, 120 / 140 BPM. Loop cut by envelope match + 0.3 s crossfade, −18 LUFS |
| 2026-11-26 | _inbox/ (204 takes: 24 music loops, 5 stingers/ending, 12 ambience loops, 163 SFX) | `eleven_music_v2_5`, `eleven_text_to_sound_v3` | Full pack from the expiring credits. Not approved yet. Flow Y7dNealaZqOUGpGLcQp4 |
| 2026-11-26 | 78 files promoted from _inbox (round 3 picks): sfx/{combat,world,player,enemy,boss,items,magic,ui,ambience}, music/ (menu, bonfire, bosses 2–3, final boss, stingers, ending, fog tension) | `eleven_text_to_sound_v3`, `eleven_music_v2_5` | Exploration music (ruins, catacomb, forest, castle) rejected: too fast, too much energy. Redo later at 50–60 BPM, sparse |
| 2026-11-26 | sfx/combat/hit_flesh_02–05, sfx/boss/dash_01, sfx/items/chest_open_01, level_up_02 | `eleven_text_to_sound_v3` | Round 4 picks. Flesh hit: "gore" prompts (blood, flesh tearing). level_up_01 = short, level_up_02 = 4 s. Deleted hit_flesh_01 (round 2, not fleshy enough) |
| 2026-11-25 | (process note) | ffmpeg | Combat one-shots reach the −1 dBFS peak before −16 LUFS: they land at −18 to −23 LUFS. Rejected in round 1: swing_light (too weak), hit_flesh (needs unarmored cut), flask_drink (shimmer only) |

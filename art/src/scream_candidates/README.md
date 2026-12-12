# Scream candidates

Source folder for the death scream and other scare sounds. `.gdignore` keeps Godot from importing it.
All clips: mono, 44.1 kHz, 16-bit, 2.5 s (1.5 s scare + 1.0 s tail under the fade to black).

## In the game
- `art/sounds/scream.wav` = `compose.py` → `v8_choir` (four screams at different pitches + drone, stairwell reverb).

## Proposed for the Codex side (`audio/`, `scares/`, `monster/`) — see `docs/scare_sounds_proposal.md`
| File | Idea | Main source |
|---|---|---|
| `for_scare_intercom.wav` | dead intercom buzzes, a shriek breaks through the tiny speaker, hang-up click | Evil creature `b00086`, `b00062` |
| `for_scare_chute.wav` | hatch clang, a groan and shriek inside a steel pipe, echoes down five floors | Evil creature `b00035`, `b00020` |
| `for_sting_spotted.wav` | no hit: a trembling wail swells in 40 ms | Evil creature `b00044`, `b00056` |

## Later (`later/`)
| File | Idea |
|---|---|
| `4_stairwell.wav` | door slam + scream rolling up the stairwell (uses `audio/shut.ogg`, license unconfirmed) |
| `5_ps1.wav` | screams crushed to 11 kHz / 7 bit |
| `c_freeze.wav` | PS1 hangs mid-scream, the buffer loops and degrades |
| `f_bark.wav` | breath at the ear, one short guttural bark, silence |
| `g_swarm.wav` | wet clicks speed up into a buzz, then an alien shriek |
| `h_siren.wav` | siren-like whine over static and metal hits, no voice |

## Rebuilding
Needs Python with `numpy` and `soundfile`. Sources are CC0 downloads from opengameart.org, unpacked into one folder:
`screams_0.ogg` (node/131040), `high_pitch_scream.mp3` (content/high-pitch-scream-sounds2),
`scaryhighpitchedghost_0.ogg` (content/scary-high-pitched-ghost), `x_horror_sfx/` (content/horror-sfx),
`x_ambient_sound_fx/` (content/evil-creature), `x_80-CC0-creature-SFX_0/` (content/80-cc0-creature-sfx),
`x_monster_sfx_pack/` (content/monster-sound-effects-pack).

```
python compose.py  SRC_DIR PROJECT_DIR OUT_DIR 8_choir
python compose2.py SRC_DIR PROJECT_DIR OUT_DIR [a_chute b_intercom ...]
```

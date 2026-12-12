# Sources for `house_sounds.py`

All CC0 from OpenGameArt, downloaded 2026-12-13 from `https://opengameart.org/sites/default/files/<file>`.
Put them in one folder (archives unpacked next to them; the script finds files by name anywhere below) and run:

```powershell
python art/src/house_sounds.py SRC_DIR . BEFORE_DIR
```

`BEFORE_DIR` holds the synthesized clips from commit 0057359 (`git show 0057359:audio/<name>.wav`): they set the loudness each sound is matched to, so the mix in `audio/audio_manager.gd` stays as tuned. Needs `numpy`, `scipy`, `soundfile`.

| File | Page | Author |
|---|---|---|
| old-man-cough_0.ogg | https://opengameart.org/content/old-man-cough | AntumDeluge |
| sickness.wav | https://opengameart.org/content/sick-noises | frosty ham |
| horrorbreathing.zip | https://opengameart.org/content/horror-breathing | primbal |
| breathing tired.wav | https://opengameart.org/content/breathing-tired | mikeask |
| heartbeat_slow_0.wav | https://opengameart.org/content/heartbeat-sounds | bart |
| atmosbasement.mp3_.flac | https://opengameart.org/content/dripping-water-loop | Independent.nu |
| ScatterNoise1.mp3 | https://opengameart.org/content/static | xhunterko |
| amb_fridge_loop_1.ogg | https://opengameart.org/content/fridge-loop-1 | Kresiek The Furry |
| wind.zip | https://opengameart.org/content/wind | IgnasD |
| qubodup-wobble.7z | https://opengameart.org/content/wood-wobbling-rattling | qubodup |
| metal_interactions.7z | https://opengameart.org/content/metal-interactions | qubodup |
| RPGsounds_Kenney.zip | https://opengameart.org/content/50-rpg-sound-effects | Kenney |
| bong1.wav, clink1_0.wav, clink2.wav, clink3.wav, thud2.wav, thud3.wav | https://opengameart.org/content/metal-impact-sounds | BMacZero |
| 10_clicks_and_switches.zip | https://opengameart.org/content/10-clicks-and-switches | StarNinjas |
| sfx_breaking_and_falling.zip | https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx | rubberduck |
| glass_breaking.wav | https://opengameart.org/content/glass-break | Till Behrend |
| doorbell-old-tring.ogg | https://opengameart.org/content/doorbell-ring | Dub |

`spotted.wav` is cut from `scream_candidates/for_sting_spotted.wav` (see that folder's README).

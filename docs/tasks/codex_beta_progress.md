# Podyezd beta review · 12 December 2026

Local Codex pass on the playable build following 5cc50ec. The task list is in codex_beta.md on the remote. No changes to the shared plan, UI, player, core, items or localization files. The archive contains changed paths relative to the game root. Merge art/CREDITS.md additively if another author has updated it.

![Gameplay review grid](beta_review.png)

The top row shows one staircase at entry exposure, after 30 seconds in darkness and with the torch. The middle row shows the second-floor living room, a key location and the fourth-floor CRT. The bottom row shows staged poses from patrol through capture. Captures use the game camera and post-process with HUD hidden. The last frame uses a 32 degree field of view for inspection.

## Implemented

- ✅ F3. Interior adaptation changes the local environment, fog distance and dark pixels of the world viewport. Initial ambient energy 0.17 and fog end 8.6 m preserve the W5 lighting baseline. Full adaptation takes 30 s. Torch reset takes 1 s. Near the powered lobby lamp the fallback targets 0.3. Detection rules are unchanged. Gameplay and menu read Settings.brightness if supplied.
- ✅ A2. The first detection plays a synthesized 0.83 s cue with a retrigger guard. Close pursuit isolates heartbeat, breathing and tenant sounds at 7 m with release past 8 m. The previous pursuit loop accompanies SEARCH and fades over four seconds at full gain. Reacquisition cuts the music. Patrol and stealth never start it. Sprint recovery and hiding modulate breathing. Separate per-run buses filter tenant sounds through solid obstacles and change reverb by room.
- ✅ M6. Original 2,948-triangle rigid character with a cap, worn tracksuit, socks, slides, bottle, articulated jaw and face anchor. Sway and uneven steps give way to a 0.38 s recognition pause and steady gaze. The existing rear warning is preserved. Capture uses a distance-limited lean, head tilt and cool facial fill. The original tenant.glb remains available.
- ✅ W7. Flats 8 and 16 on floors 2 and 4 have working doors, room ambience and patrol points. Flat 8 has a closet and a second way back to the landing. Flat 16 has a spare battery and a one-shot CRT event. The navigation mesh was rebaked. A single key spawns at one of three key_spot markers. Set Level.randomize_key to false for the original fixed location in flat 12.
- ✅ W8 first pass. Furnished all three apartments with window frames, radiators, pictures, table clutter and distinct furniture. New sounds behind closed doors are cosmetic. These cues do not emit AI noise. Generators live in art/src/alarm.mjs, flats.mjs and neighbour.mjs. Run each with Node and reimport with Godot if regenerating.

## Review and next work

1. Confirm the randomized key, extra flats and SEARCH music as beta defaults with the project owners before updating the shared plan. The key is always on a table or sideboard near the far wall. Check discovery with a first-time player.
2. P6 can expose player.dark_adaptation in 0..1. fx/exposure.gd prefers that value automatically. Once P6 lands, move the timing assertions in world/test_beta.gd to the new player clock. U4 still needs the brightness setting, persistence, calibration and translated UI. The shader accepts 0.5..1.5 with 1.0 as default.
3. P7 still owns camera timing, shake and scream. Check close captures on stairs, while crouched and inside closets. Coordinate any new facial light with the shock uniform in monster/patina.gdshader. Item meshes can replace the cube-only dressing in world/fixtures.gd.
4. Check with headphones and on a dim display. Verify new-player duration, perceived tension, door readability and the route without the torch. Automated checks cannot measure fear or prove the 10–15 minute goal. Review existing audio redistribution rights separately.

## Checks

Godot 4.8 stable, Windows. Run each with `godot --headless --fixed-fps 60 --path . --script res://PATH.gd`. Add `-- --test-audio` for audio/test_audio.

| Script | Coverage |
| --- | --- |
| world/test_beta | Exposure, lamp, torch, three key rays, door occlusion and tenant entering and leaving both new apartments |
| world/test_route | Capsule traversal in both directions and all nine navigation destinations |
| world/test_run | Difficulty, pickups, closets, power, keypad, victory, death and restart |
| world/test_yard | Yard transition and collision |
| monster/test_ai | States, patrol and rear approach |
| monster/test_encounter | Entrance, upstairs, downstairs and hidden routes |
| audio/test_audio | Ambience, footfalls, doors, isolation, search, reacquisition and bus cleanup |

All seven passed locally. Vulkan captures used the RTX 2050 with dummy sound. Windows also logged its existing root certificate store error on startup.

## Follow-up after 4dfe7cb

![Apartment and service room inspection](beta_interiors.png)

- W7. From the first-floor fuse box, go through the west arch into the service vestibule. The metal door leads to a refuse chute, a bin and the fourth hiding spot. The new patrol route has ten reachable destinations. The tenant can open the door from either side. In all four closets, hiding during a chase within 4 m still results in capture.
- W8. In flat 16, use E to slide the cabinet panel, pick up the battery and close the panel. The panel blocks interaction while shut and makes a step-sized noise. Check discoverability on a first run. Inspect the wall rug in flat 8, the telephone and sideboard in flat 12 and the tracksuit in flat 16.
- F3. Window light, light under the doors and brass handles help identify accessible flats. The service lamp has a visible filament glow.
- A2. Each floor gets one or two randomly selected closed doors with a one-shot sound at 1.5 m. There is an 11–19 s shared cooldown. These sounds do not alert the tenant. Check the mix and chase fade with headphones.

All seven suites above passed again, including both directions of the service route, all four closet captures, restarts and cabinet occlusion. Menu and main each ran for 120 frames headless. The grid uses staged in-game camera views from the 320×240 world viewport before final post-processing and HUD, with dummy audio. A full manual run and listening pass are still pending.


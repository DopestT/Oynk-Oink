# Sound effects

Every effect is original and drawn by code. There are no samples in it.

- `tools/make_sounds.py` renders the files in `godot/sound/` (numpy only). `python3 tools/make_sounds.py kick` redraws one.
- `godot/sound/bank.gd` is the table of sounds. **To make one louder or softer, change its number there.**
- `godot/sound/player.gd` plays them from a pool, so they overlap instead of cutting each other off.
- `godot/sound/level_sound.gd` is the level's `cues` node. `cues.cue("jump")` and the other old calls still work.
- `godot/sound/menu_sound.gd` covers the crew menu, the pause card and the level cards.

`power_plant_audio.gd`, the earlier beeps, is no longer used.

## How a level gets its sound

Levels keep their existing `cues.cue(name)` calls. Everything else (steps, landings, what each pig does,
the ball, machines, the air of the place) is heard by watching the level after each step, the way the HUD does.
A new level gets the pig, the ball and the rewards for free. Its own machines go in a `hear_...` function.

Files that Godot hasn't imported yet (right after a pull) are read as they are, so the launchers work without an import.

Any name in the table can be called directly: `cues.cue("honk")`. A name that isn't there is ignored.

## Wings

`wings` when the pig puts them on, `flap` for a beat, `wings_low` when they are about to give up, `wings_out` when they do.
In the rebuilt Morning Rush (`rush_run.gd`) these play by themselves from `fly_left`, with no extra calls.
Another level can call `cues.cue("wings")` and so on.

## Mix

The music sits near -25 LUFS. Steps peak about 4 dB under it, a jump or landing about 4 dB over, big moments about 10 dB over.
The pause card has a Sounds button (Off, Low, On) next to Music, saved with the records.
In a browser nothing single plays before the first tap or key, since browsers hold sound until then.

## Test

    godot --headless --fixed-fps 60 --path godot --script res://sound/listen_test.gd

It plays all four levels and checks which sounds were asked for and when. It can't judge how they sound.

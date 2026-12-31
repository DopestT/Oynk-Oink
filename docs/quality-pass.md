# Quality pass, Dec 31

Branch `claude/quality-pass`, on top of `claude/level-art`. Every level was played with key
presses, start to finish and then badly on purpose. `three/quality.gd` repeats the bad play
as a test; it fails on the build before this one.

## Fixed in the shared parts (the rebuilt levels get these too)
- Jumping through the exit gate flew off the end of the level and lost a life. It now finishes.
- Holding an arrow through a fall walked the pig straight off again after the respawn.
- Switching pigs stopped the pig dead and read the model from disk. Speed and stride carry on.
- A pig picked while respawning was visible before it was back.
- The touch JUMP button had no float when held.
- Levels 2-4 were drawn at 60 steps a second on any screen. `course.gd` blends between steps now.
  List moving parts that a level drives from `tick_course()` in `smooth_parts()`. Parts moved in
  `_process()` need nothing. To follow the pig in `_process()`, read
  `hero.get_global_transform_interpolated()`.
- Pigs walked through the ball and the drums. List round props in `solids()`.
- The pig froze in mid-air or mid-step behind the finish card. It lands and stands.
- A long hint ran past its panel. The panel grows.
- "1 hits", the off-centre record line, and the cropped crew in the finale.
- The Quit buttons are gone in the web build, where they only froze the page.

## Fixed in single levels
- Power Plant: the lift came down through a pig standing under it. It waits. A hit used to
  teleport the pig at once; it now shows where the hit was first.
- Service Alley, Festival Square: the shutters and the drum barrier could be jumped around.
- Festival Square: the ball did nothing there, so it is gone (`has_ball = false`).

## Seen, not changed
- String lights and bunting hang between the camera and the pig in Alley and Festival Square.
- The EXIT sign sits behind the objective panel from the last checkpoint.
- The rebuilt Morning Rush draws about 5 million triangles a frame (the others 150 to 225 thousand)
  and takes about 2 s to load here (the others about 0.2 s). Too heavy for a phone as it is.
- In that level the tram, the swinging sign and the bells follow `tram_clock` from `_process()`,
  so they still move in 60 steps a second.

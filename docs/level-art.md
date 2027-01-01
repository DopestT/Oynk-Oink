# Level art and lighting pass

Branch `claude/level-art`. One new node, `godot/three/level_look.gd`, dresses all four levels.
Each level adds it with one line (`plant.gd`, `alley.gd`, `rush.gd`, `festival.gd`).
No level logic, player, camera, HUD or menu file was changed.

## What it does
- Sky: a procedural sky per level replaces the flat background colour.
- Light: the existing sun is re-aimed and recoloured, and a fill light and a rim light
  (no shadows) are added so the pigs stand out from the floor.
- Grading: ACES tone mapping, glow, light fog with aerial perspective, saturation and contrast.
- Colour language: lit trim (rings, strips, windows) glows in its own colour.
  Mint = safe or go, gold = pickups and things to use, red = danger (pulses), pink = hidden fuse.
  Pickups, the fuse, hazards and the exit gate carry their own small coloured light.
- Surfaces: decks, walls and towers get a soft grain and bump (procedural noise, world triplanar).
- Scenery, all without collision: a far skyline, stars or clouds, a street with cars and lamps
  under the decks, and per-level props.
  - Power Plant: night sky, blinking stack beacons, steam from the stacks.
  - Service Alley: dusk sky, string lights, neon signs, wall units and pipes, street steam.
  - Morning Rush: clear morning, much lighter haze, rooftop trees, water towers, birds.
  - Festival Square: violet stage decks, string lights, neon signs, a light truss over the gate,
    four sweeping stage lights and confetti.

## Ten polish rounds
1. Windows glow softer and vary warm, cool or dark from room to room.
2. Platform edges: a soft shadow inside the rim and a thin glow band on the sides.
3. Pickups and the hidden fuse give off drifting motes.
4. Power Plant: warning stripes round the hazard pad, transformer banks, cooling towers, yard lamps.
5. Service Alley: fire escapes, bins, crates and bags on the street.
6. Morning Rush: flower boxes, rail pennants, a hot air balloon.
7. Festival Square: fireworks over the skyline and bobbing balloons.
8. Drifting clouds, chasing string lights and one flickering neon sign.
9. A far skyline layer, city glow on the horizon, a moon and sun halos.
10. Phones and web get half the particles, fewer stars and no stage beams; desktop gets 2x MSAA.
    Parked cars are batched. Pass `--plain-levels` after `--` to turn the pass off for comparisons.

Draw calls in the first gameplay frame (software renderer, plain then dressed):
Power Plant 350 to 399, Service Alley 592 to 689, Morning Rush 439 to 523, Festival Square 593 to 747.

## Assets and licence
Everything is generated in code from Godot primitives, noise and gradients.
No third-party models, textures or fonts were added, so there is nothing to license.
Sign texts (OINK DELI, 24 HR BUNS, SNOUT & CO, OINKFEST, PARADE) are original.

## Screenshots
`docs/level-art/` holds before and after shots. Re-render them with:

    xvfb-run -a godot --rendering-driver opengl3 --path godot --resolution 1280x800 \
      --script res://tools/level_shots.gd -- /tmp/shots after

## Morning Rush, rebuilt (new scene beside the old one)
`godot/three/rush_run.tscn`, launched with `03-Morning-Rush.command`. The original
`rush.tscn` and its tests are unchanged (`Classic-03-Morning-Rush.command`).
- A rooftop run into the screen: gaps, ramps up and down, a plaza, a drawbridge, a tram
  crossing, an awning that bounces you up to the roofs, a swinging sign, a roof gap and a
  clock tower plaza. Crates break with Space for energy.
- Truffle's magnet pulls the gold weight onto its cradle, which lowers the drawbridge.
- Tiny wings (`three/wings.gd`, reusable): any pig that grabs them can flap with Jump for
  8 seconds and reach the "WHEN PIGS FLY (today, apparently)" billboard roof with the fuse.
  The level can be finished without them.
- A low camera close behind the pig that looks ahead along the path.
- Rounded, crooked buildings, props and path pieces built in code (`three/chunky.gd`),
  painted with vertex colour. Static pieces are merged so draw calls stay near the old levels.
- Moving world: the crossing tram, a side tram, steam, birds that take off as you pass,
  three crew pigs cheering at the finish, swaying plants, blinking billboard bulbs.
- Test: `godot --headless --fixed-fps 60 --path godot --script res://three/rush_run_route.gd`
  (add `-- --bonus` for the wings route). Pictures: `res://tools/run_shots.gd`.

### Rebuilt Morning Rush made lighter (Dec 31)
Same look, far less to draw. Triangles a frame (shadows included) and load time, measured with
`tools/run_shots.gd` on the software renderer:
- Before: 4.5 to 5.6 million triangles, 2.6 s to load.
- After: 167 to 278 thousand triangles, about 0.5 s to load. Draw calls 198 to 590.
How: hidden faces (building bottoms and backs, window backs) are left out, small and far pieces
use a one-step bevel or a plain box, identical pieces share one mesh, far buildings, windows and
roof clutter cast no shadow, the sun uses two shadow splits in this level, lamps and bulbs share
one low-poly sphere, and the cheering crew is only drawn near the finish.
The tram, the sign and the wings now blend between physics steps like the rest (see
docs/quality-pass.md). `tools/tri_probe.gd` lists where the triangles go.

## The other three, rebuilt (Jan 1)
All four tour levels are now runs in the rebuilt Morning Rush style. `Tour.SCENES` plays
`plant_run`, `alley_run`, `rush_run` and `festival_run`; the first versions stay in the
project as `Tour.CLASSICS`, with their tests, and open with the `Classic-0x-*.command`
launchers. Played on their own, classic levels lead on to the next classic level.

Shared pieces live in `three/run_base.gd`: the path built from segments (`seg()`), crates,
houses and neon, lamp posts, bunting, pots, birds, steam, the cheering crew, the wings and
the "WHEN PIGS FLY" billboard roof, a bounce pad helper, the low chase camera, and the
baking that keeps draw calls low. Each level adds its own mechanic and hazards:
- Power Plant (`plant_run`, night): Glitch restarts the generator and a bridge slides out;
  Oynk kicks the core into its socket and the shutter lifts; a floor that sparks on a
  3.6 s beat; a spring up to the high catwalk; a patrol drone with a searchlight; the exit
  yard. Billboard: "(power permitting)".
- Service Alley (`alley_run`, dusk): Porkchop smashes the delivery shutters; a grate bridge
  of three steam vents on a 4.2 s beat; a courier bot across the lane; a striped awning
  bounces you to the rooftops; neon shop signs, fire escapes, dumpsters, rooftop fans.
  Billboard: "(parking permitting)".
- Festival Square (`festival_run`, night): Snort's shockwave rolls two drums onto their pads
  and the barrier drops; a bass drum bounces you onto the stage; the lantern parade float
  rolls across on a 6.4 s cycle; a second drum up to the balconies; food stalls, swaying
  lanterns, balloons, confetti, stage spotlights, fireworks. Billboard: "(fireworks permitting)".

Tests: `three/plant_run_route.gd`, `alley_run_route.gd`, `festival_run_route.gd` (add
`-- --bonus` for the wings route), and the full tour in `three/route.gd` (`--plant`,
`--alley`, `--rush`, `--festival` for one level; `--classic` for the first versions).
Pictures: `godot --path godot --script res://tools/run_shots.gd -- /tmp/shots tag res://three/plant_run.tscn`.

Triangles a frame at the picture spots (software renderer): Power Plant 178 to 281 thousand,
Service Alley 179 to 302 thousand, Festival Square 169 to 299 thousand; each loads in under
a second.

## Power Plant as a runner (Jan 1, beside the tour)
`godot/three/plant_runner.tscn`, launched with `05-Power-Plant-Runner.command`. The tour and
menu still play the four rebuilt levels until the runner has been tried.
- The pig runs by itself at 8 m/s along a 340 m path that winds left and right, about 42 s.
- Keys: Left / Right (A / D) change lane, Up / W / J jump, Space or Down / S act.
  Touch: swipe left or right to change lane, tap or swipe up to jump, swipe down to act.
  The on-screen stick is hidden in the runner.
- Crew rings tag a pig in: Truffle starts, Glitch zaps the bridge down on the way in, Oynk
  kicks the core into its socket to lift the shutter, Nibbles runs the drones and the catwalk.
- Things to react to: crates (smash them, bounce on them, or bonk and slow down), low pipes
  to jump, gaps, red live plates in set lanes, drones that watch one lane each and move on
  every 1.5 s, barrels that roll toward you, a spring up to the high catwalk. Checkpoints
  every 20 to 40 m, and a short pause before the run picks up again.
- The pigs run for real here (`three/run_gait.gd`), not the walk sped up: each foot is planted
  for a moment and travels back at the run's speed, so it never slides, both feet leave the
  ground between steps, the body leans in and the arms pump. Each pig has its own weight:
  Porkchop and Grumble take long, heavy strides and sink on landing; Nibbles and Penny are
  light and bouncy. Footsteps are lower and fuller than the walk's (`run_metal`, `run_wood`,
  `run_deck` in sound/bank.gd, drawn by tools/make_sounds.py), land exactly as each foot
  does, never in the air, and sit under the specials and pickups. `tools/run_feet_reel.gd`
  records all eight close up with their footsteps.
- Specials, each on Action anywhere on the run, with a label bottom right when it's ready:
  Oynk rocket kick (the obstacle ahead goes flying), Porkchop ground smash (shatters what's
  close; a brick wall takes two smashes, cracks, then crumbles while the run waits at it),
  Glitch pixel blink (5 m ahead through anything), Penny spring pad (a giant leap), Snort
  sound blast (clears 11 m ahead, drones too), Truffle magnet (pulls in energy), Nibbles
  propeller hop (in place of the tunnel dive, also in the four tour levels), Grumble slow
  time (half speed for a moment, with a blue tint). Shown and checked by
  `three/runner_specials_reel.gd`.
- Truffle runs without the cane (`three/runner_gear.gd` copies the mesh without it and puts a
  small horseshoe magnet in that hand; the model file is unchanged).
- Tests: `three/plant_runner_route.gd` (add `-- --bonus` for the wings), `three/runner_touch_test.gd`.
- Web build for phones: the runner as the main scene in `/mnt/project-files/oinkoynk-builds/oinkoynk-runner-web.zip`
  (made with `--export-pack "Web"` on the export presets from claude/itch-export, with the
  Dec 31 web shell).

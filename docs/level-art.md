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

## Assets and licence
Everything is generated in code from Godot primitives, noise and gradients.
No third-party models, textures or fonts were added, so there is nothing to license.
Sign texts (OINK DELI, 24 HR BUNS, SNOUT & CO, OINKFEST, PARADE) are original.

## Screenshots
`docs/level-art/` holds before and after shots. Re-render them with:

    xvfb-run -a godot --rendering-driver opengl3 --path godot --resolution 1280x800 \
      --script res://tools/level_shots.gd -- /tmp/shots after

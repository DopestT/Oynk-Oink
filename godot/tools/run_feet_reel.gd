extends SceneTree
# Each of the eight pigs running for a few seconds, close up from the side,
# first over metal plates and then over planks, with its footsteps and no music,
# so the run and the sound of each landing are easy to see and hear.
#   xvfb-run -a godot --rendering-driver opengl3 --path godot --resolution 1280x720 \
#     --write-movie /tmp/feet.avi --fixed-fps 30 --script res://tools/run_feet_reel.gd
const NAMES := ["Oynk","Porkchop","Glitch","Penny","Snort","Truffle","Nibbles","Grumble"]
const NOTES := ["all-rounder","heaviest, lands hard","quick and low","springy","stompy","upright","lightest, quickest feet","heavy old-timer"]
const HEFT := [1.0,0.86,1.02,1.07,0.9,1.0,1.22,0.83]
const RunGait = preload("res://three/run_gait.gd")
const Gear = preload("res://three/runner_gear.gd")
const Player = preload("res://sound/player.gd")
const SPEED := 8.0
const EACH := 3.4
var pigs := []
var gaits := []
var cam: Camera3D
var sound: Node
var t := 0.0
var z := 0.0
var current := -1
var feet := [0.5, 0.5]
var since := 1.0
var title: Label
var under: Label

func _initialize(): go.call_deferred()

func tile(at: Vector3, color: Color, size: Vector3):
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.5
	m.material_override = mat
	m.position = at
	root.add_child(m)

func go():
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("241e3a")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c8c0e8")
	env.environment.ambient_light_energy = 0.75
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50,-40,0)
	sun.shadow_enabled = true
	root.add_child(sun)
	# Metal plates for the first half of each pig's run, planks for the second.
	var seg := SPEED*EACH
	for i in range(8):
		var start := i*(seg + 12.0) - 3.0
		var k := 0
		while k*0.5 < seg + 6.0:
			var zz := start + k*0.5
			var wood := k*0.5 >= seg*0.5 + 3.0
			var c := (Color("a87648") if k%2 == 0 else Color("8e5f38")) if wood else (Color("8f9bb3") if k%2 == 0 else Color("6f7a92"))
			tile(Vector3(0, -0.05, zz + 0.25), c, Vector3(1.6, 0.1, 0.48 if not wood else 0.46))
			k += 1
	for i in range(8):
		var s: Node3D = load("res://art/%s.glb" % NAMES[i]).instantiate()
		root.add_child(s)
		Gear.strip(s, i)
		var anim := s.find_child("AnimationPlayer",true,false) as AnimationPlayer
		anim.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
		anim.play("Idle")
		var rig := s.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		var g = RunGait.new()
		g.bind(rig, i)
		s.visible = false
		pigs.append(s)
		gaits.append(g)
	cam = Camera3D.new()
	cam.fov = 34
	root.add_child(cam)
	sound = Player.new()
	root.add_child(sound)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	title = Label.new()
	title.position = Vector2(48, 36)
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.add_theme_constant_override("outline_size", 10)
	layer.add_child(title)
	under = Label.new()
	under.position = Vector2(48, 100)
	under.add_theme_font_size_override("font_size", 30)
	under.add_theme_color_override("font_outline_color", Color.BLACK)
	under.add_theme_constant_override("outline_size", 8)
	layer.add_child(under)
	process_frame.connect(tick)

func tick():
	var dt := 1.0/30.0
	t += dt
	var i := mini(int(t/EACH), 7)
	if i != current:
		if current >= 0: pigs[current].visible = false
		current = i
		z = i*(SPEED*EACH + 12.0)
		pigs[i].visible = true
		feet = [0.5, 0.5]
	var into := t - i*EACH
	z += SPEED*dt
	var s: Node3D = pigs[i]
	s.position = Vector3(0, 0, z)
	var g = gaits[i]
	g.sample(dt, SPEED, 0.0, true, 0.0, false)
	var wood := into >= EACH*0.5
	title.text = "%s   %s" % [NAMES[i], NOTES[i]]
	under.text = "on planks" if wood else "on metal"
	# The same footfall rule as level_sound.gd: a foot is heard as it lands.
	since += dt
	for k in range(2):
		var f: float = fposmod(g.phase + 0.5*k - (0.5 - g.contact)*0.5, 1.0)
		if feet[k] > 0.6 and f < 0.4 and since > 0.09 and into > 0.2:
			since = 0.0
			sound.now = t
			sound.play("run_wood" if wood else "run_metal", g.thud + randf_range(-1.2, 0.6) - 1.0*k, 12.0*log(HEFT[i])/log(2.0))
		feet[k] = f
	# Low and from the side, a little ahead, so the feet and the lean both show.
	cam.position = Vector3(-5.0, 1.0, z + 1.3)
	cam.look_at(Vector3(0, 0.72, z + 0.35))
	if t > EACH*8: quit()

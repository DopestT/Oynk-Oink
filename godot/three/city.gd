extends Node3D
const Art = preload("res://game/art.gd")
const INK := Color("172640")
const MINT := Color("54efcc")
const GOLD := Color("ffbf47")
const RED := Color("ff455f")
const MILK := Color("ffe9ca")
var morning := false
var trim: Color
var deck: Color
var marker: Node3D
var pickups: Array[MeshInstance3D] = []
var fuse: Node3D
var exit_lamps: Array[MeshInstance3D] = []
var exit_label: Label3D
var arms: Array[MeshInstance3D] = []
var exit_point: Vector3

func block(parent: Node3D, at: Vector3, size: Vector3, color: Color, lit := false) -> MeshInstance3D:
	var b := Art.box(parent, at, size, color, 0.08)
	if lit:
		b.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return b

func rim(parent: Node3D, at: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.rings = 28
	torus.ring_segments = 6
	torus.outer_radius = radius
	torus.inner_radius = maxf(radius-0.05,0.02)
	var mesh := Art.shape(parent,torus,at,color)
	mesh.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

func signboard(parent: Node3D, at: Vector3, message: String, size: int, color: Color) -> Label3D:
	var board := Label3D.new()
	parent.add_child(board)
	board.text = message
	board.font_size = size
	board.pixel_size = 0.009
	board.modulate = color
	board.outline_size = 8
	board.outline_modulate = INK
	board.position = at
	return board

func configure(p, day: bool):
	morning = day
	trim = Color("ffad46") if day else Color("ff807e")
	deck = Color("315477") if day else Color("865563")
	for node in p.get_children():
		if node is DirectionalLight3D:
			node.rotation_degrees = Vector3(-52, -38, 0)
			node.light_color = Color("ffe1bd") if morning else Color("ffc9c1")
			node.light_energy = 0.85 if morning else 0.66
			node.directional_shadow_max_distance = 36
		if node is WorldEnvironment:
			var env: Environment = node.environment
			env.background_color = Color("ffca95") if day else Color("53456c")
			env.ambient_light_color = Color("cadfff") if day else Color("edcdee")
			env.ambient_light_energy = 0.57
			env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
			env.fog_enabled = true
			env.fog_density = 0.013
			env.fog_light_color = Color("ffc194") if day else Color("975680")
	marker = Node3D.new()
	add_child(marker)
	for s in [-1,1]:
		block(marker,Vector3(s*0.15,0,0),Vector3(0.415,0.11,0.11),MINT,true).rotation.z = s*0.68
	# Rooftop silhouettes beyond the playable track.
	block(self,Vector3(0,-5.5,0),Vector3(46,0.4,72),Color("394d70") if day else Color("291f43"))
	for i in range(13):
		var h := 4+posmod(i*7,9)
		var roof := block(self,Vector3((i-6)*3.55, h*0.5-4.0, -27), Vector3(3.4,h,5), Color("58739b") if day else Color("302b51"))
		for j in range(3):
			block(roof, Vector3(0,h*0.5-0.52-0.81*j,2.52),Vector3(2.52,0.22,0.04),MILK if i%3==0 else trim,true)
	if day:
		Art.oval(self,Vector3(8,9,-29),Vector3.ONE*3.4,Color("ffe395"),0.0,1.2)
	for side in [-1,1]:
		for i in range(8):
			var z := 15.0-i*5.0
			var facade := block(self, Vector3(10.6*side,-0.25,z), Vector3(4.0,9.5 if not day else 5.0,4.9), [Color("375573"),Color("734456"),Color("424268")][i%3])
			for row in range(2):
				for col in [-1,1]:
					block(facade, Vector3(-2.02*side,0.58+1.28*row,1.02*col),Vector3(0.06,0.84,1.42),MILK if (i+row)%2 else trim,true)
			if not day:
				for k in range(6):
					block(facade,Vector3(-2.57*side,2.86,0.72*k-1.8),Vector3(1.38,0.17,0.72),MILK if k%2==0 else RED).rotation.z = 0.22*side
				var lamp := Art.oval(self,Vector3(side*7.2,2.05,z),Vector3(0.29,0.47,0.29),GOLD,0.0,0.72)
				Art.cylinder(lamp,Vector3(0,0.55,0),0.21,0.12,INK)
				block(self,Vector3(side*7.95,2.7,z),Vector3(1.55,0.09,0.11),INK)
			else:
				block(facade,Vector3(-2.15*side,2.3,0),Vector3(0.45,0.23,4.82),GOLD,true)
				block(self,Vector3(side*6.8,-2.8,z),Vector3(0.65,6.4,0.7),INK)
		if day:
			for x in [6.1,7.55]:
				block(self,Vector3(x*side,0.66,-1),Vector3(0.2,0.28,41),GOLD)

func deck_surface(at: Vector3, width: float, length: float, tint := Color.TRANSPARENT) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = at - Vector3.UP*0.3
	add_child(body)
	collider(body,Vector3(width,0.6,length))
	block(body,Vector3(0,-0.04,0),Vector3(width,0.5,length),INK)
	var count := ceili(length/1.3)
	var stride := length/count
	var shade := deck if tint.a == 0 else tint
	for i in range(count):
		var z := -length/2.0+(i+0.5)*stride
		block(body,Vector3(0,0.236,z),Vector3(width-0.06,0.128,stride-0.018),shade.lightened(0.037*(i%2)))
	for s in [-1,1]:
		block(body,Vector3((width*0.5-0.08)*s,0.306,0),Vector3(0.085,0.013,length),trim,true)
		block(body,Vector3(0,0.31,(length/2-0.09)*s),Vector3(width-0.1,0.015,0.096),MILK,true)
		block(body,Vector3(s*(width*0.5-0.4),-2.39,0),Vector3(0.44,4.5,0.62),INK)
	return body

func collider(body: CollisionObject3D, size: Vector3):
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = size
	body.add_child(hit)

func arrows(at: Vector3, yaw := 0.0, color := Color("ffdc92")):
	var root := Node3D.new()
	add_child(root)
	root.position = at + Vector3.UP*0.026
	root.rotation.y = yaw
	for side in [-1,1]:
		block(root,Vector3(side*0.19,0,0),Vector3(0.50,0.024,0.096),color,true).rotation.y = -0.65*side

func pickup(at: Vector3):
	var token := Art.oval(self,at+Vector3.UP*0.76,Vector3.ONE*0.18,GOLD,0.0,0.66)
	rim(token,Vector3.ZERO,0.76,GOLD).rotation.x = PI/2
	pickups.append(token)

func hide_fuse(at: Vector3):
	fuse = Node3D.new()
	add_child(fuse)
	fuse.position = at + Vector3.UP*0.76
	rim(fuse,Vector3.ZERO,0.51,Color("ff9fff")).rotation.x = PI/2
	block(fuse, Vector3.ZERO,Vector3(0.45,0.45,0.18), Color("ff89eb"),true).rotation.z = PI/4

func finish_gate(at: Vector3):
	exit_point = at
	for side in [-1,1]:
		block(self,at+Vector3(side*1.57,1.55,0),Vector3(0.27,3.1,0.44),INK)
		exit_lamps.append(block(self,at+Vector3(side*1.57,1.56,0.23),Vector3(0.08,2.7,0.046),RED,true))
		var arm := block(self,at+Vector3(side*0.72,0.65,0),Vector3(1.45,0.17,0.21),RED)
		arms.append(arm)
	block(self,at+Vector3(0,3.06,0),Vector3(3.53,0.65,0.55),INK)
	exit_label = signboard(self, at+Vector3(0,3.06,0.29),"LOCKED",42,RED)

func update(p):
	var t: float = p.level_time
	marker.position = p.target() + Vector3.UP*(1.56+0.13*sin(4.5*t))
	fuse.rotation.y = t*1.9
	fuse.visible = not p.secret_found
	for i in range(pickups.size()):
		pickups[i].rotation.y = sin(t*2.2 + i)*1.25
	var opened: bool = p.step==3
	if opened and exit_label.text != "EXIT":
		for lamp in exit_lamps: lamp.material_override.albedo_color = MINT
		for arm in arms: arm.hide()
		exit_label.text = "EXIT"
		exit_label.modulate = MINT

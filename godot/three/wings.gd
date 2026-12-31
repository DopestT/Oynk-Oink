extends Node3D
# A pair of comically small wings for "when pigs fly". Any pig can wear them:
# the level moves this node onto the current pig every frame. Reusable in any
# level: add it, show() it while flying, call flap() on each flap.
const Chunky = preload("res://three/chunky.gd")
var left := Node3D.new()
var right := Node3D.new()
var beat := 0.0
var clock := 0.0

func _ready():
	var mat := Chunky.painted(0.6)
	for pair in [[left,-1.0],[right,1.0]]:
		var root: Node3D = pair[0]
		var s: float = pair[1]
		add_child(root)
		root.position = Vector3(s*0.2, 0.95, -0.22)
		# Three stubby feathers per wing, white with a pink tip.
		for k in range(3):
			var f := Chunky.rounded(Vector3(0.26-k*0.05, 0.05, 0.11), 0.025, Color("ffffff"), Color("e8ecf8"))
			var feather := Chunky.place(root, f, Vector3(s*(0.12+k*0.02), -k*0.05, -k*0.03), mat)
			feather.rotation.z = s*(0.15+k*0.18)
		var tip := Chunky.rounded(Vector3(0.08,0.06,0.1),0.025,Color("ff9fb5"),Color("ff9fb5"))
		Chunky.place(root, tip, Vector3(s*0.26,0.02,0), mat)

func flap():
	beat = 1.0

func tick(dt: float, grounded: bool):
	clock += dt
	beat = maxf(0.0, beat-dt*4.0)
	var speed := 9.0 if grounded else 26.0
	var swing := 0.35 + 0.6*beat
	var a := sin(clock*speed)*swing
	left.rotation = Vector3(0.0, 0.25, -a)
	right.rotation = Vector3(0.0, -0.25, a)

extends SkeletonModifier3D
# A real run for the runner levels, in place of the walk played fast.
#
# Each foot is planted for a short moment and travels back at exactly the
# pig's forward speed, so it never slides. Between footfalls both feet are off
# the ground and the whole pig lifts. The body leans into the run, the arms
# pump against the legs, and the back foot kicks up before it swings through.
#
# phase, contact and blend follow crew_motion.gd, so level_sound.gd hears each
# foot land at the moment it touches down, and never in the air.

# Per pig, in character picker order:
#   cycle  metres travelled per two steps at full speed (longer = slower cadence)
#   plant  how far a planted foot travels under the hip
#   lift   how high the pig rises between footfalls
#   dip    how far it sinks as a foot takes its weight
#   lean   forward lean of the body
#   arms   how far the arms pump
#   kick   how high the back foot kicks up
#   thud   extra loudness of a footfall, in dB
const FEEL := [
	{"cycle": 4.1, "plant": 0.84, "lift": 0.106, "dip": 0.035, "lean": 0.36, "arms": 0.8, "kick": 0.33, "thud": 0.0},   # Oynk
	{"cycle": 4.6, "plant": 0.98, "lift": 0.056, "dip": 0.075, "lean": 0.26, "arms": 0.55, "kick": 0.26, "thud": 2.0},  # Porkchop
	{"cycle": 3.9, "plant": 0.58, "lift": 0.094, "dip": 0.03, "lean": 0.4, "arms": 0.6, "kick": 0.36, "thud": -0.5},   # Glitch
	{"cycle": 4.2, "plant": 0.86, "lift": 0.156, "dip": 0.03, "lean": 0.32, "arms": 0.85, "kick": 0.34, "thud": -0.5},  # Penny
	{"cycle": 4.3, "plant": 0.58, "lift": 0.081, "dip": 0.055, "lean": 0.3, "arms": 0.7, "kick": 0.3, "thud": 1.0},  # Snort
	{"cycle": 4.2, "plant": 0.58, "lift": 0.088, "dip": 0.035, "lean": 0.2, "arms": 0.45, "kick": 0.28, "thud": 0.0},  # Truffle
	{"cycle": 3.7, "plant": 0.76, "lift": 0.138, "dip": 0.02, "lean": 0.42, "arms": 0.9, "kick": 0.36, "thud": -1.5},     # Nibbles
	{"cycle": 4.4, "plant": 0.58, "lift": 0.062, "dip": 0.065, "lean": 0.2, "arms": 0.42, "kick": 0.25, "thud": 1.5},   # Grumble
]
const TOP_SPEED := 8.0
# Glitch, Snort, Truffle and Grumble have shoes and no legs. Their shoes stay
# level and keep under the body, with a shorter, quicker stride.
const SHOES := [2, 4, 5, 7]

var feel: Dictionary = FEEL[0]
var shoes := false
var legs: Array[int] = []
var arms: Array[int] = []
var body := -1
var head := -1
var root := -1
var phase := 0.0
var contact := 0.2
var blend := 0.0
var air := 0.0
var climb := 0.0
var lean := 0.0
var weight := 1.0
var thud := 0.0
var lead := 1.0
var was_grounded := true
var cycle := 3.7
var plant := 0.78
# How far into the current step the pig is, 0 at a footfall.
var bob := 0.0
var landing := 0.0

func bind(rig: Skeleton3D, index: int):
	feel = FEEL[index]
	shoes = index in SHOES
	thud = float(feel.thud)
	root = rig.find_bone("Root")
	body = rig.find_bone("Body")
	head = rig.find_bone("Head")
	for suffix in (["Left","Right"] if rig.find_bone("LegLeft")>=0 else ["_L","_R"]):
		legs.append(rig.find_bone("Leg"+suffix))
		arms.append(rig.find_bone("Arm"+suffix))
	rig.add_child(self)

func carry_on(from):
	if from == null: return
	for key in ["phase","blend","air","climb","lead","was_grounded"]:
		set(key,from.get(key))

func sample(dt: float, speed: float, yaw_rate: float, floor_contact: bool, vertical: float, acting: bool):
	var ease := 1.0-exp(-12.0*dt)
	var pace := clampf(speed/TOP_SPEED,0.0,1.2)
	weight = move_toward(weight,0.0 if acting else 1.0,dt*10.0)
	lean = lerpf(lean,clampf(-yaw_rate*0.012,-0.14,0.14)*pace,ease)
	if was_grounded and not floor_contact:
		lead = 1.0 if cos(phase*TAU)>=0 else -1.0
	if floor_contact and not was_grounded: landing = 1.0
	landing = move_toward(landing,0.0,dt*5.0)
	was_grounded = floor_contact
	air = move_toward(air,0.0 if floor_contact else 1.0,dt*9.0)
	climb = lerpf(climb,clampf(vertical/6.5,-1.0,1.0),ease)
	blend = move_toward(blend,1.0 if speed > 0.3 else 0.0,dt*6.0)
	if not floor_contact or speed < 0.05: return
	# Slower, the stride shortens and the feet stay down longer, toward a trot.
	cycle = float(feel.cycle)*lerpf(0.45,1.0,clampf(pace,0.0,1.0))
	plant = float(feel.plant)*lerpf(0.6,1.0,clampf(pace,0.0,1.0))
	contact = clampf(plant/cycle,0.13,0.42)
	phase = fposmod(phase + speed*dt/cycle,1.0)

# Where a foot sits relative to its hip, f=0 being the moment it lands.
func foot(f: float) -> Vector3:
	if f < contact:
		# Planted: slides back under the hip at exactly the pig's forward speed.
		var k := f/contact
		return Vector3(0,0,plant*(0.5-k))
	var u := (f-contact)/(1.0-contact)
	var kick: float = feel.kick
	# Back and up, the heel flicks toward the tail, then the knee drives it
	# forward and high, and it reaches out just ahead of where it lands.
	var back := -plant*0.5
	var front := plant*0.5
	var reach := 0.5 if shoes else 1.0
	var z: float
	var y: float
	if u < 0.32:
		var k := u/0.32
		z = lerpf(back,back-0.16*reach,sin(k*PI*0.5))
		y = kick*sin(k*PI*0.5)
	elif u < 0.78:
		var k := (u-0.32)/0.46
		var s := smoothstep(0.0,1.0,k)
		z = lerpf(back-0.16*reach,front+0.12*reach,s)
		y = lerpf(kick,kick*0.62,s) + 0.06*sin(k*PI)
	else:
		var k := (u-0.78)/0.22
		var s := smoothstep(0.0,1.0,k)
		z = lerpf(front+0.12*reach,front,s)
		y = kick*0.62*(1.0-s)*(1.0-s)
	return Vector3(0,y,z)

# Put the foot `offset` away from where it stands at rest, while the top of the
# leg stays in the hip: the leg swings about the hip and stretches a little,
# like a cartoon leg, rather than sliding out from under the body. Only a
# small slide and a lift into the body are allowed, where the body hides them.
func reach_foot(rig: Skeleton3D, leg: int, offset: Vector3, amount: float):
	var rest := rig.get_bone_rest(leg).origin
	if shoes:
		var level := Vector3(0, offset.y, clampf(offset.z, -0.34, 0.34))
		rig.set_bone_pose_position(leg, rig.get_bone_pose_position(leg).lerp(rest + level, amount))
		return
	var hip: float = maxf(rest.y, 0.2)
	var slide := clampf(offset.z, -0.05, 0.05)
	var rise := clampf(offset.y, 0.0, 0.1)
	var down := Vector2(offset.z - slide, hip - (offset.y - rise))
	var angle := -atan2(down.x, down.y)
	var stretch := clampf(down.length()/hip, 0.62, 1.3)
	rig.set_bone_pose_position(leg, rig.get_bone_pose_position(leg).lerp(rest + Vector3(0, rise, slide), amount))
	var swing := Quaternion(Vector3.RIGHT, angle*amount)
	rig.set_bone_pose_rotation(leg, (swing*rig.get_bone_pose_rotation(leg)).normalized())
	rig.set_bone_pose_scale(leg, Vector3(1.0, lerpf(1.0, stretch, amount), 1.0))

func tilt(rig: Skeleton3D, id: int, angle: Vector3):
	if id>=0:
		var turn := Quaternion.from_euler(angle)
		rig.set_bone_pose_rotation(id,(turn*rig.get_bone_pose_rotation(id)).normalized())

func _process_modification():
	var rig := get_skeleton()
	if not rig or body<0: return
	var on := blend*(1.0-air)
	var f0 := fposmod(phase-(0.5-contact)*0.5,1.0)
	# Which part of the step: planted on one foot, or between feet in the air.
	var s := fposmod(f0,0.5)
	var h := 0.0
	if s < contact:
		h = -float(feel.dip)*sin(PI*s/contact)
	else:
		h = float(feel.lift)*sin(PI*(s-contact)/(0.5-contact))
	h *= on
	bob = s
	if root>=0:
		rig.set_bone_pose_position(root,rig.get_bone_rest(root).origin+Vector3(0,h,0))
	var amount := maxf(air,blend)
	for i in range(2):
		var leg := legs[i]
		if leg<0: continue
		var side := 1.0 if i==0 else -1.0
		var f := fposmod(f0+0.5*i,1.0)
		var step := foot(f)
		# A planted foot stays on the floor while the body rises and sinks.
		if f < contact: step.y -= h
		var tuck := Vector3(0,0.115+0.046*side*lead+0.04*climb,0.21*side*lead-0.055*climb)
		reach_foot(rig, leg, step.lerp(tuck,air), amount)
		# Arms pump against the legs: right arm forward with the left foot.
		var swing: float = -cos(TAU*f)*feel.arms*on*weight
		tilt(rig,arms[i],Vector3(swing - side*lead*air*0.21,0,-side*(0.14*on + air*0.43)))
	# Lean in, twist the shoulders a little against the stride, sink on landings.
	var twist := sin(TAU*f0)*0.13*on*weight
	var sink := landing*landing*0.18
	var bend: float = (feel.lean*blend + sink)*maxf(weight,0.4) + air*climb*0.1
	tilt(rig,body,Vector3(bend,twist,lean*(1.0-0.5*air)))
	tilt(rig,head,Vector3(-bend*0.5,-twist*0.8,-lean*0.5))

extends SkeletonModifier3D
# Metres per two steps at a brisk walk, in character picker order.
# The imported upper body animation still supplies the character's own gait.
const STRIDES := [2.02,2.12,1.98,2.10,1.96,2.04,1.84,2.14]
var player: AnimationPlayer
var legs: Array[int] = []
var arms: Array[int] = []
var bounce := 0.0
var body := -1
var head := -1
var stride := 2.0
var reach := 2.0
var contact := 0.35
var blend := 0.0
var dash := 0.0
var lean := 0.0
var pitch := 0.0
var air := 0.0
var climb := 0.0
var phase := 0.0
var lead := 1.0
var was_grounded := true
var gait_weight := 1.0

func bind(rig: Skeleton3D, animator: AnimationPlayer, index: int):
	player = animator
	stride = STRIDES[index]
	# Oynk has no vertical torso channel. The others have an authored bounce.
	bounce = 0.033 if index==0 else 0.011
	body = rig.find_bone("Body")
	head = rig.find_bone("Head")
	for suffix in (["Left","Right"] if rig.find_bone("LegLeft")>=0 else ["_L","_R"]):
		legs.append(rig.find_bone("Leg"+suffix))
		arms.append(rig.find_bone("Arm"+suffix))
	rig.add_child(self)

# Pick up mid-stride where the previous pig left off.
func carry_on(from):
	for key in ["phase","blend","dash","lean","pitch","air","climb","lead","was_grounded"]:
		set(key,from.get(key))

func sample(dt: float, speed: float, yaw_rate: float, floor_contact: bool, vertical: float, acting: bool, pace: float, sprint: float):
	var intensity := clampf(speed/pace,0.0,1.0)
	dash = clampf((speed-pace)/(sprint-pace),0.0,1.0)
	var moving := speed>0.06
	var ease := 1.0-exp(-14.0*dt)
	lean = lerpf(lean,clampf(-yaw_rate*0.011,-0.16,0.16)*intensity,ease)
	pitch = lerpf(pitch,0.065*intensity+0.11*dash,ease)
	gait_weight = move_toward(gait_weight,0.0 if acting else 1.0,dt*12.0)
	if was_grounded and not floor_contact:
		lead = 1.0 if cos(phase*TAU)>=0 else -1.0
	was_grounded = floor_contact
	air = move_toward(air,0.0 if floor_contact else 1.0,dt*9.5)
	climb = lerpf(climb,clampf(vertical/6.5,-1.0,1.0),ease)
	blend = move_toward(blend,1.0 if moving else 0.0,dt*10.5)
	if not moving or not floor_contact: return
	reach = stride*lerpf(0.56,1.0,intensity) + 0.48*dash
	contact = lerpf(0.36,0.25,dash)
	# Distance after collision resolution drives the feet, including at 30 Hz.
	# Stationary riders do not walk in place on lifts, conveyors or the tram.
	phase = fposmod(phase + speed*dt/reach,1.0)

func foot_offset(t: float) -> Vector3:
	# A planted foot travels backwards at the exact forward speed of the root.
	# The swing clears the ground with zero vertical velocity at both ends.
	var f := fposmod(t - (0.5-contact)*0.5,1.0)
	if f < contact:
		return Vector3(0,0,reach*(contact*0.5-f))
	var u := (f-contact)/(1.0-contact)
	var lift := sin(PI*u)
	var along := reach*contact*(smoothstep(0.0,1.0,u)-0.5)
	return Vector3(0,(0.15+dash*0.055)*lift*lift,along)

func tilt(rig: Skeleton3D, id: int, angle: Vector3):
	if id>=0:
		var turn := Quaternion.from_euler(angle*gait_weight)
		rig.set_bone_pose_rotation(id,(turn*rig.get_bone_pose_rotation(id)).normalized())

func _process_modification():
	var rig := get_skeleton()
	if not rig or not player or body<0: return
	var amount := maxf(air,blend)*maxf(gait_weight,blend)
	for i in range(2):
		var side := 1.0 if i==0 else -1.0
		var leg := legs[i]
		if leg<0: continue
		var step := foot_offset(phase+0.5*i)
		var tuck := Vector3(0,0.115+0.046*side*lead+0.04*climb,0.21*side*lead-0.055*climb)
		var target := rig.get_bone_rest(leg).origin + step.lerp(tuck,air)
		rig.set_bone_pose_position(leg,rig.get_bone_pose_position(leg).lerp(target,amount))
		tilt(rig,arms[i],Vector3(-side*lead*air*0.21,0,-side*air*0.43))
	# Shift weight over the planted leg, with a softer lift between contacts.
	var weight := blend*(1.0-air)*gait_weight
	var sway := sin(TAU*phase)
	var lift := (0.5+0.5*cos(2.0*TAU*phase))*(bounce+0.027*dash)
	var torso := rig.get_bone_pose_position(body)
	rig.set_bone_pose_position(body,torso+Vector3(-sway*0.025,lift,0)*weight)
	var bank := lean*(1.0-0.55*air)+sway*0.016*weight
	var bend := pitch+air*climb*0.105
	tilt(rig,body,Vector3(bend,0,bank))
	tilt(rig,head,Vector3(-bend*0.64,0,-bank*0.58))

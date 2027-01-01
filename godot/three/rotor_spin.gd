extends SkeletonModifier3D
# Spins one bone round its up axis after the animation has posed it, such as
# Nibbles' propeller. It idles slowly and spins up fast while boost lasts.
var bone_name := "Rotor"
var speed := 0.6
var angle := 0.0
var boost := 0.0

func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null: return
	var bone := skeleton.find_bone(bone_name)
	if bone < 0: return
	var dt := get_process_delta_time()
	boost = maxf(0.0, boost - dt)
	speed = lerpf(speed, 6.0 if boost > 0.0 else 0.6, 1.0 - exp(-8.0*dt))
	angle = fmod(angle + speed*TAU*dt, TAU)
	var rest := skeleton.get_bone_pose_rotation(bone)
	skeleton.set_bone_pose_rotation(bone, rest*Quaternion(Vector3.UP, angle))

# Gives Nibbles his spinning hat. Returns the spinner, or null for other pigs.
static func attach(hero: Node3D, index: int) -> SkeletonModifier3D:
	if index != 6: return null
	var skeleton := hero.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var spin = load("res://three/rotor_spin.gd").new()
	skeleton.add_child(spin)
	return spin

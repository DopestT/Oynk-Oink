extends SkeletonModifier3D
# Spins one bone round its up axis after the animation has posed it, such as
# Nibbles' propeller. speed is turns per second; the level changes it.
var bone_name := "Rotor"
var speed := 0.6
var angle := 0.0

func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null: return
	var bone := skeleton.find_bone(bone_name)
	if bone < 0: return
	angle = fmod(angle + speed*TAU*get_process_delta_time(), TAU)
	var rest := skeleton.get_bone_pose_rotation(bone)
	skeleton.set_bone_pose_rotation(bone, rest*Quaternion(Vector3.UP, angle))

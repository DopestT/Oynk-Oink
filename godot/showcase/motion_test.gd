extends SceneTree
# Sample the real Skeleton3D after the modifier runs. Ground slip is measured
# along the walking axis only during consecutive flat-footed samples.
var failures := 0
var phase := ""
var stage
var previous := [null,null]
var samples := 0
var slip := 0.0
var tucked := false
var bob := 0.0

func _initialize():
	call_deferred("run")

func verify(pass_condition: bool, label: String):
	if not pass_condition:
		print("FAIL ",label)
		failures += 1

func observe():
	var m = stage.gait
	var rig: Skeleton3D = m.get_skeleton()
	var feet_up := 0
	for side in range(2):
		var leg: int = m.legs[side]
		var offset := rig.get_bone_pose_position(leg)-rig.get_bone_rest(leg).origin
		if offset.y>0.015: feet_up += 1
		if phase=="walk":
			bob = maxf(bob,offset.y)
			var pos := (rig.global_transform*rig.get_bone_global_pose(leg).origin).x
			if absf(offset.y)<0.00001:
				if previous[side]!=null:
					samples += 1
					slip = maxf(slip,absf(pos-previous[side]))
				previous[side] = pos
			else:
				previous[side] = null
	if phase=="air" and feet_up==2 and m.air>0.95: tucked = true

func frames(n: int):
	for i in range(n): await process_frame

func run():
	var hz := int(OS.get_environment("OINK_HZ"))
	if hz<=0: hz = 60
	for i in range(8):
		stage = load("res://three/plant.tscn").instantiate()
		root.add_child(stage)
		current_scene = stage
		await frames(4)
		stage.begin_level()
		stage.select_hero(i)
		stage.gait.modification_processed.connect(observe)
		phase = "launch"
		previous = [null,null]
		samples = 0
		slip = 0.0
		tucked = false
		bob = 0.0
		var name: String = stage.NAMES[i]
		stage.touch_dir = Vector2.RIGHT
		await frames(1)
		verify(stage.move_velocity.length()>0 and stage.move_velocity.length()<4.05,name+" ease in")
		await frames(roundi(hz*0.3)-1)
		var start: Vector3 = stage.hero.position
		phase = "walk"
		await frames(hz)
		var walked: float = stage.hero.position.x-start.x
		phase = "sprint"
		verify(absf(walked-4.05)<0.015,name+" one second walk")
		verify(samples>=hz*0.25 and slip<0.005 and bob>0.105,name+" contact and swing")
		stage.sprint_enabled = true
		await frames(roundi(hz*0.2))
		var sprint_from: float = stage.hero.position.x
		await frames(roundi(hz*0.4))
		var sprint: float = (stage.hero.position.x-sprint_from)/0.4
		verify(absf(sprint-6.25)<0.02,name+" sprint")
		stage.touch_dir = Vector2.UP
		await frames(1)
		verify(absf(angle_difference(PI/2,stage.hero.rotation.y))<0.7,name+" no instant 90 degree turn")
		await frames(roundi(hz*0.3)-1)
		verify(absf(angle_difference(PI,stage.hero.rotation.y))<0.015,name+" turn settles")
		var braking: Vector3 = stage.hero.position
		stage.touch_dir = Vector2.ZERO
		await frames(roundi(hz*0.2))
		var stop: float = stage.hero.position.distance_to(braking)
		verify(stop<0.16 and stage.anim.current_animation=="Idle",name+" braking")
		phase = "air"
		stage.request_jump()
		await frames(hz)
		verify(tucked and stage.grounded and stage.hero.scale.is_equal_approx(Vector3.ONE),name+" jump pose and landing")
		print("%s walk %.3f sprint %.3f contacts %d max_slip %.5f stop %.3f tuck %s" % [name,walked,sprint,samples,slip,stop,tucked])
		phase = ""
		if i in [0,1]:
			# Stop at right angles to the ball, kick, then steer out of the turn.
			var start_yaw: float = stage.hero.rotation.y
			stage.practice_ball.position = stage.hero.position + Vector3(1.4,0.4,0)
			stage.practice_ball.linear_velocity = Vector3.ZERO
			stage.play_action()
			verify(absf(angle_difference(start_yaw,stage.hero.rotation.y)) < 0.001,name+" no snap on input")
			await frames(1)
			var step := absf(angle_difference(start_yaw,stage.hero.rotation.y))
			verify(step > 0.01 and step <= 19.5/hz + 0.001,name+" bounded kick turn")
			await frames(roundi(hz*0.23)-1)
			verify(absf(angle_difference(PI/2,stage.hero.rotation.y)) < 0.02,name+" faces shot")
			verify(stage.practice_ball.position.x > stage.hero.position.x + 1.6,name+" impulse still fires")
			stage.touch_dir = Vector2.UP
			await frames(roundi(hz*0.22))
			verify(absf(angle_difference(PI,stage.hero.rotation.y)) < 0.04,name+" can steer out")
			stage.touch_dir = Vector2.ZERO
		stage.queue_free()
		await frames(2)
	print("MOTION_FAILURES=",failures)
	quit(1 if failures else 0)

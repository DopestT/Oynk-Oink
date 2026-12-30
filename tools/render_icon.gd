extends SceneTree
# The icon uses the playable Oynk model, rendered by Godot with a transparent rim.
func _initialize():
	call_deferred("render")

func render():
	var target := OS.get_environment("OINK_ICON")
	if target.is_empty() or DisplayServer.get_name()=="headless":
		quit(1)
		return
	var view := SubViewport.new()
	view.size = Vector2i(1024,1024)
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_4X
	root.add_child(view)
	var card := Control.new()
	view.add_child(card)
	card.size = Vector2(1024,1024)
	card.draw.connect(func():
		var center := Vector2(512,512)
		for layer in [[458,"15182c"],[440,"ffb049"],[421,"162046"],[386,"223162"],[340,"384175"]]:
			card.draw_circle(center,layer[0],Color(layer[1]),true,-1,true)
		for i in range(24):
			var axis := Vector2.from_angle(i*PI/12.0)
			card.draw_line(center+axis*363,center+axis*397,Color("69ebdb") if i%3==0 else Color("f08ba4"),15,true)
	)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CANVAS
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c4c2ee")
	env.environment.ambient_light_energy = 0.78
	view.add_child(env)
	var cam := Camera3D.new()
	cam.fov = 38.8
	view.add_child(cam)
	cam.position = Vector3(0,1.46,3.72)
	cam.look_at(Vector3(0,0.97,0))
	var model: Node3D = load("res://art/Oynk.glb").instantiate()
	view.add_child(model)
	model.rotation.y = -0.25
	var animator := model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	animator.play("Idle")
	animator.seek(0.37,true)
	animator.pause()
	for data in [[Vector3(-36,38,0),0.98,"ffe2c9"],[Vector3(-18,-133,0),1.4,"87eeff"]]:
		var light := DirectionalLight3D.new()
		view.add_child(light)
		light.rotation_degrees = data[0]
		light.light_energy = data[1]
		light.light_color = Color(data[2])
	for i in range(6): await process_frame
	RenderingServer.force_draw(false)
	var output := view.get_texture().get_image()
	var result := output.save_png(target)
	print("ICON_RESULT=",result)
	quit(result)

extends "res://power_plant_hud.gd"
const Tour = preload("res://three/tour.gd")

func info_card(finish: bool) -> PanelContainer:
	var card := PanelContainer.new()
	add_child(card)
	var frame := skin(INK,24,28)
	frame.border_width_top = 5
	frame.border_color = MINT if finish else level.theme_color
	frame.shadow_color = Color("0b0f295f")
	frame.shadow_size = 12
	card.add_theme_stylebox_override("panel",frame)
	card.custom_minimum_size = Vector2(484,474)
	card.position = Vector2(48,163)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",14)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(stack)
	label(stack,"OINKOYNK      /      OYNKOPOLIS       0%d   OF   0%d" % [level.number,Tour.SCENES.size()],16,level.theme_color,true)
	label(stack,level.title.to_upper(),46,CREAM,true)
	if finish:
		level.finish_text = label(stack,"",21,MINT,true)
	else:
		label(stack,level.tagline,19,MINT,true)
		label(stack,level.instructions,18,CREAM)
		label(stack,"Arrows   Move      Shift   Sprint      J   Jump\nSpace   Action     1–8   Switch      %sR   Retry" % ("B   Ball      " if level.has_ball else ""),15,MUTED)
	var button := Button.new()
	button.custom_minimum_size = Vector2(0,53)
	button.text = "START RUN    /    RETURN"
	if finish:
		var last: bool = level.number >= Tour.SCENES.size()
		button.text = "PLAY FROM LEVEL 1    /    RETURN" if last else "0%d    %s    /    RETURN" % [level.number+1,Tour.TITLES[level.number].to_upper()]
		button.pressed.connect(level.advance)
	else:
		button.pressed.connect(level.begin_level)
	button_style(button,true)
	stack.add_child(button)
	return card

func update_display():
	var n: int = level.step
	phase.text = "%02d   %s      /      %s" % [level.number,level.title.to_upper(),level.labels[n]]
	for i in range(stages.size()):
		stages[i].color = MINT if i < n else level.theme_color if i == n else Color("435473")
	level.objective_label.text = level.hint()
	fit_hint()
	stats.text = "%s    /    %02d ENERGY" % [level.format_time(level.level_time),level.energy_tokens]
	toast.visible = level.notice_left > 0
	if toast.text != level.notice:
		toast.text = level.notice
		toast.reset_size()
		toast.position.x = (dashboard.size.x-toast.size.x)/2.0
	for i in range(selectors.size()):
		var selected: bool = i == level.selected
		if selectors[i].get_theme_stylebox("normal") != (accent if selected else plain):
			button_style(selectors[i],selected)
	var diff: Vector3 = level.target() - level.hero.position
	var offset := Vector2(diff.x,diff.z)
	bearing.visible = offset.length() > 6.6
	if bearing.visible:
		var arrow: String = ["→","↘","↓","↙","←","↖","↑","↗"][posmod(roundi(offset.angle() / (PI/4.0)),8)]
		bearing.text = "%s  %.0f m" % [arrow,offset.length()]
		bearing.reset_size()
		bearing.position = dashboard.size*0.5 + offset.normalized()*Vector2(345,188) - bearing.size*0.5

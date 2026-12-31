extends RefCounted

const NIGHT := Color("10132c")
const INK := Color("191e40")
const SEA := Color("64f0cd")
const PETAL := Color("ff82a3")
const PAPER := Color("fff3df")
const LILAC := Color("b0b9de")
const SUN := Color("ffcd60")
const TRACK := [PETAL,SUN,SEA,Color("c48cff")]
const KEYS := ["Kick","Smash","Link","Redirect","Pulse","MagPull","Dive","Rewind"]
const CREW = preload("res://character_playground.gd").NAMES
const TITLES = preload("res://three/tour.gd").TITLES

static func box(color: Color,radius: int) -> StyleBoxFlat:
	var skin := StyleBoxFlat.new()
	skin.bg_color = color
	skin.set_corner_radius_all(radius)
	skin.corner_detail = 12
	return skin

static func panel(parent: Node, bounds: Rect2, color: Color, radius:=15) -> Panel:
	var item := Panel.new()
	parent.add_child(item)
	item.position = bounds.position
	item.size = bounds.size
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_theme_stylebox_override("panel",box(color,radius))
	return item

static func typeface(weight: float, tracking:=0, slant:=0.0) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = weight
	font.spacing_glyph = tracking
	font.variation_transform = Transform2D(Vector2.RIGHT,Vector2(-slant,1),Vector2.ZERO)
	return font

static func label(parent: Node, at: Vector2, value: String, pt: int, tint: Color, weight:=0.7, tracking:=0) -> Label:
	var item := Label.new()
	parent.add_child(item)
	item.position = at
	item.text = value
	item.add_theme_font_size_override("font_size",pt)
	item.add_theme_font_override("font",typeface(weight,tracking))
	item.add_theme_color_override("font_color",tint)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return item

static func button(parent: Node, bounds: Rect2, title: String, pressed: Callable, color:=INK, pt:=17) -> Button:
	var item := Button.new()
	parent.add_child(item)
	item.focus_mode = Control.FOCUS_NONE
	item.text = title
	item.position = bounds.position
	item.size = bounds.size
	item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	item.add_theme_font_size_override("font_size",pt)
	item.add_theme_font_override("font",typeface(0.72))
	item.add_theme_color_override("font_color",PAPER if color.get_luminance()<0.37 else NIGHT)
	item.add_theme_color_override("font_hover_color",NIGHT)
	item.add_theme_color_override("font_pressed_color",NIGHT)
	item.add_theme_stylebox_override("normal",box(color,14))
	item.add_theme_stylebox_override("hover",box(PAPER,14))
	item.add_theme_stylebox_override("pressed",box(SUN,14))
	item.pressed.connect(pressed)
	return item

static func time(ticks: int) -> String:
	@warning_ignore("integer_division")
	return "%d:%02d.%02d" % [ticks/6000,(ticks/100)%60,ticks%100]

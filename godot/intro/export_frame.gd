extends Node

const BUILD: = "expanded-rc01"
var stamp: = 0
var browser_window: JavaScriptObject

func _ready() -> void :
	if OS.has_feature("web"):
		browser_window = JavaScriptBridge.get_interface("window")
		get_tree().root.size_changed.connect(fit_browser_viewport)
		fit_browser_viewport()
		get_tree().scene_changed.connect(report_frame)

func fit_browser_viewport() -> void :

	if browser_window == null: return
	var root: = get_tree().root
	var logical: = Vector2i(int(browser_window.innerWidth), int(browser_window.innerHeight))
	if logical.x < 1 or logical.y < 1: return
	if root.content_scale_size != logical:
		root.content_scale_size = logical
	if root.content_scale_aspect != Window.CONTENT_SCALE_ASPECT_EXPAND:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND

func report_frame() -> void :
	fit_browser_viewport()
	stamp += 1
	var ticket: = stamp
	var scene: = get_tree().current_scene
	if scene.scene_file_path in ["res://intro/expanded_boot.tscn", "res://coffee_chapter_start.tscn"]: return
	var route: = scene.scene_file_path.get_file().get_basename()
	await RenderingServer.frame_post_draw
	if ticket == stamp:
		JavaScriptBridge.eval("typeof window.oinkExportFrame==='function' && window.oinkExportFrame(" + JSON.stringify(BUILD) + "," + JSON.stringify(route) + ")")

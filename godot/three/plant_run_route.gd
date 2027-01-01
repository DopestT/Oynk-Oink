extends "res://three/route.gd"
# Plays the rebuilt Power Plant start to finish through game inputs only.
# With --bonus it also flies the wings up to the billboard gantry and the fuse.

func run():
	await load_scene("res://three/plant_run.tscn")
	await plant_run()
	print("FINISH=", p.finish_text.text.replace("\n"," | ") if p.level_finished else "not finished")
	print("RUN_FAILURES=", failures)
	quit(1 if failures else 0)

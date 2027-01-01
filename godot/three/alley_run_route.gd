extends "res://three/route.gd"
# Plays the rebuilt Service Alley start to finish through game inputs only.
# With --bonus it also flies the wings up to the neon billboard and the fuse.

func run():
	await load_scene("res://three/alley_run.tscn")
	await alley_run()
	print("FINISH=", p.finish_text.text.replace("\n"," | ") if p.level_finished else "not finished")
	print("RUN_FAILURES=", failures)
	quit(1 if failures else 0)

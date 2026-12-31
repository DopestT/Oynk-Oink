extends "res://three/route.gd"
# Plays the rebuilt Morning Rush start to finish through game inputs only.
# With --bonus it also takes the wings up to the billboard roof and the fuse.

func run():
	await load_test_stage(3)
	await rush_run()
	print("FINISH=", p.finish_text.text.replace("\n"," | ") if p.level_finished else "not finished")
	print("RUN_FAILURES=", failures)
	quit(1 if failures else 0)

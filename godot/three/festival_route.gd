extends "res://three/route.gd"
# Festival Square alone, start to finish through game inputs only.

func run():
	await load_test_stage(4)
	await festival()
	print("FINISH=",p.finish_text.text.replace("\n"," | "))
	print("FESTIVAL_FAILURES=",failures)
	quit(1 if failures else 0)

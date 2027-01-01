extends "res://three/route.gd"

# Replay the edges of the marked aiming circles using only normal player inputs.
func aim_at_bank(offset: float):
	await tap(KEY_ENTER)
	await move_to(2,12.47)
	await tap(KEY_SPACE)
	await move_to(2,8.33)
	await leap_to(6.11)
	await move_to(0,-2.45)
	await move_to(2,3.65+offset)
	await tap(KEY_1)
	expect(p.hint().contains("Kick"),"inside bank marker")
	await tap(KEY_SPACE)
	expect(await wait_for(func(): return p.step==2,2.3),"bank shot from marked position")
	if p.step==2:
		await tap(KEY_B)
		expect(p.ball_locked and p.practice_ball.freeze,"solved bank stays locked")

func next_stage(n: int):
	# These checks aim at the marked circles of the first versions of the levels.
	tour = Tour.CLASSICS
	change_scene_to_file(Tour.CLASSICS[n-1])
	for i in range(8): await process_frame
	p = current_scene

func magnet(offset: float):
	await tap(KEY_ENTER)
	await move_to(0,3.76)
	await move_to(2,10.1+offset)
	expect(p.hint().contains("pull"),"inside magnet marker")
	await tap(KEY_SPACE)
	expect(await wait_for(func(): return p.step==1,2.3),"magnet from marked position")
	if p.step!=1: return
	await move_to(0,2)
	await move_to(2,5.15)
	await wait_for(func(): return p.hero.position.z-p.BEAM <= 1.56,4.0)
	await tap(KEY_J)
	expect(await wait_for(func(): return p.docked and p.cleared_beam,4.3) and p.damage_count==0,"early rail cue still gives a clean jump")

func run():
	# These checks are about the first versions of the levels.
	tour = Tour.CLASSICS
	await load_test_stage(2)
	await aim_at_bank(0.33)
	await next_stage(2)
	await aim_at_bank(-0.34)
	await next_stage(3)
	await magnet(0.49)
	await next_stage(3)
	await magnet(-0.49)
	print("PRECISION_FAILURES=",failures)
	quit(1 if failures else 0)

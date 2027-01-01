extends "res://sound/player.gd"
# The sound of a level. It takes the place of the level's old `cues` node, so
# every cues.cue("name") call still works. Everything else it hears by watching
# the level after each step, the way the HUD does, so levels need no extra calls.
const STEP_RATE := 0.09
# Half steps from C to the key of each level's music: A minor, C, D major, C.
const KEYS := {1:-3.0, 2:0.0, 3:2.0, 4:0.0}
const AIR := {1:"air_plant", 2:"air_alley", 3:"air_rush", 4:"air_festival"}
# Pickups taken in quick succession climb this ladder.
const LADDER := [0.0,2.0,5.0,7.0,12.0,14.0]
# Small pigs step light and high, big pigs low and heavy.
const HEFT := [1.0,0.86,1.02,1.07,0.9,1.0,1.22,0.83]
const VENT := Vector3(-3,0.3,-4.53)
const CLOCK := Vector3(-2.55,5.5,-18)
var level
var plant := false
var number := 1
var ready_to_hear := false
var began := false
var ended := false
var later: Array = []
var pig := -1
var acting := 0.0
var down := true
var fall_speed := 0.0
var feet := [0.5,0.5]
var since_step := 1.0
var hurry := 0.0
var last_tokens := 0
var combo := 0
var since_pickup := 9.0
var jumps := 0
var ball_v := Vector3.ZERO
var ball_at := Vector3.ZERO
var saved := Vector3.ZERO
var skip_checkpoint := false
var gone := false
var world := {}

func _ready():
	super._ready()
	level = get_parent()
	plant = "circuit_latched" in level
	dice.seed = 8
	# Power Plant moves in _process and the other levels in _physics_process. Follow right behind.
	set_process(plant)
	set_physics_process(not plant)

func _process(dt): tick(dt)
func _physics_process(dt): tick(dt)

func _notification(what):
	# Pausing drops the pig's speed to zero. That isn't a skid.
	if what == NOTIFICATION_UNPAUSED: hurry = 0.0

func was(key: String, value):
	var before = world.get(key,value)
	world[key] = value
	return before

# True on the one step where something switches on.
func rises(key: String, on: bool) -> bool:
	var before: bool = world.get(key,false)
	world[key] = on
	return on and not before

func soon(delay: float, action: Callable): later.append([delay,action])

func wake():
	ready_to_hear = true
	number = 1 if plant else level.number
	semitones = KEYS.get(number,0.0)
	# One kick, one sound: the plant's own strike plays the new one.
	if plant and not Bank.silent() and is_instance_valid(level.strike.sound):
		level.strike.sound.stream = Bank.fetch("ball_hit")
		level.strike.sound.volume_db = Bank.TABLE.ball_hit[1]
		level.strike.sound.bus = Bank.BUS

func start():
	began = true
	pig = level.selected
	last_tokens = level.energy_tokens
	saved = spawn_point()
	remember_ball()
	play("go")

func spawn_point() -> Vector3: return level.respawn if plant else level.checkpoint

func remember_ball():
	ball_at = level.practice_ball.position
	ball_v = level.practice_ball.linear_velocity

func tick(dt: float):
	if not is_instance_valid(level): return
	now += dt
	if not ready_to_hear: wake()
	for i in range(later.size()-1,-1,-1):
		later[i][0] -= dt
		if later[i][0] <= 0.0:
			var action: Callable = later[i][1]
			later.remove_at(i)
			action.call()
	if AIR.has(number): hold(AIR[number],-9.0 if level.level_finished else 0.0,dt)
	if not level.level_started: return
	if not began: start()
	if level.level_finished:
		for key in loops:
			if not key.begins_with("air_"): hold(key,-80.0,dt)
		return
	since_step += dt
	since_pickup += dt
	hear_pig(dt)
	hear_ball(dt)
	if plant: hear_plant(dt)
	elif "sound_patrols" in level or level.has_method("sound_patrols"): hear_rebuilt(dt)
	elif number == 2: hear_alley(dt)
	elif "fly_left" in level: hear_run(dt)
	elif number == 3: hear_rush(dt)
	elif number == 4: hear_festival(dt)

# ---------------------------------------------------------------- the pig

func hear_pig(dt: float):
	var switched: bool = pig != level.selected
	if switched:
		pig = level.selected
		feet = [0.5,0.5]
		acting = 0.0
		hurry = 0.0
		voice(pig,"a")
	if level.action_time > acting+0.02 and not switched:
		play(Bank.ABILITIES[pig],0.0,-1.5 if pig==7 else 0.0)
		if pig in [0,1,3] and not plant and not level.practice_ball.freeze and level.practice_ball.position.distance_to(level.hero.position) < 2.7:
			play("ball_hit",0.0 if pig!=3 else -4.0)
			remember_ball()
	acting = level.action_time
	var out: bool = not plant and level.respawn_delay > 0.0
	if gone and not out: play("respawn")
	gone = out
	if out:
		down = false
		fall_speed = 0.0
		hurry = 0.0
		return
	var grounded: bool = level.grounded if plant else level.on_ground
	if grounded and not down and fall_speed > 1.6:
		var force := clampf((fall_speed-6.5)*1.3,-9.0,3.0)
		play("land_"+surface(),force,12.0*log(HEFT[pig])/log(2.0)*0.6)
		since_step = 0.0
	down = grounded
	fall_speed = maxf(0.0,-(level.jump_speed if plant else level.walker.velocity.y))
	var speed := Vector2(level.move_velocity.x,level.move_velocity.z).length()
	hear_feet(speed,grounded)
	if speed > 5.2 and grounded: hurry = 0.13
	else:
		if hurry > 0.0 and speed < 1.5 and grounded:
			play("skid")
			hurry = 0.0
		hurry = maxf(0.0,hurry-dt)

func hear_feet(speed: float, grounded: bool):
	# A runner level has its own running gait, with a moment in the air between feet.
	var running: bool = "run_gait" in level and level.run_gait != null
	var gait = level.run_gait if running else level.gait
	if not gait: return
	for i in range(2):
		# Where this foot is in its stride. It touches down as the count wraps to zero.
		var f := fposmod(gait.phase+0.5*i-(0.5-gait.contact)*0.5,1.0)
		if feet[i] > 0.6 and f < 0.4 and grounded and speed > 0.7 and gait.blend > 0.25 and since_step > STEP_RATE:
			since_step = 0.0
			if running:
				# Heavier pigs land lower and a touch louder. No two steps quite alike.
				play("run_"+surface(),gait.thud+dice.randf_range(-1.2,0.6)-1.0*i,12.0*log(HEFT[pig])/log(2.0))
			else:
				play("step_"+surface(),clampf((speed-4.0)*1.4,-5.0,3.5)-1.5*i,12.0*log(HEFT[pig])/log(2.0))
		feet[i] = f

func surface() -> String:
	if plant: return "metal" if level.elevator_riding or level.riding or level.hero.position.y > 0.3 else "deck"
	if "surface_kind" in level: return level.surface_kind
	# The rebuilt Morning Rush runs over planks from start to finish.
	if "fly_left" in level: return "wood"
	if number == 3 and level.riding: return "metal"
	if level.step >= 2 and number in [2,4] and level.hero.position.z < -1.25 and level.hero.position.z > -8.0:
		return "wood" if number == 4 else "metal"
	return "deck"

# ---------------------------------------------------------------- the ball

func hear_ball(dt: float):
	var ball: RigidBody3D = level.practice_ball
	var v := ball.linear_velocity
	var speed := v.length()
	if ball.position.distance_to(ball_at) > maxf(1.2,speed*dt*3.0):
		play("ball_reset",-far(ball.position,7.0,40.0))
	elif not ball.freeze and ball.is_visible_in_tree():
		# A kick is heard already. What's left is the floor, the walls and the copper bank.
		var knock := (v-ball_v).length()-18.0*dt
		if knock > 1.1 and acting < 0.3 or knock > 3.0 and acting <= 0.0:
			play("ball_bounce",clampf((knock-6.0)*2.2,-14.0,2.0)-far(ball.position,4.0),0.0,ball.position)
	remember_ball()
	var rolling := clampf((speed-0.35)/4.0,0.0,1.0) if ball.position.y < 0.75 and not ball.freeze else 0.0
	hold("loop_roll",linear_to_db(rolling)-far(ball.position,4.0) if rolling > 0.02 else -80.0,dt,ball.position,0.8+0.5*rolling)

# Decibels to take off a sound this far from the pig. Silent past the limit.
func far(at: Vector3, near: float, limit := 15.0) -> float:
	var d := at.distance_to(level.hero.position)
	if d > limit: return 80.0
	return 20.0*log(maxf(1.0,d/near))/log(10.0)+18.0*smoothstep(limit*0.6,limit,d)

func beside(key: String, at: Vector3, near: float, dt: float, on := true, pitch := 1.0, limit := 15.0):
	hold(key,-far(at,near,limit) if on else -80.0,dt,at,pitch)

# ---------------------------------------------------------------- each level's machines

func hear_plant(dt: float):
	beside("loop_generator",Vector3(5,1.2,5),2.5,dt,level.powered)
	var lift: Vector3 = level.elevator.position
	var climb: float = lift.y-was("lift",lift.y)
	var moving := absf(climb) > 0.0001
	# Physics moves the lift. A fast screen can draw twice in between, so wait a moment.
	var idle: float = 0.0 if moving else world.get("lift_idle",1.0)+dt
	world.lift_idle = idle
	beside("loop_lift",lift,3.0,dt,idle < 0.05,1.0 if climb >= 0.0 else 0.92)
	if idle >= 0.05 and world.get("lift_on",false): play("lift_stop",-far(lift,3.0),0.0,lift)
	world.lift_on = idle < 0.05
	var live: bool = level.hazard_active()
	var grid: Vector3 = level.hazard.position
	if rises("live",live): play("grid_on",-far(grid,3.0,11.0),0.0,grid)
	beside("loop_grid",grid,2.5,dt,live,1.0,11.0)
	beside("loop_drone",level.yard.drone.position,2.2,dt,true,1.0,10.0)
	if rises("gate",level.gate_unlocked()):
		play("gate",-far(level.puzzle_gate.position,7.0,30.0),0.0,level.puzzle_gate.position)

func hear_alley(dt: float):
	if level.step == 2:
		if rises("building",level.steam_clock > 1.76 and not level.hot): play("steam_warn",-far(VENT,4.0),0.0,VENT)
		if rises("hot",level.hot): play("steam",-far(VENT,4.0),0.0,VENT)
	patrol(level.bot,"loop_bot","bot_beep",dt)

func hear_rush(dt: float):
	var cart: Vector3 = level.tram.position
	var moved: float = absf(cart.z-was("tram",cart.z))
	var running: bool = level.step == 2 and moved > 0.0001 and moved < 0.5
	beside("loop_tram",cart,3.5,dt,running)
	if running:
		# One clack for each sleeper the front wheels cross.
		var tie := floori((cart.z-0.9)/1.13)
		if tie != was("tie",tie): play("tram_clack",-far(cart,3.5),0.0,cart)
	if rises("docked",level.docked): play("tram_dock",-far(cart,5.0),0.0,cart)
	beside("loop_beam",Vector3(2,0.5,level.BEAM),2.5,dt,level.beam.visible,1.0,9.0)
	# The clock is the finish line, and it gets louder on the way there.
	var second := floori(level.level_time)
	if second != was("second",second) and level.hero.position.z < -3.0:
		play("tick" if second%2 else "tock",clampf((-level.hero.position.z-15.0)*0.9,-12.0,0.0),0.0,Vector3(CLOCK.x,level.hero.position.y,CLOCK.z))

# Morning Rush, rebuilt: one long run over the roofs, with the wings.
func hear_run(dt: float):
	var from: Vector3 = level.hero.position
	if level.fly_left > 0.0:
		if rises("tiring",level.fly_left < 1.6): play("wings_low")
	elif world.get("flying",false):
		world.tiring = false
		# Falling off the map takes the wings away too, but that already has its own sound.
		if level.respawn_delay <= 0.0: play("wings_out")
	world.flying = level.fly_left > 0.0
	var line := Vector3(level.tram_x(),1.0,level.CROSSING_Z)
	beside("loop_tram",line,6.0,dt,absf(line.x) < 20.0,1.15,24.0)
	var post := Vector3(0.6,2.0,level.CROSSING_Z)
	var stroke := floori(level.tram_clock/0.5)
	if stroke != was("stroke",stroke) and level.bells_on():
		play("crossing",-far(post,7.0,26.0),0.0 if stroke%2 else -2.0,post)
	var hang: float = level.swing.rotation.z
	var board: Vector3 = level.swing.position-Vector3.UP*2.4
	if signf(hang) != was("hang",signf(hang)): play("swoosh",-far(board,4.0,14.0),0.0,board)
	for b in level.flock:
		if rises("bird%d" % b.get_instance_id(),b.get_meta("flying",0.0) > 0.0): play("birds",-far(b.position,3.0),0.0,b.position)
	var second := floori(level.level_time)
	if second != was("second",second) and from.z < -70.0:
		play("tick" if second%2 else "tock",clampf((-from.z-100.0)*0.4,-12.0,0.0),0.0,Vector3(0.6,from.y,level.GATE.z-6.0))

# The rebuilt Power Plant, Service Alley and Festival Square (run_base.gd).
# Each lists its moving hazards in sound_patrols(): [node, hum, toot].
func hear_rebuilt(dt: float):
	if level.fly_left > 0.0:
		if rises("tiring",level.fly_left < 1.6): play("wings_low")
	elif world.get("flying",false):
		world.tiring = false
		if level.respawn_delay <= 0.0: play("wings_out")
	world.flying = level.fly_left > 0.0
	for p in level.sound_patrols():
		patrol(p[0],p[1],p[2],dt)
	for b in level.flock:
		if rises("bird%d" % b.get_instance_id(),b.get_meta("flying",0.0) > 0.0): play("birds",-far(b.position,3.0),0.0,b.position)
	if "hot" in level:
		var vent: Vector3 = level.get("hazard_at") if "hazard_at" in level else level.hero.position
		if rises("hot",level.hot): play("steam" if number == 2 else "grid_on",-far(vent,4.0),0.0,vent)

func hear_festival(dt: float):
	var rolling := -1
	for i in range(level.sliding.size()):
		if level.sliding[i]: rolling = i
	var at: Vector3 = level.drums[rolling].position if rolling >= 0 else world.get("drum",Vector3.ZERO)
	world.drum = at
	beside("loop_slide",at,3.5,dt,rolling >= 0,0.8 if rolling == 2 else 1.0)
	patrol(level.float_cart,"loop_float","honk",dt)

# Carts that shuttle back and forth toot when they turn round.
func patrol(cart: Node3D, hum: String, toot: String, dt: float):
	beside(hum,cart.position,2.5,dt,true,1.0,11.0)
	var way := signf(cart.position.x-was(hum,cart.position.x))
	if way != 0.0 and way != was(toot,way) and cart.position.distance_to(level.hero.position) < 7.0:
		play(toot,-far(cart.position,3.0),0.0,cart.position)

# ---------------------------------------------------------------- what the levels call

func cue(key: String):
	if not is_instance_valid(level): return
	if not ready_to_hear: wake()
	match key:
		"jump":
			if "fly_left" in level and level.fly_left > 0.0 and not level.on_ground and level.walker.velocity.y < 6.0:
				play("flap")
				return
			if not plant and level.walker.velocity.y > 9.0:
				play("spring")
				return
			play("jump",0.0,12.0*log(HEFT[level.selected])/log(2.0)*0.8)
			jumps += 1
			# A small grunt of effort now and then.
			if jumps%3 == 1: voice(level.selected,"b")
		"pickup":
			if "crates" in level:
				var whole: int = level.crates.filter(func(c): return c.visible).size()
				if whole < world.get("crates",level.crates.size()): play("crate")
				world.crates = whole
			if level.energy_tokens == last_tokens and not plant:
				play("lever")
			else:
				combo = mini(combo+1,LADDER.size()-1) if since_pickup < 2.2 else 0
				since_pickup = 0.0
				play("pickup",0.0,LADDER[combo])
			last_tokens = level.energy_tokens
		"bonus":
			last_tokens = level.energy_tokens
			# The rebuilt Morning Rush calls this for the wings as well as for the fuse.
			var fuse := rises("fuse",level.secret_found)
			play("wings" if not fuse and "fly_left" in level and level.fly_left > 0.0 else "bonus")
		"hit": ouch()
		"power":
			if "power_sound" in level and level.power_sound != "": play(level.power_sound)
			elif plant: play("generator")
			elif number == 2: play("shutters")
			elif number == 3: play("magnet" if level.step == 0 else "tram_bell")
			else: play("drum_push")
			last_tokens = level.energy_tokens
		"plate":
			if number == 3 and level.step == 3: play("checkpoint")
			elif number == 4:
				var done: int = level.docked.count(true)
				# Two drums that dock together answer each other: dum, DUM.
				if done == 2 and now-recent.get("drum_1",-1.0) < 0.12: soon(0.14,play.bind("drum_2"))
				else: play("drum_%d" % clampi(done,1,3))
				if done == 3: soon(0.3,play.bind("bridge"))
			else:
				play("plate")
				if number == 2 or "fly_left" in level: soon(0.22,play.bind("bridge"))
		"relay":
			if number == 4 and level.step == 1: soon(0.3,play.bind("barricade"))
			else: play("relay")
		"warning":
			# Join the charge partway if the pig walks in late, so it always ends as the floor goes live.
			var gone_by: float = level.WARNING_TIME-level.hazard_seconds_left() if plant else 0.0
			play("warning",0.0,0.0,null,clampf(gone_by,0.0,0.7))
		"clear":
			play("clear")
			var who: int = level.selected
			soon(0.95,voice.bind(who,"yay"))
			# Friends waiting at the finish join in: Oynk, Penny and Nibbles.
			if "crowd" in level:
				for i in range(3): soon(1.2+0.22*i,voice.bind([0,3,6][i],"yay",-4.0))
		_: play(key)
	if key in ["power","relay","plate"] and not plant: soon(0.45,save_chime)

# The short chime for a new checkpoint, once the bigger sound has had its moment.
func save_chime():
	if level.level_finished or spawn_point() == saved: return
	saved = spawn_point()
	play("checkpoint",-5.0)

func ouch():
	var pos: Vector3 = level.hero.position
	if not plant and pos.y < -1.0:
		play("fall")
		return
	play("hit")
	if number == 3 and level.step == 2: play("zap")
	if plant and level.hazard_active(): play("zap")
	voice(level.selected,"ow")
	if plant: soon(0.3,play.bind("respawn"))

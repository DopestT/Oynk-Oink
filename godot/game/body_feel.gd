extends RefCounted
# Whole-body reactions layered on top of the crew gait: bank into turns,
# pitch with speed changes, stretch on takeoff and squash on landing.
# Visual only. Nothing here moves the walker or changes speed, collision or timing.
const LAND_TIME := 0.24
const RISE_TIME := 0.16
const MAX_BANK := 0.2
const MAX_PITCH := 0.13
var lean := 0.0
var tilt := 0.0
var last_speed := 0.0
var land_left := 0.0
var land_amount := 0.0
var rise_left := 0.0

func reset(hero: Node3D):
	lean = 0.0
	tilt = 0.0
	last_speed = 0.0
	land_left = 0.0
	rise_left = 0.0
	if is_instance_valid(hero):
		hero.rotation.x = 0.0
		hero.rotation.z = 0.0
		hero.scale = Vector3.ONE

func takeoff():
	land_left = 0.0
	rise_left = RISE_TIME

func land(fall_speed: float):
	rise_left = 0.0
	land_amount = clampf(fall_speed/32.0,0.06,0.28)
	land_left = LAND_TIME

# Positive squashes, negative stretches. Both curves end at exactly zero.
func stretch(dt: float) -> float:
	var s := 0.0
	if land_left > 0.0:
		land_left = maxf(0.0,land_left-dt)
		var u := 1.0-land_left/LAND_TIME
		# A quick squash, a small springy rebound, then rest.
		s = land_amount/0.63*pow(1.0-u,2.0)*sin(2.2*PI*u)
	elif rise_left > 0.0:
		rise_left = maxf(0.0,rise_left-dt)
		var u := 1.0-rise_left/RISE_TIME
		s = -0.16/0.58*(1.0-u)*sin(PI*u)
	return s

func update(hero: Node3D, dt: float, speed: float, turn_rate: float, grounded: bool):
	if dt <= 0.0 or not is_instance_valid(hero): return
	var accel := (speed-last_speed)/dt
	last_speed = speed
	# turn_rate follows the crew's own sign: positive turns toward +X.
	var bank := clampf(-turn_rate*speed*0.0042,-MAX_BANK,MAX_BANK)*(1.0 if grounded else 0.45)
	var pitch := clampf(accel/42.0,-1.0,1.0)*MAX_PITCH if grounded else 0.0
	lean = lerpf(lean,bank,1.0-exp(-11.0*dt))
	tilt = lerpf(tilt,pitch,1.0-exp(-8.0*dt))
	hero.rotation.x = tilt
	hero.rotation.z = lean
	var s := stretch(dt)
	hero.scale = Vector3(1.0+s*0.55,1.0-s,1.0+s*0.55) if s != 0.0 else Vector3.ONE

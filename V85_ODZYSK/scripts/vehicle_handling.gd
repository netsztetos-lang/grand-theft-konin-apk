extends RefCounted

const WHEELBASE:= [2.83, 2.4904, 2.9432, 2.7168, 2.79321]
const TRACK:= [1.59, 1.4946, 1.59, 1.6536, 1.59]
const TOP_SPEED:= [36.0, 34.0, 35.0, 32.0, 28.0]
const DRIVE_ACCEL:= [9.5, 9.8, 8.8, 8.0, 6.8]
const BRAKE_ACCEL:= [12.5, 12.5, 12.0, 11.5, 10.5]
const REVERSE_DELAY:= 0.16
const REVERSE_SPEED:= 7.0
const GRIP_NORMAL:= 13.0
const GRIP_HAND:= 16.0

static func profile_index(variant: int) -> int:
	return clampi(variant, 0, 4)

static func steering_angle(input: float, velocity: float, wheelbase: float, handbrake: bool) -> float:

	var cap:= atan((GRIP_HAND if handbrake else GRIP_NORMAL) * wheelbase / maxf(velocity * velocity, 1.0))
	return clampf(input, -1.0, 1.0) * minf(0.76 if handbrake else 0.7, cap)

static func yaw_rate(velocity: float, angle: float, wheelbase: float) -> float:
	return velocity * tan(angle) / maxf(wheelbase, 0.1)

static func ackermann(center: float, wheelbase: float, track: float, wheel_x: float) -> float:
	if absf(center) < 0.0001:
		return 0.0
	var radius:= wheelbase / tan(absf(center))

	var inner_offset:= signf(center) * signf(wheel_x) * track * 0.5
	return signf(center) * atan(wheelbase / maxf(0.25, radius - inner_offset))

static func wheel_speed_factor(angle: float, wheelbase: float, track: float, wheel_x: float, front: bool) -> float:
	if absf(angle) < 0.0001:
		return 1.0
	var radius:= wheelbase / tan(absf(angle))
	var side_radius:= radius - signf(angle) * signf(wheel_x) * track * 0.5
	return Vector2(side_radius, wheelbase if front else 0.0).length() / radius

static func damped_spring(value: float, rate: float, target: float, omega: float, delta: float) -> Vector2:

	var displacement:= value - target
	var c:= rate + omega * displacement
	var decay:= exp( - omega * delta)
	return Vector2(target + (displacement + c * delta) * decay, (rate - omega * c * delta) * decay)

static func step_speed(speed: float, gas: bool, brake: bool, hand: bool, reverse_time: float, delta: float, variant: int) -> Vector2:
	var i:= profile_index(variant)
	var v:= speed
	var timer:= reverse_time
	if gas and brake:
		return Vector2(move_toward(v, 0.0, BRAKE_ACCEL[i] * delta), 0.0)
	if brake:
		if v > 0.0:
			return Vector2(move_toward(v, 0.0, BRAKE_ACCEL[i] * delta), 0.0)
		timer += delta
		if timer >= REVERSE_DELAY:
			v = move_toward(v, - REVERSE_SPEED, 4.0 * delta)
	elif gas:
		timer = 0.0
		if v < 0.0:
			v = move_toward(v, 0.0, BRAKE_ACCEL[i] * delta)
		else:
			var limit: float = minf(float(TOP_SPEED[i]), 12.0) if hand else float(TOP_SPEED[i])
			var accel: float = float(DRIVE_ACCEL[i]) * lerpf(1.0, 0.64, clampf(v / limit, 0.0, 1.0))
			v = move_toward(v, limit, accel * delta if v < limit else 12.0 * delta)
	else:
		timer = 0.0
		v = move_toward(v, 0.0, (12.0 if hand else 0.7 + absf(v) * 0.035) * delta)
	return Vector2(v, timer)

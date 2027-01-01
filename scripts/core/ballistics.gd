class_name Ballistics
extends RefCounted

## Pure projectile math used by the sling and covered by headless tests.

const GRAVITY := 9.8


static func step(position: Vector3, velocity: Vector3, delta: float, gravity: float = GRAVITY) -> Dictionary:
	var next_velocity := velocity + Vector3(0.0, -gravity, 0.0) * delta
	var next_position := position + next_velocity * delta
	return {
		"position": next_position,
		"velocity": next_velocity,
	}


static func distance_point_to_segment(point: Vector3, start: Vector3, end: Vector3) -> float:
	var segment := end - start
	var length_squared := segment.length_squared()
	if length_squared <= 0.000001:
		return point.distance_to(start)
	var t := clampf((point - start).dot(segment) / length_squared, 0.0, 1.0)
	return point.distance_to(start + segment * t)


static func closest_point_on_segment(point: Vector3, start: Vector3, end: Vector3) -> Vector3:
	var segment := end - start
	var length_squared := segment.length_squared()
	if length_squared <= 0.000001:
		return start
	var t := clampf((point - start).dot(segment) / length_squared, 0.0, 1.0)
	return start + segment * t


## Angle in degrees between an aim direction and the vector from origin to target.
static func aim_angle_degrees(origin: Vector3, aim_direction: Vector3, target: Vector3) -> float:
	var to_target := target - origin
	if to_target.length_squared() <= 0.000001 or aim_direction.length_squared() <= 0.000001:
		return 180.0
	var dot_value := clampf(aim_direction.normalized().dot(to_target.normalized()), -1.0, 1.0)
	return rad_to_deg(acos(dot_value))


## Velocity that makes a projectile launched at origin pass through target after
## a direct arc. Flight time comes from the horizontal distance and speed.
static func solve_velocity_to_target(origin: Vector3, target: Vector3, speed: float, gravity: float = GRAVITY) -> Vector3:
	var to_target := target - origin
	var horizontal_distance := Vector2(to_target.x, to_target.z).length()
	var flight_time := maxf(horizontal_distance / maxf(speed, 0.001), 0.05)
	return to_target / flight_time + Vector3.UP * (0.5 * gravity * flight_time)


## Horizontal (XZ) distance between two points.
static func planar_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Returns how far a point lies inside a ground lane (0 at the center line).
## The projection is clamped to the segment; `-1.0` means outside its ends.
static func lane_hit_distance(point: Vector3, lane_start: Vector3, lane_end: Vector3) -> float:
	var segment := Vector3(lane_end.x - lane_start.x, 0.0, lane_end.z - lane_start.z)
	var length_squared := segment.length_squared()
	if length_squared <= 0.000001:
		return planar_distance(point, lane_start)
	var to_point := Vector3(point.x - lane_start.x, 0.0, point.z - lane_start.z)
	var t := to_point.dot(segment) / length_squared
	if t < 0.0 or t > 1.0:
		return -1.0
	var closest := Vector3(lane_start.x, 0.0, lane_start.z) + segment * t
	return planar_distance(point, closest)

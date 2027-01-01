extends "res://tests/test_case.gd"


func test_point_to_segment_distance() -> void:
	var start := Vector3(0.0, 0.0, 0.0)
	var end := Vector3(10.0, 0.0, 0.0)
	assert_true(absf(Ballistics.distance_point_to_segment(Vector3(5.0, 3.0, 0.0), start, end) - 3.0) < 0.001, "distancia perpendicular")
	assert_true(absf(Ballistics.distance_point_to_segment(Vector3(-2.0, 0.0, 0.0), start, end) - 2.0) < 0.001, "distancia más allá del inicio")
	assert_true(absf(Ballistics.distance_point_to_segment(Vector3(13.0, 4.0, 0.0), start, end) - 5.0) < 0.001, "distancia más allá del final")
	var closest := Ballistics.closest_point_on_segment(Vector3(4.0, 2.0, 0.0), start, end)
	assert_true(closest.distance_to(Vector3(4.0, 0.0, 0.0)) < 0.001, "punto más cercano en el segmento")


func test_step_applies_gravity() -> void:
	var result := Ballistics.step(Vector3(0.0, 10.0, 0.0), Vector3(0.0, 0.0, -5.0), 0.1)
	var position: Vector3 = result["position"]
	var velocity: Vector3 = result["velocity"]
	assert_true(absf(position.y - 9.902) < 0.001, "la altura cae con la gravedad")
	assert_true(absf(position.z + 0.5) < 0.001, "el avance horizontal se conserva")
	assert_true(absf(velocity.y + 0.98) < 0.001, "la velocidad vertical disminuye")
	assert_true(absf(velocity.z + 5.0) < 0.001, "la velocidad horizontal no cambia")


func test_aim_angle_degrees() -> void:
	var origin := Vector3(0.0, 1.7, 5.0)
	var forward := Vector3(0.0, 0.0, -1.0)
	assert_true(Ballistics.aim_angle_degrees(origin, forward, Vector3(0.0, 1.7, -5.0)) < 0.01, "objetivo justo delante")
	assert_true(absf(Ballistics.aim_angle_degrees(origin, forward, Vector3(10.0, 1.7, 5.0)) - 90.0) < 0.01, "objetivo a 90 grados")
	assert_true(Ballistics.aim_angle_degrees(origin, forward, Vector3(0.0, 1.7, 15.0)) > 179.0, "objetivo a la espalda")


func test_solve_velocity_passes_through_target() -> void:
	var origin := Vector3(0.0, 1.7, 6.5)
	var target := Vector3(0.5, 3.9, -4.2)
	var velocity := Ballistics.solve_velocity_to_target(origin, target, 32.0)
	var position := origin
	var minimum_distance := INF
	var dt := 1.0 / 60.0
	for i in 120:
		var next := Ballistics.step(position, velocity, dt)
		var next_position: Vector3 = next["position"]
		minimum_distance = minf(minimum_distance, Ballistics.distance_point_to_segment(target, position, next_position))
		position = next_position
		velocity = next["velocity"]
		if position.z < target.z - 1.0:
			break
	assert_true(minimum_distance < 0.08, "la trayectoria pasa junto al objetivo (distancia mínima %f)" % minimum_distance)


func test_lane_hit_distance() -> void:
	var start := Vector3(0.0, 0.0, 0.0)
	var end := Vector3(0.0, 0.0, 10.0)
	assert_true(absf(Ballistics.lane_hit_distance(Vector3(0.8, 0.0, 5.0), start, end) - 0.8) < 0.001, "dentro del carril")
	assert_true(Ballistics.lane_hit_distance(Vector3(0.0, 0.0, 11.0), start, end) < 0.0, "más allá del final")
	assert_true(Ballistics.lane_hit_distance(Vector3(0.0, 0.0, -1.0), start, end) < 0.0, "antes del inicio")
	assert_true(Ballistics.lane_hit_distance(Vector3(0.0, 0.0, 0.0), start, end) < 0.001, "en el origen del carril")

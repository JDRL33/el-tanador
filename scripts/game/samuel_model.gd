extends Node3D

## Samuel, the prophet of Israel, for the anointing cinematic. Sculpted elder
## with a flowing robe, indigo mantle, long white beard and a horn of oil.
## Faces +Z.

var _body: Node3D
var _arm_horn: Node3D
var _horn: Node3D
var _head_pivot: Node3D
var _elapsed := 0.0
var _walking := false
var _walk_phase := 0.0
var _horn_raised := false
var _horn_t := 0.0


func _ready() -> void:
	_build()


func set_walking(value: bool) -> void:
	_walking = value


func set_horn_raised(value: bool) -> void:
	_horn_raised = value


func _process(delta: float) -> void:
	_elapsed += delta
	if _body == null:
		return
	_horn_t = move_toward(_horn_t, 1.0 if _horn_raised else 0.0, delta * 1.1)
	var s := smoothstep(0.0, 1.0, _horn_t)
	var s2 := smoothstep(0.15, 1.0, _horn_t)
	var bob := sin(_elapsed * 1.5) * 0.006
	var sway := sin(_elapsed * 1.1) * 0.012
	if _walking:
		_walk_phase += delta * 5.4
		bob = absf(sin(_walk_phase)) * 0.022
		sway = sin(_walk_phase) * 0.035
	_body.position.y = bob
	_body.rotation.z = lerpf(_body.rotation.z, sway, clampf(delta * 6.0, 0.0, 1.0))
	_body.rotation.x = lerpf(_body.rotation.x, 0.03 + 0.02 * sin(_elapsed * 1.5), clampf(delta * 4.0, 0.0, 1.0))
	_arm_horn.rotation.x = lerpf(-0.28, -1.84, s) + sin(_elapsed * 1.3) * 0.02
	_arm_horn.rotation.z = lerpf(0.08, -0.12, s)
	_horn.rotation.x = lerpf(0.0, 0.92, s2)
	_horn.position = Vector3(0.0, -0.58, 0.12 + 0.16 * s2)
	if _head_pivot != null:
		_head_pivot.rotation.x = lerpf(0.08, -0.14, s) + sin(_elapsed * 1.5) * 0.012
		_head_pivot.rotation.y = sin(_elapsed * 0.55) * 0.045
		_head_pivot.rotation.z = lerpf(0.0, -0.05, s)


func _build() -> void:
	var robe := BlockoutKit.toon(Color("cdb892"), {
		"cloth": true, "shadow_tint": Color(0.42, 0.38, 0.56), "rim_color": Color(1.0, 0.85, 0.62),
		"rim_strength": 0.3, "specular_strength": 0.05, "sheen": 0.05, "ambient_boost": 0.08,
		"pattern_strength": 0.07, "pattern_scale": 14.0, "pattern_color": Color("b39c76"), "outline": 0.009,
	})
	var robe_dark := BlockoutKit.toon(Color("a8906b"), {
		"cloth": true, "shadow_tint": Color(0.36, 0.32, 0.5), "rim_color": Color(1.0, 0.82, 0.58),
		"rim_strength": 0.28, "specular_strength": 0.04, "ambient_boost": 0.06, "outline": 0.008,
	})
	var mantle := BlockoutKit.toon(Color("3d5369"), {
		"cloth": true, "shadow_tint": Color(0.12, 0.16, 0.28), "rim_color": Color(0.82, 0.88, 0.96),
		"rim_strength": 0.34, "specular_strength": 0.05, "sheen": 0.05, "ambient_boost": 0.08,
		"pattern_strength": 0.1, "pattern_scale": 16.0, "pattern_color": Color("2f4357"), "outline": 0.01,
	})
	var mantle_dark := BlockoutKit.toon(Color("2c3e50"), {
		"cloth": true, "shadow_tint": Color(0.09, 0.12, 0.23), "rim_color": Color(0.78, 0.84, 0.94),
		"rim_strength": 0.3, "specular_strength": 0.04, "outline": 0.009,
	})
	var skin := BlockoutKit.toon(Color("b8835e"), {
		"shadow_tint": Color(0.42, 0.26, 0.3), "rim_color": Color(1.0, 0.8, 0.58),
		"rim_strength": 0.26, "specular_strength": 0.1, "shininess": 18.0, "ambient_boost": 0.05, "outline": 0.0055,
	})
	var skin_shade := BlockoutKit.toon(Color("9c6c4e"), {
		"shadow_tint": Color(0.36, 0.22, 0.27), "rim_strength": 0.2, "specular_strength": 0.08,
	})
	var hair := BlockoutKit.toon(Color("e6e0d4"), {
		"shadow_tint": Color(0.5, 0.5, 0.64), "rim_color": Color(1.0, 0.93, 0.8),
		"rim_strength": 0.36, "specular_strength": 0.14, "sheen": 0.22, "ambient_boost": 0.06,
		"outline": 0.0065,
	})
	var hair_shade := BlockoutKit.toon(Color("c9c2b6"), {
		"shadow_tint": Color(0.42, 0.42, 0.57), "rim_color": Color(0.98, 0.9, 0.78),
		"rim_strength": 0.3, "sheen": 0.18,
	})
	var leather := BlockoutKit.toon(Color("5c3b26"), {
		"shadow_tint": Color(0.22, 0.15, 0.24), "rim_color": Color(1.0, 0.7, 0.42),
		"rim_strength": 0.32, "specular_strength": 0.18, "outline": 0.007,
	})
	var wood := BlockoutKit.toon(Color("5b3c25"), {
		"shadow_tint": Color(0.2, 0.14, 0.22), "rim_color": Color(1.0, 0.72, 0.42),
		"rim_strength": 0.34, "specular_strength": 0.16, "outline": 0.008,
	})
	var gold := BlockoutKit.toon(Color("cfa04a"), {
		"shadow_tint": Color(0.4, 0.26, 0.22), "rim_color": Color(1.0, 0.9, 0.65),
		"rim_strength": 0.5, "specular_strength": 0.64, "shininess": 32.0, "metallic_tint": 0.42,
	})
	var sash := BlockoutKit.toon(Color("c0974f"), {
		"cloth": true, "shadow_tint": Color(0.4, 0.28, 0.28), "rim_color": Color(1.0, 0.86, 0.6),
		"rim_strength": 0.32, "specular_strength": 0.06, "pattern_strength": 0.1, "pattern_scale": 20.0,
		"pattern_color": Color("a07a3a"),
	})
	var horn_mat := BlockoutKit.toon(Color("6e4526"), {
		"shadow_tint": Color(0.2, 0.12, 0.18), "rim_color": Color(1.0, 0.82, 0.55),
		"rim_strength": 0.42, "specular_strength": 0.5, "shininess": 34.0, "sheen": 0.25, "outline": 0.008,
	})
	var horn_light := BlockoutKit.toon(Color("9a6a3c"), {
		"shadow_tint": Color(0.3, 0.19, 0.22), "rim_color": Color(1.0, 0.86, 0.6),
		"rim_strength": 0.45, "specular_strength": 0.52, "shininess": 34.0,
	})
	var eye := BlockoutKit.toon(Color("1c1212"), {"rim_strength": 0.1, "specular_strength": 0.35})
	var eye_white := BlockoutKit.toon(Color("ece5d7"), {"shadow_tint": Color(0.55, 0.54, 0.68), "rim_strength": 0.04, "specular_strength": 0.3})
	var catchlight := BlockoutKit.toon(Color("fff6e8"), {"rim_strength": 0.0, "specular_strength": 0.0, "emission_color": Color("fff6e8"), "emission_strength": 1.3})
	var lip := BlockoutKit.toon(Color("8c5444"), {"shadow_tint": Color(0.36, 0.2, 0.24), "rim_strength": 0.15})

	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)

	# Sandals peeking under the robe.
	for side in [-1.0, 1.0]:
		var sd: float = float(side)
		SculptKit.add(_body, SculptKit.sculpted_sphere(Vector3(0.06, 0.045, 0.13), 9, 16), leather, Vector3(sd * 0.13, 0.05, 0.14), Vector3.ZERO, Vector3.ONE, "Sandal")
		SculptKit.add(_body, SculptKit.band(sd * 0.13, 0.075, 0.06, 0.055, 0.066, 0.016, 0.008, 16, 2.1), leather, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SandalStrap")

	# Long flowing robe.
	SculptKit.add(_body, SculptKit.vertical_loft([
		{"y": 0.055, "rx": 0.378, "rz": 0.318, "fold": 0.05, "folds": 9, "phase": -0.6, "n": 2.05},
		{"y": 0.32, "rx": 0.33, "rz": 0.28, "fold": 0.04, "folds": 9, "phase": -0.45, "n": 2.08},
		{"y": 0.62, "rx": 0.29, "rz": 0.245, "fold": 0.03, "folds": 9, "phase": -0.25, "n": 2.12},
		{"y": 0.86, "rx": 0.265, "rz": 0.225, "fold": 0.02, "folds": 9, "phase": -0.1, "n": 2.15},
		{"y": 1.0, "rx": 0.235, "rz": 0.2, "n": 2.15},
		{"y": 1.16, "rx": 0.26, "rz": 0.215, "n": 2.2},
		{"y": 1.32, "rx": 0.32, "rz": 0.205, "n": 2.3},
		{"y": 1.4, "rx": 0.25, "rz": 0.18, "n": 2.2},
		{"y": 1.45, "rx": 0.125, "rz": 0.115, "n": 2.0},
	], 30, false, true), robe, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Robe")
	# Hem trim band.
	SculptKit.add(_body, SculptKit.vertical_loft([
		{"y": 0.07, "rx": 0.382, "rz": 0.322, "fold": 0.05, "folds": 9, "phase": -0.6, "n": 2.05},
		{"y": 0.12, "rx": 0.366, "rz": 0.31, "fold": 0.046, "folds": 9, "phase": -0.57, "n": 2.05},
	], 30, false, false), mantle_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "RobeHem")

	# Embroidered priestly stole down the front.
	var stole_path := [Vector3(0.0, 1.38, 0.2), Vector3(0.0, 1.18, 0.222), Vector3(0.0, 0.98, 0.212), Vector3(0.0, 0.62, 0.262), Vector3(0.0, 0.26, 0.314), Vector3(0.0, 0.1, 0.336)]
	SculptKit.add(_body, SculptKit.tube(stole_path, [Vector2(0.016, 0.075), Vector2(0.016, 0.082), Vector2(0.016, 0.082), Vector2(0.016, 0.088), Vector2(0.016, 0.094), Vector2(0.014, 0.086)], 8, true, Vector3(0.0, 0.0, 1.0)), mantle, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Stole")
	for side in [-1.0, 1.0]:
		var sdx: float = float(side)
		var edge_path := [Vector3(sdx * 0.072, 1.36, 0.204), Vector3(sdx * 0.077, 1.18, 0.227), Vector3(sdx * 0.077, 0.98, 0.217), Vector3(sdx * 0.083, 0.62, 0.266), Vector3(sdx * 0.088, 0.26, 0.318), Vector3(sdx * 0.08, 0.105, 0.34)]
		SculptKit.add(_body, SculptKit.tube(edge_path, 0.009, 6, true, Vector3.UP), gold, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "StoleEdge")
	for i in 3:
		SculptKit.add(_body, SculptKit.sculpted_sphere(Vector3(0.03, 0.03, 0.014), 6, 12), gold, Vector3(0.0, 1.12 - float(i) * 0.3, 0.24 + float(i) * 0.022), Vector3.ZERO, Vector3.ONE, "StoleEmblem%d" % i)

	# Rope sash with knot and tassels.
	SculptKit.add(_body, SculptKit.band(0.0, 1.0, 0.0, 0.243, 0.207, 0.035, 0.018, 28, 2.15), sash, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Sash")
	SculptKit.add(_body, SculptKit.band(0.0, 1.0, 0.0, 0.248, 0.212, 0.011, 0.01, 28, 2.15), leather, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SashCord")
	SculptKit.add(_body, SculptKit.sculpted_sphere(Vector3(0.045, 0.04, 0.035), 8, 14), sash, Vector3(0.1, 0.985, 0.22), Vector3.ZERO, Vector3.ONE, "SashKnot")
	SculptKit.add(_body, SculptKit.tube([Vector3(0.1, 0.97, 0.225), Vector3(0.12, 0.82, 0.25), Vector3(0.115, 0.68, 0.265)], [0.022, 0.02, 0.016], 8, true, Vector3.UP), sash, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SashTailA")
	SculptKit.add(_body, SculptKit.tube([Vector3(0.08, 0.97, 0.23), Vector3(0.07, 0.84, 0.258), Vector3(0.078, 0.73, 0.28)], [0.02, 0.018, 0.014], 8, true, Vector3.UP), sash, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SashTailB")
	SculptKit.add(_body, SculptKit.sculpted_sphere(Vector3(0.024, 0.03, 0.024), 6, 10), gold, Vector3(0.115, 0.675, 0.266), Vector3.ZERO, Vector3.ONE, "SashTasselA")
	SculptKit.add(_body, SculptKit.sculpted_sphere(Vector3(0.022, 0.028, 0.022), 6, 10), gold, Vector3(0.078, 0.725, 0.281), Vector3.ZERO, Vector3.ONE, "SashTasselB")

	# Indigo mantle draped over the shoulders with deep folds.
	var arc0 := deg_to_rad(50.0)
	var arc1 := deg_to_rad(310.0)
	var cols := 29
	var rows := 11
	var mantle_rings: Array = []
	for i in rows:
		var t := float(i) / float(rows - 1)
		var ring: Array = []
		var y_base := lerpf(1.06, 1.345, t) + smoothstep(0.78, 1.0, t) * 0.088
		var rx: float
		var rz: float
		if t < 0.8:
			rx = lerpf(0.392, 0.365, smoothstep(0.0, 0.8, t))
			rz = lerpf(0.272, 0.24, smoothstep(0.0, 0.8, t))
		else:
			var k := smoothstep(0.0, 1.0, (t - 0.8) / 0.2)
			rx = lerpf(0.365, 0.135, k)
			rz = lerpf(0.24, 0.12, k)
		var cz := lerpf(-0.035, 0.0, t)
		var famp := lerpf(0.055, 0.0, pow(t, 1.3))
		var phase := lerpf(-0.7, 0.2, t)
		for j in cols:
			var theta := lerpf(arc0, arc1, float(j) / float(cols - 1))
			var fold := 1.0 + famp * sin(8.0 * theta + phase)
			var backness := pow(maxf(sin(theta * 0.5), 0.0), 1.4)
			var drop := 0.075 * (1.0 - t) * (1.0 - t) * backness
			ring.append(Vector3(sin(theta) * rx * fold, y_base - drop, cz + cos(theta) * rz * fold))
		mantle_rings.append(ring)
	SculptKit.add(_body, SculptKit.rings_mesh(mantle_rings, null, null, false), mantle, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Mantle")
	var collar_pts: Array = []
	for p in mantle_rings[rows - 1]:
		collar_pts.append(p)
	SculptKit.add(_body, SculptKit.tube(collar_pts, 0.028, 10, true, Vector3.UP), mantle_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "MantleCollar")
	var hem_pts: Array = []
	for p in mantle_rings[0]:
		var pp: Vector3 = p
		var outward := Vector3(pp.x, 0.0, pp.z + 0.04).normalized()
		hem_pts.append(pp + outward * 0.004 + Vector3(0.0, 0.004, 0.0))
	SculptKit.add(_body, SculptKit.tube(hem_pts, 0.011, 8, true, Vector3.UP), gold, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "MantleTrim")
	# Front lapels and a bronze clasp.
	for side in [-1.0, 1.0]:
		var sdx: float = float(side)
		var lapel := [Vector3(sdx * 0.065, 1.438, 0.062), Vector3(sdx * 0.095, 1.4, 0.1), Vector3(sdx * 0.118, 1.33, 0.14), Vector3(sdx * 0.128, 1.24, 0.158), Vector3(sdx * 0.132, 1.16, 0.148)]
		SculptKit.add(_body, SculptKit.tube(lapel, [0.018, 0.026, 0.03, 0.028, 0.018], 10, true, Vector3.UP), mantle, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Lapel")
	SculptKit.add(_body, SculptKit.sculpted_sphere(Vector3(0.032, 0.032, 0.015), 8, 16), gold, Vector3(0.088, 1.335, 0.165), Vector3.ZERO, Vector3.ONE, "Clasp")
	SculptKit.add(_body, SculptKit.sculpted_sphere(Vector3(0.012, 0.012, 0.008), 6, 10), mantle_dark, Vector3(0.088, 1.335, 0.18), Vector3.ZERO, Vector3.ONE, "ClaspGem")

	# Left arm with wide sleeve, holding the prophet's staff.
	SculptKit.add(_body, SculptKit.tube([Vector3(-0.27, 1.33, 0.0), Vector3(-0.325, 1.13, 0.03), Vector3(-0.35, 0.95, 0.1), Vector3(-0.365, 0.82, 0.19)], [0.12, 0.13, 0.15, 0.105], 14, true, Vector3.UP), robe, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "LeftSleeve")
	SculptKit.add(_body, SculptKit.band(-0.362, 0.83, 0.185, 0.096, 0.1, 0.028, 0.014, 18, 2.05), mantle_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "LeftCuff")
	SculptKit.add(_body, SculptKit.sculpted_sphere(Vector3(0.055, 0.065, 0.058), 9, 16), skin, Vector3(-0.365, 0.775, 0.225), Vector3.ZERO, Vector3.ONE, "LeftHand")
	for k in 4:
		var fy := 0.805 - float(k) * 0.022
		SculptKit.add(_body, SculptKit.tube([Vector3(-0.405, fy, 0.22), Vector3(-0.455, fy - 0.004, 0.257), Vector3(-0.405, fy - 0.008, 0.29)], [0.017, 0.018, 0.014], 7, true, Vector3.UP), skin, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "LeftFinger%d" % k)
	# Wooden staff with a curved crook.
	var staff_path := [Vector3(-0.42, 0.04, 0.26), Vector3(-0.421, 0.6, 0.25), Vector3(-0.43, 1.2, 0.258), Vector3(-0.447, 1.72, 0.245), Vector3(-0.47, 1.94, 0.19), Vector3(-0.455, 2.06, 0.075), Vector3(-0.39, 2.045, -0.02), Vector3(-0.335, 1.97, -0.012), Vector3(-0.34, 1.91, 0.05)]
	SculptKit.add(_body, SculptKit.tube(staff_path, [0.044, 0.04, 0.036, 0.033, 0.033, 0.035, 0.038, 0.042, 0.054], 10, true, Vector3.UP), wood, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Staff")
	SculptKit.add(_body, SculptKit.band(-0.446, 1.69, 0.245, 0.042, 0.042, 0.035, 0.012, 14, 2.0), gold, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "StaffRing")
	SculptKit.add(_body, SculptKit.band(-0.421, 0.2, 0.259, 0.046, 0.046, 0.05, 0.012, 14, 2.0), leather, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "StaffWrap")

	# Right arm with the horn of oil (pivot raises it during the anointing).
	_arm_horn = Node3D.new()
	_arm_horn.name = "HornArm"
	_arm_horn.position = Vector3(0.26, 1.28, 0.0)
	_body.add_child(_arm_horn)
	SculptKit.add(_arm_horn, SculptKit.sculpted_sphere(Vector3(0.115, 0.12, 0.115), 10, 18), robe, Vector3(0.015, 0.0, 0.0), Vector3.ZERO, Vector3.ONE, "RightShoulder")
	SculptKit.add(_arm_horn, SculptKit.tube([Vector3(0.02, -0.02, 0.0), Vector3(0.055, -0.21, 0.03), Vector3(0.078, -0.4, 0.09), Vector3(0.085, -0.52, 0.135)], [0.115, 0.122, 0.14, 0.095], 14, true, Vector3.UP), robe, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "RightSleeve")
	SculptKit.add(_arm_horn, SculptKit.band(0.085, -0.505, 0.13, 0.09, 0.09, 0.026, 0.013, 18, 2.05), mantle_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "RightCuff")
	SculptKit.add(_arm_horn, SculptKit.sculpted_sphere(Vector3(0.055, 0.06, 0.06), 9, 16), skin, Vector3(0.078, -0.565, 0.155), Vector3.ZERO, Vector3.ONE, "RightHand")
	for k in 4:
		var fy := -0.55 - float(k) * 0.02
		SculptKit.add(_arm_horn, SculptKit.tube([Vector3(0.035, fy, 0.185), Vector3(0.075, fy - 0.006, 0.224), Vector3(0.115, fy - 0.004, 0.192)], [0.016, 0.017, 0.013], 7, true, Vector3.UP), skin, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "RightFinger%d" % k)
	_horn = Node3D.new()
	_horn.name = "Horn"
	_horn.position = Vector3(0.0, -0.58, 0.12)
	_arm_horn.add_child(_horn)
	# Curved horn of oil with a polished bell mouth and gold bands.
	SculptKit.add(_horn, SculptKit.tube([
		Vector3(0.075, 0.01, 0.235), Vector3(0.075, 0.025, 0.3), Vector3(0.075, 0.04, 0.36),
		Vector3(0.075, 0.06, 0.42), Vector3(0.075, 0.075, 0.48), Vector3(0.075, 0.08, 0.53),
	], [0.108, 0.1, 0.082, 0.062, 0.044, 0.026], 14, true, Vector3.UP), horn_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "HornBody")
	SculptKit.add(_horn, SculptKit.tube([Vector3(0.075, 0.06, 0.43), Vector3(0.075, 0.075, 0.485), Vector3(0.075, 0.08, 0.545)], [0.04, 0.026, 0.022], 12, true, Vector3.UP), horn_light, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "HornSpout")
	SculptKit.add(_horn, SculptKit.sculpted_sphere(Vector3(0.115, 0.118, 0.07), 10, 18), horn_mat, Vector3(0.075, 0.005, 0.2), Vector3(-14.0, 0.0, 0.0), Vector3.ONE, "HornBell")
	SculptKit.add(_horn, SculptKit.band(0.075, 0.025, 0.32, 0.099, 0.099, 0.022, 0.014, 16, 2.0), gold, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "HornBandA")
	SculptKit.add(_horn, SculptKit.band(0.075, 0.058, 0.405, 0.07, 0.07, 0.02, 0.012, 16, 2.0), gold, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "HornBandB")
	SculptKit.add(_horn, SculptKit.sculpted_sphere(Vector3(0.118, 0.12, 0.018), 8, 16), leather, Vector3(0.075, 0.003, 0.162), Vector3(-14.0, 0.0, 0.0), Vector3.ONE, "HornMouth")

	# --- Head, hair, beard and headband --------------------------------------
	_head_pivot = Node3D.new()
	_head_pivot.name = "HeadPivot"
	_head_pivot.position = Vector3(0.0, 1.45, 0.012)
	_body.add_child(_head_pivot)
	SculptKit.add(_head_pivot, SculptKit.vertical_loft([
		{"y": -0.06, "rx": 0.076, "rz": 0.078, "cz": 0.005},
		{"y": 0.06, "rx": 0.064, "rz": 0.066, "cz": 0.008},
		{"y": 0.14, "rx": 0.066, "rz": 0.068, "cz": 0.01},
	], 18, false, false), skin, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Neck")
	# Aged face with a strong nose and sunken cheeks.
	var face_deform := func(pos: Vector3, dir: Vector3) -> Vector3:
		var p := pos
		if dir.y < 0.0:
			var t := clampf(-dir.y, 0.0, 1.0)
			p.x *= 1.0 - 0.24 * t * t
			if dir.z > 0.0:
				p.z += 0.016 * t * t * dir.z
		# Cheek hollows.
		for sx in [-1.0, 1.0]:
			var cx := dir.x - float(sx) * 0.62
			var cy := dir.y + 0.22
			var hollow := exp(-(cx * cx + cy * cy) / 0.045) * maxf(dir.z, 0.0)
			p -= dir * 0.008 * hollow
		# Eye sockets.
		for sx in [-1.0, 1.0]:
			var dx: float = dir.x - float(sx) * 0.4
			var dy: float = dir.y - 0.14
			var w: float = exp(-(dx * dx + dy * dy) / 0.02) * maxf(dir.z, 0.0)
			p -= dir * 0.011 * w
		if dir.z < -0.2:
			p.z *= 0.94
		return p
	SculptKit.add(_head_pivot, SculptKit.sculpted_sphere(Vector3(0.106, 0.135, 0.118), 18, 32, face_deform), skin, Vector3(0.0, 0.165, 0.006), Vector3.ZERO, Vector3.ONE, "Skull")
	for side in [-1.0, 1.0]:
		var sd: float = float(side)
		SculptKit.add(_head_pivot, SculptKit.sculpted_sphere(Vector3(0.02, 0.038, 0.027), 10, 16), skin, Vector3(sd * 0.104, 0.158, 0.006), Vector3(0.0, sd * -14.0, sd * -8.0), Vector3.ONE, "Ear")
	# Aquiline nose.
	SculptKit.add(_head_pivot, SculptKit.tube([Vector3(0.0, 0.195, 0.116), Vector3(0.0, 0.162, 0.135), Vector3(0.0, 0.132, 0.154), Vector3(0.0, 0.118, 0.162)], [0.01, 0.012, 0.015, 0.018], 10, true, Vector3.UP), skin, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "NoseBridge")
	SculptKit.add(_head_pivot, SculptKit.sculpted_sphere(Vector3(0.019, 0.018, 0.02), 9, 16), skin, Vector3(0.0, 0.113, 0.166), Vector3.ZERO, Vector3.ONE, "NoseTip")
	for side in [-1.0, 1.0]:
		var sd: float = float(side)
		SculptKit.add(_head_pivot, SculptKit.sculpted_sphere(Vector3(0.011, 0.01, 0.011), 7, 12), skin, Vector3(sd * 0.014, 0.108, 0.155), Vector3.ZERO, Vector3.ONE, "Nostril")
	# Eyes, lids and bushy white brows.
	for side in [-1.0, 1.0]:
		var sd: float = float(side)
		var ex := sd * 0.042
		var ey := 0.158
		SculptKit.add(_head_pivot, SculptKit.sculpted_sphere(Vector3(0.0195, 0.0118, 0.0092), 9, 16), eye_white, Vector3(ex, ey, 0.108), Vector3(0.0, sd * 7.0, 0.0), Vector3.ONE, "EyeWhite")
		SculptKit.add(_head_pivot, SculptKit.sculpted_sphere(Vector3(0.0098, 0.0102, 0.0045), 9, 16), eye, Vector3(ex + sd * 0.001, ey - 0.001, 0.115), Vector3.ZERO, Vector3.ONE, "Iris")
		SculptKit.add(_head_pivot, SculptKit.sculpted_sphere(Vector3(0.0024, 0.0026, 0.0016), 5, 8), catchlight, Vector3(ex + sd * 0.001 - 0.003, ey + 0.0035, 0.1205), Vector3.ZERO, Vector3.ONE, "Glint")
		var lid := [Vector3(ex - 0.021, ey + 0.001, 0.111), Vector3(ex - 0.012, ey + 0.0095, 0.116), Vector3(ex, ey + 0.0115, 0.118), Vector3(ex + 0.012, ey + 0.0095, 0.116), Vector3(ex + 0.021, ey + 0.001, 0.111)]
		SculptKit.add(_head_pivot, SculptKit.tube(lid, [0.003, 0.0044, 0.0052, 0.0044, 0.003], 7, true, Vector3.UP), skin, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Lid")
		var low := [Vector3(ex - 0.017, ey - 0.009, 0.112), Vector3(ex, ey - 0.012, 0.116), Vector3(ex + 0.017, ey - 0.009, 0.112)]
		SculptKit.add(_head_pivot, SculptKit.tube(low, [0.002, 0.003, 0.002], 6, true, Vector3.UP), skin_shade, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "LowLid")
		# Bushy white eyebrows.
		var brow := [Vector3(sd * 0.012, 0.179, 0.117), Vector3(sd * 0.034, 0.189, 0.124), Vector3(sd * 0.06, 0.188, 0.114), Vector3(sd * 0.082, 0.178, 0.095)]
		SculptKit.add(_head_pivot, SculptKit.tube(brow, [0.008, 0.012, 0.011, 0.004], 8, true, Vector3.UP), hair, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Brow")
		# Crow's feet and forehead lines.
		SculptKit.add(_head_pivot, SculptKit.tube([Vector3(sd * 0.074, 0.164, 0.108), Vector3(sd * 0.096, 0.16, 0.09), Vector3(sd * 0.102, 0.152, 0.074)], 0.0022, 6, true, Vector3.UP), skin_shade, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "CrowFoot")
	SculptKit.add(_head_pivot, SculptKit.tube([Vector3(-0.045, 0.222, 0.109), Vector3(0.0, 0.227, 0.123), Vector3(0.045, 0.222, 0.109)], 0.0024, 6, true, Vector3.UP), skin_shade, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "ForeheadLine")
	# Mustache sweeping out over the beard.
	for side in [-1.0, 1.0]:
		var sd: float = float(side)
		var stache := [Vector3(sd * 0.008, 0.09, 0.152), Vector3(sd * 0.035, 0.086, 0.15), Vector3(sd * 0.066, 0.07, 0.132), Vector3(sd * 0.088, 0.042, 0.108)]
		SculptKit.add(_head_pivot, SculptKit.tube(stache, [0.012, 0.017, 0.016, 0.007], 8, true, Vector3.UP), hair, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Mustache")
	# Full white beard: mass plus long flowing locks.
	SculptKit.add(_head_pivot, SculptKit.sculpted_sphere(Vector3(0.108, 0.11, 0.084), 12, 24), hair, Vector3(0.0, 0.04, 0.065), Vector3.ZERO, Vector3.ONE, "BeardMass")
	var beard_locks := [
		[[Vector3(0.0, 0.05, 0.148), Vector3(0.0, -0.02, 0.176), Vector3(0.012, -0.1, 0.168), Vector3(0.0, -0.19, 0.15), Vector3(0.005, -0.27, 0.158)], [0.042, 0.04, 0.036, 0.028, 0.008]],
		[[Vector3(-0.045, 0.055, 0.132), Vector3(-0.058, -0.01, 0.164), Vector3(-0.048, -0.09, 0.16), Vector3(-0.06, -0.17, 0.14), Vector3(-0.05, -0.235, 0.146)], [0.036, 0.036, 0.032, 0.024, 0.007]],
		[[Vector3(0.045, 0.055, 0.132), Vector3(0.058, -0.01, 0.164), Vector3(0.048, -0.09, 0.16), Vector3(0.06, -0.17, 0.14), Vector3(0.05, -0.235, 0.146)], [0.036, 0.036, 0.032, 0.024, 0.007]],
		[[Vector3(-0.088, 0.075, 0.1), Vector3(-0.104, 0.01, 0.13), Vector3(-0.095, -0.06, 0.128), Vector3(-0.1, -0.125, 0.11), Vector3(-0.092, -0.17, 0.115)], [0.032, 0.034, 0.03, 0.022, 0.006]],
		[[Vector3(0.088, 0.075, 0.1), Vector3(0.104, 0.01, 0.13), Vector3(0.095, -0.06, 0.128), Vector3(0.1, -0.125, 0.11), Vector3(0.092, -0.17, 0.115)], [0.032, 0.034, 0.03, 0.022, 0.006]],
		[[Vector3(-0.06, 0.035, 0.085), Vector3(-0.08, -0.04, 0.115), Vector3(-0.068, -0.12, 0.105), Vector3(-0.075, -0.195, 0.095)], [0.034, 0.034, 0.026, 0.007]],
		[[Vector3(0.06, 0.035, 0.085), Vector3(0.08, -0.04, 0.115), Vector3(0.068, -0.12, 0.105), Vector3(0.075, -0.195, 0.095)], [0.034, 0.034, 0.026, 0.007]],
	]
	for i in beard_locks.size():
		var lock: Array = beard_locks[i]
		SculptKit.add(_head_pivot, SculptKit.tube(lock[0], lock[1], 9, true, Vector3.UP), hair if i % 2 == 0 else hair_shade, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "BeardLock%d" % i)

	# Long white hair over the shoulders.
	var cap_deform := func(pos: Vector3, dir: Vector3) -> Vector3:
		var p := pos
		var face_zone := smoothstep(-0.18, 0.25, dir.z) * (1.0 - smoothstep(0.05, 0.38, dir.y))
		var sc := lerpf(1.0, 0.58, face_zone)
		if dir.z < 0.0 and dir.y < 0.0:
			p.y += 0.05 * (-dir.y) * (-dir.z)
		return Vector3(p.x * sc, p.y * sc, p.z * sc)
	SculptKit.add(_head_pivot, SculptKit.sculpted_sphere(Vector3(0.117, 0.13, 0.12), 14, 28, cap_deform), hair, Vector3(0.0, 0.19, -0.018), Vector3.ZERO, Vector3.ONE, "HairCap")
	var hair_locks := [
		[[Vector3(-0.09, 0.21, 0.035), Vector3(-0.118, 0.16, 0.02), Vector3(-0.128, 0.09, 0.005), Vector3(-0.118, 0.02, 0.0), Vector3(-0.102, -0.05, 0.01)], [0.034, 0.038, 0.034, 0.028, 0.01]],
		[[Vector3(0.09, 0.21, 0.035), Vector3(0.118, 0.16, 0.02), Vector3(0.128, 0.09, 0.005), Vector3(0.118, 0.02, 0.0), Vector3(0.102, -0.05, 0.01)], [0.034, 0.038, 0.034, 0.028, 0.01]],
		[[Vector3(-0.05, 0.23, -0.06), Vector3(-0.075, 0.17, -0.085), Vector3(-0.08, 0.09, -0.085), Vector3(-0.07, 0.01, -0.08), Vector3(-0.06, -0.06, -0.065)], [0.04, 0.044, 0.04, 0.032, 0.012]],
		[[Vector3(0.04, 0.23, -0.065), Vector3(0.06, 0.17, -0.09), Vector3(0.065, 0.09, -0.09), Vector3(0.055, 0.01, -0.082), Vector3(0.048, -0.06, -0.065)], [0.04, 0.044, 0.04, 0.032, 0.012]],
		[[Vector3(0.0, 0.24, -0.075), Vector3(0.0, 0.18, -0.105), Vector3(0.0, 0.1, -0.105), Vector3(0.0, 0.02, -0.095), Vector3(0.0, -0.05, -0.078)], [0.044, 0.048, 0.042, 0.034, 0.012]],
		[[Vector3(-0.03, 0.275, 0.0), Vector3(-0.06, 0.265, 0.03), Vector3(-0.09, 0.235, 0.035), Vector3(-0.108, 0.195, 0.02)], [0.032, 0.036, 0.03, 0.01]],
		[[Vector3(0.03, 0.275, 0.0), Vector3(0.06, 0.265, 0.03), Vector3(0.09, 0.235, 0.035), Vector3(0.108, 0.195, 0.02)], [0.032, 0.036, 0.03, 0.01]],
	]
	for i in hair_locks.size():
		var lock: Array = hair_locks[i]
		SculptKit.add(_head_pivot, SculptKit.tube(lock[0], lock[1], 9, true, Vector3.UP), hair if i % 2 == 0 else hair_shade, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "HairLock%d" % i)
	# Indigo headband with a gold clasp.
	SculptKit.add(_head_pivot, SculptKit.band(0.0, 0.248, -0.002, 0.113, 0.124, 0.022, 0.011, 24, 2.1), mantle, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Headband")
	SculptKit.add(_head_pivot, SculptKit.sculpted_sphere(Vector3(0.026, 0.024, 0.012), 8, 14), gold, Vector3(0.0, 0.248, 0.124), Vector3.ZERO, Vector3.ONE, "HeadbandClasp")
	SculptKit.add(_head_pivot, SculptKit.sculpted_sphere(Vector3(0.012, 0.012, 0.008), 6, 10), mantle_dark, Vector3(0.0, 0.248, 0.134), Vector3.ZERO, Vector3.ONE, "HeadbandGem")

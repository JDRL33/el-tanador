extends Node3D

## David, the shepherd of Bethlehem. A fully sculpted procedural model: shaped
## head with expressive eyes, layered hair locks, headband, folded linen tunic,
## open shepherd mantle, leather bracers and sandal-boots. Faces +Z. Animation
## covers idle, run, aim/charge, throw, dodge, calling the flock and kneeling.

const HIP_HEIGHT := 0.93

var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _sling_stone: MeshInstance3D
var _shin_l: Node3D
var _shin_r: Node3D
var _fore_l: Node3D
var _fore_r: Node3D

var _elapsed := 0.0
var _walk_phase := 0.0
var _speed_ratio := 0.0
var _aiming := false
var _charge := 0.0
var _kneeling := false
var _throw_t := 0.0
var _dodge_t := 0.0
var _call_t := 0.0


func _ready() -> void:
	_build()


func set_motion(speed_ratio: float) -> void:
	_speed_ratio = maxf(speed_ratio, 0.0)


func set_aiming(aiming: bool, charge: float = 0.0) -> void:
	_aiming = aiming
	_charge = clampf(charge, 0.0, 1.0)


func trigger_throw() -> void:
	_throw_t = 0.28


func trigger_dodge() -> void:
	_dodge_t = 0.3


func trigger_call() -> void:
	_call_t = 0.9


func set_kneeling(value: bool) -> void:
	_kneeling = value


func set_pouch_stone_visible(visible_stone: bool) -> void:
	if _sling_stone != null:
		_sling_stone.visible = visible_stone


# --- Animation --------------------------------------------------------------

func _process(delta: float) -> void:
	if _hips == null:
		return
	_elapsed += delta
	var leg_l := 0.0
	var leg_r := 0.0
	var knee_l := 0.08
	var knee_r := 0.08
	var arm_lx := 0.0
	var arm_rx := 0.0
	var arm_lz := 0.1
	var arm_rz := -0.1
	var elbow_l := -0.26
	var elbow_r := -0.26
	var torso_x := sin(_elapsed * 1.5) * 0.014
	var torso_y := 0.0
	var head_x := 0.0
	var head_y := 0.0
	var hips_y := HIP_HEIGHT + sin(_elapsed * 1.5) * 0.005

	if _kneeling:
		hips_y = 0.52
		leg_l = -1.22
		knee_l = 1.36
		leg_r = 0.24
		knee_r = 1.72
		torso_x = 0.32
		head_x = 0.24
		arm_lx = -0.72
		arm_rx = -0.82
		arm_lz = -0.12
		arm_rz = 0.16
		elbow_l = -1.15
		elbow_r = -1.32
		_torso.rotation.z = lerpf(_torso.rotation.z, 0.0, 1.0 - exp(-10.0 * delta))
	elif _aiming:
		var c := _charge
		hips_y -= 0.055
		leg_l = -0.2
		knee_l = 0.28
		leg_r = 0.28
		knee_r = 0.34
		torso_x = 0.07
		torso_y = -0.36 - c * 0.14
		arm_rx = -1.32 - c * 0.14
		arm_rz = 0.24 + sin(_elapsed * lerpf(7.0, 18.0, c)) * (0.1 + 0.16 * c)
		elbow_r = -1.05 + sin(_elapsed * lerpf(7.0, 18.0, c) + 0.7) * (0.35 + 0.45 * c)
		arm_lx = -1.34
		arm_lz = 0.26
		elbow_l = -0.24
		head_x = -0.03
		head_y = 0.28
	elif _speed_ratio > 0.05:
		var ratio := clampf(_speed_ratio, 0.0, 1.25)
		_walk_phase += delta * (7.4 + 4.6 * ratio)
		var swing := sin(_walk_phase) * 0.76 * ratio
		leg_l = swing
		leg_r = -swing
		knee_l = 0.1 + maxf(0.0, 0.5 - 0.5 * sin(_walk_phase + 1.05)) * 1.05 * ratio
		knee_r = 0.1 + maxf(0.0, 0.5 - 0.5 * sin(_walk_phase + 1.05 + PI)) * 1.05 * ratio
		arm_lx = -swing * 0.72
		arm_rx = swing * 0.72
		elbow_l = -(0.34 + 0.74 * ratio) - 0.24 * maxf(0.0, swing)
		elbow_r = -(0.34 + 0.74 * ratio) - 0.24 * maxf(0.0, -swing)
		hips_y += absf(sin(_walk_phase)) * 0.045 * ratio
		torso_x = 0.13 * ratio
		torso_y = sin(_walk_phase) * 0.095 * ratio
		head_x = -0.08 * ratio
		head_y = -torso_y * 0.6

	if _throw_t > 0.0:
		_throw_t = maxf(0.0, _throw_t - delta)
		var p := 1.0 - _throw_t / 0.28
		var swing := sin(p * PI)
		arm_rx = lerpf(-1.75, 0.55, p)
		arm_rz = 0.25 - 0.4 * swing
		elbow_r = lerpf(-1.4, -0.18, p)
		torso_y = lerpf(-0.42, 0.36, p)
		torso_x += 0.12 * swing
		arm_lx = -0.55
		arm_lz = 0.3
		elbow_l = -0.5

	if _dodge_t > 0.0:
		_dodge_t = maxf(0.0, _dodge_t - delta)
		var p := 1.0 - _dodge_t / 0.3
		var s := sin(p * PI)
		hips_y -= 0.3 * s
		torso_x += 0.72 * s
		torso_y += 0.26 * s
		arm_lx = -0.85 * s
		arm_rx = -0.85 * s
		elbow_l = -1.25 * s
		elbow_r = -1.25 * s
		leg_l += 0.55 * s
		leg_r -= 0.42 * s
		knee_l += 0.85 * s
		knee_r += 0.65 * s

	if _call_t > 0.0:
		_call_t = maxf(0.0, _call_t - delta)
		var p := 1.0 - _call_t / 0.9
		var lift := sin(clampf(p * 1.3, 0.0, 1.0) * PI)
		arm_lx = lerpf(arm_lx, -2.35, lift)
		arm_lz = lerpf(arm_lz, 0.42, lift)
		elbow_l = lerpf(elbow_l, -1.2, lift)
		head_x -= 0.09 * lift
		head_y += 0.12 * lift
		torso_y += 0.1 * lift
		hips_y += 0.025 * lift

	var k := 1.0 - exp(-14.0 * delta)
	_hips.position.y = lerpf(_hips.position.y, hips_y, k)
	_leg_l.rotation.x = lerp_angle(_leg_l.rotation.x, leg_l, k)
	_leg_r.rotation.x = lerp_angle(_leg_r.rotation.x, leg_r, k)
	_shin_l.rotation.x = lerp_angle(_shin_l.rotation.x, knee_l, k)
	_shin_r.rotation.x = lerp_angle(_shin_r.rotation.x, knee_r, k)
	_arm_l.rotation.x = lerp_angle(_arm_l.rotation.x, arm_lx, k)
	_arm_r.rotation.x = lerp_angle(_arm_r.rotation.x, arm_rx, k)
	_arm_l.rotation.z = lerp_angle(_arm_l.rotation.z, arm_lz, k)
	_arm_r.rotation.z = lerp_angle(_arm_r.rotation.z, arm_rz, k)
	_fore_l.rotation.x = lerp_angle(_fore_l.rotation.x, elbow_l, k)
	_fore_r.rotation.x = lerp_angle(_fore_r.rotation.x, elbow_r, k)
	_torso.rotation.x = lerp_angle(_torso.rotation.x, torso_x, k)
	_torso.rotation.y = lerp_angle(_torso.rotation.y, torso_y, k)
	_head.rotation.x = lerp_angle(_head.rotation.x, head_x, k)
	_head.rotation.y = lerp_angle(_head.rotation.y, head_y, k)


# --- Materials --------------------------------------------------------------

func _make_materials() -> Dictionary:
	return {
		"skin": BlockoutKit.toon(Color("c98b5e"), {
			"shadow_tint": Color(0.45, 0.26, 0.3), "rim_color": Color(1.0, 0.78, 0.55),
			"rim_strength": 0.26, "specular_strength": 0.1, "shininess": 18.0,
			"cool_rim_strength": 0.18, "ambient_boost": 0.05, "outline": 0.0055,
		}),
		"skin_shade": BlockoutKit.toon(Color("b07a56"), {
			"shadow_tint": Color(0.42, 0.25, 0.3), "rim_strength": 0.22, "specular_strength": 0.08,
		}),
		"lip": BlockoutKit.toon(Color("9a574b"), {
			"shadow_tint": Color(0.4, 0.2, 0.25), "rim_strength": 0.18, "specular_strength": 0.12,
		}),
		"mouth": BlockoutKit.toon(Color("55292a"), {"rim_strength": 0.08, "specular_strength": 0.05}),
		"eye_white": BlockoutKit.toon(Color("f3ede1"), {
			"shadow_tint": Color(0.62, 0.6, 0.72), "rim_strength": 0.05, "specular_strength": 0.35,
			"shininess": 46.0, "emission_color": Color("f3ede1"), "emission_strength": 0.07,
		}),
		"iris": BlockoutKit.toon(Color("623c22"), {
			"shadow_tint": Color(0.28, 0.16, 0.14), "rim_strength": 0.2, "specular_strength": 0.5, "shininess": 48.0,
		}),
		"pupil": BlockoutKit.toon(Color("120b0a"), {"rim_strength": 0.04, "specular_strength": 0.45, "shininess": 60.0}),
		"catchlight": BlockoutKit.toon(Color("fff6e8"), {
			"rim_strength": 0.0, "specular_strength": 0.0, "emission_color": Color("fff6e8"), "emission_strength": 1.6,
		}),
		"hair": BlockoutKit.toon(Color("2b1a16"), {
			"shadow_tint": Color(0.13, 0.08, 0.13), "rim_color": Color(1.0, 0.68, 0.4),
			"rim_strength": 0.4, "specular_strength": 0.24, "shininess": 22.0, "sheen": 0.2,
			"cool_rim_strength": 0.2, "outline": 0.0065,
		}),
		"hair_hi": BlockoutKit.toon(Color("3f261d"), {
			"shadow_tint": Color(0.16, 0.1, 0.14), "rim_color": Color(1.0, 0.72, 0.44),
			"rim_strength": 0.42, "specular_strength": 0.26, "shininess": 22.0, "sheen": 0.24,
		}),
		"linen": BlockoutKit.toon(Color("e8d6b2"), {
			"cloth": true, "shadow_tint": Color(0.45, 0.43, 0.61), "rim_color": Color(1.0, 0.88, 0.68),
			"rim_strength": 0.28, "specular_strength": 0.05, "sheen": 0.05, "ambient_boost": 0.1,
			"pattern_strength": 0.06, "pattern_scale": 30.0, "pattern_color": Color("c2a981"),
			"outline": 0.007,
		}),
		"linen_plain": BlockoutKit.toon(Color("e8d6b2"), {
			"cloth": true, "shadow_tint": Color(0.45, 0.43, 0.61), "rim_color": Color(1.0, 0.88, 0.68),
			"rim_strength": 0.26, "specular_strength": 0.05, "sheen": 0.05, "ambient_boost": 0.1,
			"outline": 0.007,
		}),
		"linen_shade": BlockoutKit.toon(Color("bfa781"), {
			"cloth": true, "shadow_tint": Color(0.38, 0.36, 0.53), "rim_color": Color(1.0, 0.85, 0.64),
			"rim_strength": 0.25, "specular_strength": 0.04, "ambient_boost": 0.08, "outline": 0.0065,
		}),
		"olive": BlockoutKit.toon(Color("4d6039"), {
			"cloth": true, "shadow_tint": Color(0.14, 0.2, 0.31), "rim_color": Color(0.96, 0.86, 0.56),
			"rim_strength": 0.32, "specular_strength": 0.05, "sheen": 0.05, "ambient_boost": 0.1,
			"pattern_strength": 0.1, "pattern_scale": 15.0, "pattern_color": Color("364527"),
			"outline": 0.009,
		}),
		"olive_dark": BlockoutKit.toon(Color("3b4b2e"), {
			"cloth": true, "shadow_tint": Color(0.11, 0.16, 0.27), "rim_color": Color(0.94, 0.84, 0.54),
			"rim_strength": 0.3, "specular_strength": 0.04, "ambient_boost": 0.08,
			"pattern_strength": 0.1, "pattern_scale": 18.0, "pattern_color": Color("2b3722"),
		}),
		"terracotta": BlockoutKit.toon(Color("ad4f28"), {
			"cloth": true, "shadow_tint": Color(0.35, 0.16, 0.23), "rim_color": Color(1.0, 0.74, 0.46),
			"rim_strength": 0.3, "specular_strength": 0.06, "sheen": 0.04,
			"pattern_strength": 0.1, "pattern_scale": 22.0, "pattern_color": Color("8a3c20"),
		}),
		"leather": BlockoutKit.toon(Color("6d4327"), {
			"shadow_tint": Color(0.22, 0.14, 0.22), "rim_color": Color(1.0, 0.72, 0.44),
			"rim_strength": 0.3, "specular_strength": 0.2, "shininess": 18.0, "outline": 0.006,
		}),
		"leather_dark": BlockoutKit.toon(Color("3c261a"), {
			"shadow_tint": Color(0.14, 0.1, 0.18), "rim_color": Color(1.0, 0.68, 0.4),
			"rim_strength": 0.28, "specular_strength": 0.18, "shininess": 18.0, "outline": 0.005,
		}),
		"gold": BlockoutKit.toon(Color("d9a84e"), {
			"shadow_tint": Color(0.42, 0.26, 0.2), "rim_color": Color(1.0, 0.9, 0.65),
			"rim_strength": 0.5, "specular_strength": 0.66, "shininess": 30.0, "metallic_tint": 0.4,
		}),
		"stone": BlockoutKit.toon(Color("ebe1cd"), {
			"shadow_tint": Color(0.55, 0.5, 0.62), "rim_color": Color(1.0, 0.92, 0.78),
			"rim_strength": 0.42, "specular_strength": 0.2, "shininess": 22.0,
		}),
		"rope": BlockoutKit.toon(Color("c9ad7c"), {
			"shadow_tint": Color(0.42, 0.36, 0.46), "rim_strength": 0.32, "specular_strength": 0.06,
		}),
	}


# --- Build ------------------------------------------------------------------

func _build() -> void:
	var m := _make_materials()

	_hips = Node3D.new()
	_hips.name = "Hips"
	_hips.position = Vector3(0.0, HIP_HEIGHT, 0.0)
	add_child(_hips)
	_build_hips(m)

	_leg_l = Node3D.new()
	_leg_l.name = "LegLeft"
	_leg_l.position = Vector3(-0.105, 0.0, 0.0)
	_hips.add_child(_leg_l)
	_build_leg(_leg_l, m, -1.0)

	_leg_r = Node3D.new()
	_leg_r.name = "LegRight"
	_leg_r.position = Vector3(0.105, 0.0, 0.0)
	_hips.add_child(_leg_r)
	_build_leg(_leg_r, m, 1.0)

	_torso = Node3D.new()
	_torso.name = "Torso"
	_torso.position = Vector3(0.0, 0.03, 0.0)
	_hips.add_child(_torso)
	_build_torso(m)

	_arm_l = Node3D.new()
	_arm_l.name = "ArmLeft"
	_arm_l.position = Vector3(-0.226, 0.432, 0.0)
	_torso.add_child(_arm_l)
	_build_arm(_arm_l, m, -1.0)

	_arm_r = Node3D.new()
	_arm_r.name = "ArmRight"
	_arm_r.position = Vector3(0.226, 0.432, 0.0)
	_torso.add_child(_arm_r)
	_build_arm(_arm_r, m, 1.0)
	_build_sling(_fore_r, m)

	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, 0.555, 0.015)
	_torso.add_child(_head)
	_build_head(_head, m)


func _build_hips(m: Dictionary) -> void:
	# Tunic skirt with draped folds and embroidered hem.
	var skirt_sections := [
		{"y": -0.3, "rx": 0.244, "rz": 0.196, "fold": 0.04, "folds": 9, "phase": -0.55, "n": 2.05},
		{"y": -0.22, "rx": 0.226, "rz": 0.182, "fold": 0.03, "folds": 9, "phase": -0.38, "n": 2.1},
		{"y": -0.11, "rx": 0.198, "rz": 0.16, "fold": 0.02, "folds": 9, "phase": -0.2, "n": 2.15},
		{"y": -0.02, "rx": 0.174, "rz": 0.14, "fold": 0.014, "folds": 9, "phase": -0.1, "n": 2.2},
		{"y": 0.06, "rx": 0.16, "rz": 0.123, "fold": 0.01, "folds": 9, "phase": 0.0, "n": 2.2},
	]
	SculptKit.add(_hips, SculptKit.vertical_loft(skirt_sections, 28, false, true), m["linen"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "TunicSkirt")
	# Embroidered hem line + darker inner under-tunic layer.
	var hem := [
		{"y": -0.32, "rx": 0.246, "rz": 0.198, "fold": 0.04, "folds": 9, "phase": -0.55, "n": 2.05},
		{"y": -0.282, "rx": 0.242, "rz": 0.195, "fold": 0.04, "folds": 9, "phase": -0.53, "n": 2.05},
	]
	SculptKit.add(_hips, SculptKit.vertical_loft(hem, 28, false, false), m["olive_dark"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "TunicHem")
	var under := [
		{"y": -0.36, "rx": 0.218, "rz": 0.174, "fold": 0.03, "folds": 7, "phase": -0.8},
		{"y": -0.18, "rx": 0.194, "rz": 0.156, "fold": 0.02, "folds": 7, "phase": -0.5},
	]
	SculptKit.add(_hips, SculptKit.vertical_loft(under, 24, false, true), m["linen_shade"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "UnderTunic")


func _build_leg(leg: Node3D, m: Dictionary, side: float) -> void:
	# Baggy linen trousers (thigh).
	var trousers := [
		{"y": -0.48, "rx": 0.068, "rz": 0.074, "cz": 0.004, "fold": 0.025, "folds": 5, "phase": 0.2},
		{"y": -0.36, "rx": 0.082, "rz": 0.088, "cz": 0.002, "fold": 0.028, "folds": 5, "phase": 0.55},
		{"y": -0.22, "rx": 0.095, "rz": 0.1, "cz": 0.0, "fold": 0.02, "folds": 5, "phase": 0.9},
		{"y": -0.06, "rx": 0.102, "rz": 0.108, "cz": 0.0, "fold": 0.012, "folds": 5, "phase": 1.2},
		{"y": 0.06, "rx": 0.098, "rz": 0.104, "cz": 0.0, "fold": 0.0},
	]
	SculptKit.add(leg, SculptKit.vertical_loft(trousers, 22, false, true), m["linen_shade"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Trousers")
	# Knee tie and articulated knee joint.
	SculptKit.add(leg, SculptKit.band(0.0, -0.455, 0.006, 0.069, 0.074, 0.018, 0.007, 22, 2.1), m["terracotta"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "KneeTie")
	SculptKit.add(leg, SculptKit.sculpted_sphere(Vector3(0.064, 0.068, 0.07), 10, 16), m["linen_shade"], Vector3(0.0, -0.48, 0.004), Vector3.ZERO, Vector3.ONE, "KneeJoint")
	# Shin pivot at the knee: calf boot, wraps, foot.
	var shin := Node3D.new()
	shin.name = "Shin"
	shin.position = Vector3(0.0, -0.48, 0.0)
	leg.add_child(shin)
	if side < 0.0:
		_shin_l = shin
	else:
		_shin_r = shin
	# Leather calf boot with folded cuff (shifted +0.48 into shin space).
	var calf := [
		{"y": -0.365, "rx": 0.056, "rz": 0.062, "cz": -0.006, "n": 2.2},
		{"y": -0.26, "rx": 0.063, "rz": 0.072, "cz": -0.014, "n": 2.2},
		{"y": -0.14, "rx": 0.073, "rz": 0.084, "cz": -0.018, "n": 2.2},
		{"y": -0.055, "rx": 0.076, "rz": 0.083, "cz": -0.012, "n": 2.2},
		{"y": -0.01, "rx": 0.08, "rz": 0.084, "cz": -0.004, "n": 2.2},
	]
	SculptKit.add(shin, SculptKit.vertical_loft(calf, 22, true, true), m["leather"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "CalfBoot")
	SculptKit.add(shin, SculptKit.band(0.0, -0.023, -0.004, 0.084, 0.089, 0.02, 0.009, 22, 2.15), m["leather_dark"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "BootCuff")
	# Straps with brass buckles and a linen shin wrap.
	for i in 2:
		var sy := -0.095 - float(i) * 0.11
		var srx := 0.08 - float(i) * 0.008
		SculptKit.add(shin, SculptKit.band(0.0, sy, -0.008 - float(i) * 0.003, srx, srx + 0.008, 0.013, 0.006, 22, 2.15), m["leather_dark"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "BootStrap%d" % i)
		SculptKit.add(shin, SculptKit.sculpted_sphere(Vector3(0.011, 0.014, 0.007), 6, 10), m["gold"], Vector3(side * (srx + 0.004), sy, 0.026), Vector3.ZERO, Vector3.ONE, "BootBuckle%d" % i)
	SculptKit.add(shin, SculptKit.band(0.0, -0.18, -0.012, 0.069, 0.079, 0.018, 0.005, 22, 2.15), m["linen_plain"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "ShinWrap")
	# Front lace cord.
	SculptKit.add(shin, SculptKit.tube([Vector3(0.0, -0.05, 0.074), Vector3(0.006, -0.12, 0.066), Vector3(-0.004, -0.2, 0.062), Vector3(0.004, -0.28, 0.055)], 0.006, 6, true, Vector3.UP), m["rope"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "BootLace")
	# Ankle strap and buckle.
	SculptKit.add(shin, SculptKit.band(0.0, -0.35, 0.0, 0.063, 0.071, 0.014, 0.006, 22, 2.2), m["leather_dark"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "AnkleStrap")
	SculptKit.add(shin, SculptKit.sculpted_sphere(Vector3(0.011, 0.014, 0.006), 6, 10), m["gold"], Vector3(side * 0.063, -0.35, 0.04), Vector3.ZERO, Vector3.ONE, "Buckle")
	# Foot + rounded sole.
	var flat_foot := func(p: Vector3, _d: Vector3) -> Vector3:
		if p.y < -0.024:
			p.y = -0.024 + (p.y + 0.024) * 0.16
		return p
	SculptKit.add(shin, SculptKit.sculpted_sphere(Vector3(0.055, 0.046, 0.115), 11, 18, flat_foot), m["leather_dark"], Vector3(0.0, -0.398, 0.062), Vector3.ZERO, Vector3.ONE, "FootUpper")
	SculptKit.add(shin, SculptKit.sculpted_sphere(Vector3(0.057, 0.034, 0.052), 9, 16), m["leather"], Vector3(0.0, -0.408, 0.148), Vector3.ZERO, Vector3.ONE, "ToeCap")
	var sole_path := [Vector3(0.0, -0.434, -0.062), Vector3(0.0, -0.434, 0.02), Vector3(0.0, -0.434, 0.11), Vector3(0.0, -0.432, 0.2)]
	SculptKit.add(shin, SculptKit.tube(sole_path, [Vector2(0.017, 0.055), Vector2(0.017, 0.061), Vector2(0.017, 0.06), Vector2(0.014, 0.05)], 14, true, Vector3.UP), m["leather_dark"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Sole")
	# Instep straps.
	for i in 2:
		var z0 := 0.075 + float(i) * 0.055
		var strap := [Vector3(-0.054, -0.378 + float(i) * 0.006, z0 - 0.02), Vector3(0.0, -0.362 + float(i) * 0.006, z0 + 0.006), Vector3(0.054, -0.378 + float(i) * 0.006, z0 - 0.02)]
		SculptKit.add(shin, SculptKit.tube(strap, [Vector2(0.006, 0.012), Vector2(0.006, 0.012), Vector2(0.006, 0.012)], 8, true, Vector3.UP), m["leather"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "InstepStrap%d" % i)


func _build_torso(m: Dictionary) -> void:
	# Sculpted chest.
	var chest := [
		{"y": -0.06, "rx": 0.158, "rz": 0.118, "n": 2.2},
		{"y": 0.04, "rx": 0.166, "rz": 0.124, "n": 2.25},
		{"y": 0.14, "rx": 0.188, "rz": 0.136, "n": 2.35, "fold": 0.012, "folds": 6, "phase": 0.3},
		{"y": 0.25, "rx": 0.214, "rz": 0.143, "n": 2.4},
		{"y": 0.34, "rx": 0.232, "rz": 0.138, "n": 2.45},
		{"y": 0.41, "rx": 0.222, "rz": 0.124, "n": 2.4},
		{"y": 0.455, "rx": 0.152, "rz": 0.102, "n": 2.2},
		{"y": 0.49, "rx": 0.088, "rz": 0.08, "n": 2.0},
	]
	SculptKit.add(_torso, SculptKit.vertical_loft(chest, 30, true, true), m["linen"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "TunicChest")

	# V-neck opening with crossed lacing.
	SculptKit.add(_torso, SculptKit.tube([Vector3(-0.062, 0.478, 0.056), Vector3(-0.036, 0.44, 0.108), Vector3(0.0, 0.385, 0.132)], [0.011, 0.012, 0.01], 8, true, Vector3.UP), m["terracotta"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "CollarLeft")
	SculptKit.add(_torso, SculptKit.tube([Vector3(0.062, 0.478, 0.056), Vector3(0.036, 0.44, 0.108), Vector3(0.0, 0.385, 0.132)], [0.011, 0.012, 0.01], 8, true, Vector3.UP), m["terracotta"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "CollarRight")
	for i in 2:
		var ly := 0.455 - float(i) * 0.028
		var lx := 0.026 - float(i) * 0.008
		var lz := 0.098 + float(i) * 0.014
		SculptKit.add(_torso, SculptKit.tube([Vector3(-lx, ly, lz), Vector3(lx, ly - 0.008, lz + 0.004)], [0.0035, 0.0035], 6, true, Vector3.UP), m["rope"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Lace%d" % i)

	# Open shepherd mantle draped over both shoulders with deep folds.
	var arc0 := deg_to_rad(46.0)
	var arc1 := deg_to_rad(314.0)
	var cols := 29
	var rows := 12
	var cape_rings: Array = []
	for i in rows:
		var t := float(i) / float(rows - 1)
		var ring: Array = []
		var y_base := lerpf(0.015, 0.43, t) + smoothstep(0.8, 1.0, t) * 0.062
		var rx: float
		var rz: float
		if t < 0.82:
			rx = lerpf(0.322, 0.302, smoothstep(0.0, 0.82, t))
			rz = lerpf(0.236, 0.208, smoothstep(0.0, 0.82, t))
		else:
			var k := smoothstep(0.0, 1.0, (t - 0.82) / 0.18)
			rx = lerpf(0.302, 0.126, k)
			rz = lerpf(0.208, 0.104, k)
		var cz := lerpf(-0.042, 0.0, t)
		var fold_amp := lerpf(0.072, 0.0, pow(t, 1.25))
		var phase := lerpf(-0.75, 0.2, t)
		for j in cols:
			var theta := lerpf(arc0, arc1, float(j) / float(cols - 1))
			var fold := 1.0 + fold_amp * sin(7.0 * theta + phase)
			var backness := pow(maxf(sin(theta * 0.5), 0.0), 1.4)
			var drop := 0.072 * (1.0 - t) * (1.0 - t) * backness
			var sway := sin(theta * 2.0) * 0.016 * (1.0 - t)
			ring.append(Vector3(sin(theta) * rx * fold + sway, y_base - drop, cz + cos(theta) * rz * fold))
		cape_rings.append(ring)
	SculptKit.add(_torso, SculptKit.rings_mesh(cape_rings, null, null, false), m["olive"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "ShepherdMantle")
	# Rolled collar along the mantle top edge.
	var collar_pts: Array = []
	for p in cape_rings[rows - 1]:
		collar_pts.append(p)
	SculptKit.add(_torso, SculptKit.tube(collar_pts, 0.027, 9, true, Vector3.UP), m["olive_dark"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "MantleCollar")
	# Gold embroidered hem along the bottom edge.
	var hem_pts: Array = []
	for p in cape_rings[0]:
		var pp: Vector3 = p
		var outward := Vector3(pp.x, 0.0, pp.z + 0.04).normalized()
		hem_pts.append(pp + outward * 0.004 + Vector3(0.0, 0.004, 0.0))
	SculptKit.add(_torso, SculptKit.tube(hem_pts, 0.009, 8, true, Vector3.UP), m["gold"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "MantleTrim")
	# Rolled front lapels framing the tunic.
	for side in [-1.0, 1.0]:
		var lapel := [
			Vector3(side * 0.066, 0.494, 0.058),
			Vector3(side * 0.1, 0.464, 0.096),
			Vector3(side * 0.126, 0.415, 0.12),
			Vector3(side * 0.146, 0.35, 0.131),
			Vector3(side * 0.156, 0.285, 0.127),
		]
		SculptKit.add(_torso, SculptKit.tube(lapel, [0.018, 0.026, 0.03, 0.03, 0.022], 10, true, Vector3.UP), m["olive"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Lapel%s" % ("L" if side < 0.0 else "R"))
	# Bronze clasp with a leather tie at the collarbone.
	SculptKit.add(_torso, SculptKit.sculpted_sphere(Vector3(0.026, 0.026, 0.012), 8, 16), m["gold"], Vector3(0.098, 0.427, 0.128), Vector3.ZERO, Vector3.ONE, "Clasp")
	SculptKit.add(_torso, SculptKit.sculpted_sphere(Vector3(0.009, 0.009, 0.006), 6, 10), m["terracotta"], Vector3(0.098, 0.427, 0.139), Vector3.ZERO, Vector3.ONE, "ClaspGem")
	SculptKit.add(_torso, SculptKit.tube([Vector3(0.073, 0.427, 0.137), Vector3(-0.02, 0.405, 0.143), Vector3(-0.085, 0.392, 0.136)], [0.0045, 0.0045, 0.004], 6, true, Vector3.UP), m["leather_dark"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "ClaspTie")

	# Wide leather war belt with bronze buckle, pouch and rope coil.
	SculptKit.add(_torso, SculptKit.vertical_loft([
		{"y": 0.05, "rx": 0.165, "rz": 0.124, "n": 2.25},
		{"y": 0.08, "rx": 0.168, "rz": 0.127, "n": 2.25},
	], 26, true, true), m["leather"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Belt")
	SculptKit.add(_torso, SculptKit.vertical_loft([
		{"y": 0.054, "rx": 0.174, "rz": 0.132, "n": 2.25},
		{"y": 0.064, "rx": 0.174, "rz": 0.132, "n": 2.25},
	], 26, true, true), m["leather_dark"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "BeltStripe")
	SculptKit.add(_torso, SculptKit.sculpted_sphere(Vector3(0.048, 0.044, 0.014), 8, 18), m["gold"], Vector3(0.0, 0.062, 0.128), Vector3.ZERO, Vector3.ONE, "BucklePlate")
	SculptKit.add(_torso, SculptKit.sculpted_sphere(Vector3(0.025, 0.024, 0.008), 8, 14), m["leather_dark"], Vector3(0.0, 0.062, 0.139), Vector3.ZERO, Vector3.ONE, "BuckleInset")
	SculptKit.add(_torso, SculptKit.sculpted_sphere(Vector3(0.011, 0.011, 0.007), 6, 10), m["gold"], Vector3(0.0, 0.062, 0.145), Vector3.ZERO, Vector3.ONE, "BuckleGem")
	# Diagonal strap across the chest with a small buckle.
	var baldric := [
		Vector3(-0.125, 0.452, 0.072),
		Vector3(-0.085, 0.37, 0.128),
		Vector3(-0.016, 0.262, 0.15),
		Vector3(0.062, 0.155, 0.145),
		Vector3(0.13, 0.07, 0.115),
		Vector3(0.16, 0.035, 0.075),
	]
	SculptKit.add(_torso, SculptKit.tube(baldric, [Vector2(0.008, 0.022), Vector2(0.008, 0.026), Vector2(0.008, 0.026), Vector2(0.008, 0.026), Vector2(0.008, 0.024), Vector2(0.008, 0.02)], 10, true, Vector3(0.0, 0.2, 1.0)), m["leather_dark"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Baldric")
	SculptKit.add(_torso, SculptKit.sculpted_sphere(Vector3(0.022, 0.026, 0.01), 7, 12), m["gold"], Vector3(0.025, 0.225, 0.153), Vector3(0.0, 12.0, 0.0), Vector3.ONE, "BaldricBuckle")
	# Belt pouch on his right hip (screen left when seen from the front).
	var pouch := SculptKit.vertical_loft([
		{"y": -0.12, "rx": 0.048, "rz": 0.03, "n": 3.0},
		{"y": -0.085, "rx": 0.054, "rz": 0.038, "n": 3.1},
		{"y": -0.035, "rx": 0.056, "rz": 0.042, "n": 3.1},
		{"y": 0.01, "rx": 0.052, "rz": 0.038, "n": 3.0},
	], 18, true, true)
	SculptKit.add(_torso, pouch, m["leather"], Vector3(-0.158, -0.05, 0.068), Vector3(0.0, -26.0, 0.0), Vector3.ONE, "Pouch")
	SculptKit.add(_torso, SculptKit.sculpted_sphere(Vector3(0.05, 0.026, 0.041), 8, 16), m["leather_dark"], Vector3(-0.158, -0.038, 0.074), Vector3(0.0, -26.0, 0.0), Vector3.ONE, "PouchFlap")
	SculptKit.add(_torso, SculptKit.sculpted_sphere(Vector3(0.012, 0.012, 0.007), 6, 10), m["gold"], Vector3(-0.15, -0.05, 0.128), Vector3.ZERO, Vector3.ONE, "PouchStud")
	for i in 3:
		SculptKit.add(_torso, SculptKit.sculpted_sphere(Vector3(0.024, 0.02, 0.022), 6, 10), m["stone"], Vector3(-0.13 - float(i) * 0.022, 0.086, 0.082 - float(i) * 0.012), Vector3.ZERO, Vector3.ONE, "PouchStone%d" % i)
	# Coiled sling rope on the opposite hip.
	var coil := SculptKit.tube([Vector3(0.0, 0.045, 0.0), Vector3(0.055, 0.03, 0.012), Vector3(0.062, -0.03, 0.008), Vector3(0.0, -0.07, 0.0), Vector3(-0.056, -0.03, 0.006), Vector3(-0.05, 0.03, 0.01), Vector3(0.0, 0.045, 0.0)], 0.011, 8, true, Vector3.UP)
	SculptKit.add(_torso, coil, m["rope"], Vector3(0.172, 0.0, 0.06), Vector3(0.0, 64.0, 0.0), Vector3.ONE, "RopeCoil")
	SculptKit.add(_torso, SculptKit.tube([Vector3(0.0, 0.04, 0.0), Vector3(0.04, 0.02, 0.012), Vector3(0.045, -0.04, 0.008), Vector3(0.0, -0.065, 0.0), Vector3(-0.045, -0.035, 0.008), Vector3(-0.04, 0.02, 0.012)], 0.009, 8, true, Vector3.UP), m["rope"], Vector3(0.19, -0.012, 0.058), Vector3(0.0, 64.0, 0.0), Vector3.ONE, "RopeCoilSmall")

	# Neck.
	SculptKit.add(_torso, SculptKit.vertical_loft([
		{"y": 0.43, "rx": 0.068, "rz": 0.068, "cz": 0.005},
		{"y": 0.5, "rx": 0.058, "rz": 0.06, "cz": 0.008},
		{"y": 0.58, "rx": 0.06, "rz": 0.062, "cz": 0.01},
	], 18, false, false), m["skin"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Neck")


func _build_arm(arm: Node3D, m: Dictionary, _side: float) -> void:
	# Rounded shoulder tucked under the mantle.
	SculptKit.add(arm, SculptKit.sculpted_sphere(Vector3(0.07, 0.066, 0.078), 12, 20), m["linen"], Vector3(0.0, -0.03, 0.0), Vector3.ZERO, Vector3.ONE, "Shoulder")
	# Puffed sleeve gathered into the terracotta cuff.
	var sleeve := [
		{"y": -0.25, "rx": 0.067, "rz": 0.071, "fold": 0.03, "folds": 5},
		{"y": -0.19, "rx": 0.076, "rz": 0.081, "fold": 0.04, "folds": 5, "phase": 0.4},
		{"y": -0.1, "rx": 0.078, "rz": 0.083, "fold": 0.03, "folds": 5, "phase": 0.8},
		{"y": -0.02, "rx": 0.074, "rz": 0.08},
	]
	SculptKit.add(arm, SculptKit.vertical_loft(sleeve, 20, true, true), m["linen"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Sleeve")
	SculptKit.add(arm, SculptKit.band(0.0, -0.243, 0.0, 0.071, 0.076, 0.019, 0.008, 20, 2.1), m["terracotta"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SleeveCuff")
	# Articulated forearm pivot at the elbow.
	SculptKit.add(arm, SculptKit.sculpted_sphere(Vector3(0.062, 0.062, 0.064), 9, 16), m["linen_shade"], Vector3(0.0, -0.246, 0.0), Vector3.ZERO, Vector3.ONE, "ElbowJoint")
	var fore := Node3D.new()
	fore.name = "Forearm"
	fore.position = Vector3(0.0, -0.245, 0.0)
	arm.add_child(fore)
	if _side < 0.0:
		_fore_l = fore
	else:
		_fore_r = fore
	# Forearm skin (shifted +0.245 into forearm space).
	SculptKit.add(fore, SculptKit.vertical_loft([
		{"y": -0.215, "rx": 0.043, "rz": 0.046},
		{"y": -0.135, "rx": 0.052, "rz": 0.056},
		{"y": -0.055, "rx": 0.062, "rz": 0.066},
		{"y": 0.0, "rx": 0.066, "rz": 0.07},
	], 18, true, true), m["skin"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Forearm")
	# Tooled leather bracer.
	var bracer := [
		{"y": -0.175, "rx": 0.05, "rz": 0.054, "n": 2.1, "fold": 0.03, "folds": 4},
		{"y": -0.105, "rx": 0.058, "rz": 0.062, "n": 2.1},
		{"y": -0.04, "rx": 0.068, "rz": 0.072, "n": 2.1},
		{"y": -0.017, "rx": 0.072, "rz": 0.076, "n": 2.1},
	]
	SculptKit.add(fore, SculptKit.vertical_loft(bracer, 20, true, true), m["leather"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Bracer")
	for i in 2:
		var by := -0.155 + float(i) * 0.085
		var brx := 0.057 + float(i) * 0.008
		SculptKit.add(fore, SculptKit.band(0.0, by, 0.0, brx, brx + 0.004, 0.011, 0.007, 20, 2.1), m["leather_dark"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "BracerStrap%d" % i)
		SculptKit.add(fore, SculptKit.sculpted_sphere(Vector3(0.011, 0.011, 0.006), 6, 10), m["gold"], Vector3(0.062 * _side, by, 0.0), Vector3.ZERO, Vector3.ONE, "BracerStud%d" % i)
	SculptKit.add(fore, SculptKit.band(0.0, -0.175, 0.0, 0.052, 0.056, 0.011, 0.007, 20, 2.1), m["leather_dark"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "BracerCuff")
	# Hand: palm, four fingers and thumb.
	SculptKit.add(fore, SculptKit.sculpted_sphere(Vector3(0.045, 0.06, 0.032), 10, 18), m["skin"], Vector3(0.0, -0.245, 0.012), Vector3.ZERO, Vector3.ONE, "Palm")
	for i in 4:
		var fx := -0.032 + float(i) * 0.021
		var fl := 0.07 - absf(float(i) - 1.2) * 0.008
		var fpath := [
			Vector3(fx, -0.287, 0.014),
			Vector3(fx * 1.05, -0.287 - fl * 0.55, 0.026),
			Vector3(fx * 1.02, -0.287 - fl, 0.042),
		]
		SculptKit.add(fore, SculptKit.tube(fpath, [0.0135, 0.013, 0.01], 8, true, Vector3.UP), m["skin"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Finger%d" % i)
	var thumb_x := -_side
	var tpath := [
		Vector3(thumb_x * 0.036, -0.233, 0.022),
		Vector3(thumb_x * 0.06, -0.263, 0.042),
		Vector3(thumb_x * 0.063, -0.293, 0.058),
	]
	SculptKit.add(fore, SculptKit.tube(tpath, [0.017, 0.015, 0.012], 8, true, Vector3.UP), m["skin"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Thumb")


func _build_sling(fore: Node3D, m: Dictionary) -> void:
	# Sling pouch and stone resting in the right hand (forearm space).
	SculptKit.add(fore, SculptKit.sculpted_sphere(Vector3(0.044, 0.036, 0.03), 8, 14), m["leather_dark"], Vector3(0.0, -0.311, 0.036), Vector3.ZERO, Vector3.ONE, "SlingPouch")
	_sling_stone = SculptKit.add(fore, SculptKit.sculpted_sphere(Vector3(0.036, 0.034, 0.034), 7, 12), m["stone"], Vector3(0.0, -0.325, 0.046), Vector3.ZERO, Vector3.ONE, "SlingStone")
	# Two sling cords looping from the wrist to the pouch.
	var cord_a := [Vector3(-0.038, -0.185, 0.028), Vector3(-0.062, -0.225, 0.042), Vector3(-0.06, -0.285, 0.05), Vector3(-0.03, -0.32, 0.048)]
	var cord_b := [Vector3(0.038, -0.185, 0.028), Vector3(0.064, -0.225, 0.042), Vector3(0.06, -0.285, 0.05), Vector3(0.03, -0.32, 0.048)]
	SculptKit.add(fore, SculptKit.tube(cord_a, 0.005, 6, true, Vector3.UP), m["rope"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SlingCordA")
	SculptKit.add(fore, SculptKit.tube(cord_b, 0.005, 6, true, Vector3.UP), m["rope"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SlingCordB")


func _build_head(head: Node3D, m: Dictionary) -> void:
	# Shaped head: tapered jaw, chin, brow ridge and eye sockets.
	var face_deform := func(pos: Vector3, dir: Vector3) -> Vector3:
		var p := pos
		# Taper jaw and shape a stronger chin.
		if dir.y < 0.0:
			var t := clampf(-dir.y, 0.0, 1.0)
			p.x *= 1.0 - 0.25 * t * t
			if dir.z > 0.0:
				p.z += 0.02 * t * t * dir.z
				p.y -= 0.004 * t * t
		# Cheekbones.
		var cheek := exp(-pow((dir.x - 0.62) / 0.22, 2.0)) + exp(-pow((dir.x + 0.62) / 0.22, 2.0))
		cheek *= exp(-pow((dir.y + 0.08) / 0.25, 2.0)) * maxf(dir.z, 0.0)
		p += dir * 0.007 * cheek
		# Eye socket hollows.
		for sx in [-1.0, 1.0]:
			var dx: float = dir.x - float(sx) * 0.4
			var dy: float = dir.y - 0.12
			var w: float = exp(-(dx * dx + dy * dy) / 0.022) * maxf(dir.z, 0.0)
			p -= dir * 0.011 * w
		# Brow ridge.
		var brow := exp(-pow((dir.y - 0.34) / 0.14, 2.0)) * exp(-pow(dir.x / 0.55, 2.0)) * maxf(dir.z, 0.0)
		p += dir * 0.007 * brow
		# Flatten the back of the skull.
		if dir.z < -0.2:
			p.z *= 0.94
		return p
	SculptKit.add(head, SculptKit.sculpted_sphere(Vector3(0.106, 0.138, 0.118), 18, 32, face_deform), m["skin"], Vector3(0.0, 0.098, 0.002), Vector3.ZERO, Vector3.ONE, "Skull")
	# Chin.
	SculptKit.add(head, SculptKit.sculpted_sphere(Vector3(0.03, 0.024, 0.025), 9, 16), m["skin"], Vector3(0.0, 0.012, 0.085), Vector3.ZERO, Vector3.ONE, "Chin")
	# Ears.
	for sx in [-1.0, 1.0]:
		SculptKit.add(head, SculptKit.sculpted_sphere(Vector3(0.021, 0.04, 0.028), 10, 16), m["skin"], Vector3(sx * 0.104, 0.09, 0.004), Vector3(0.0, sx * -14.0, sx * -8.0), Vector3.ONE, "Ear%s" % ("L" if sx < 0.0 else "R"))
		SculptKit.add(head, SculptKit.sculpted_sphere(Vector3(0.009, 0.026, 0.016), 7, 12), m["skin_shade"], Vector3(sx * 0.112, 0.09, 0.012), Vector3(0.0, sx * -14.0, sx * -8.0), Vector3.ONE, "EarInner%s" % ("L" if sx < 0.0 else "R"))
	# Nose: straight bridge, compact tip and nostril wings.
	SculptKit.add(head, SculptKit.tube([Vector3(0.0, 0.122, 0.101), Vector3(0.0, 0.1, 0.114), Vector3(0.0, 0.076, 0.127)], [0.01, 0.0115, 0.015], 10, true, Vector3.UP), m["skin"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "NoseBridge")
	SculptKit.add(head, SculptKit.sculpted_sphere(Vector3(0.0165, 0.015, 0.0165), 9, 16), m["skin"], Vector3(0.0, 0.068, 0.133), Vector3.ZERO, Vector3.ONE, "NoseTip")
	for sx in [-1.0, 1.0]:
		SculptKit.add(head, SculptKit.sculpted_sphere(Vector3(0.0105, 0.009, 0.0105), 7, 12), m["skin"], Vector3(sx * 0.0135, 0.061, 0.123), Vector3.ZERO, Vector3.ONE, "Nostril")
	# Eyes: almond whites, warm brown irises, pupils, catchlights and hooded lids.
	for sx in [-1.0, 1.0]:
		var ex: float = float(sx) * 0.041
		var ey: float = 0.097
		SculptKit.add(head, SculptKit.sculpted_sphere(Vector3(0.0205, 0.0122, 0.0095), 9, 16), m["eye_white"], Vector3(ex, ey, 0.0975), Vector3(0.0, float(sx) * 7.0, 0.0), Vector3.ONE, "EyeWhite%s" % ("L" if sx < 0.0 else "R"))
		SculptKit.add(head, SculptKit.sculpted_sphere(Vector3(0.0102, 0.0106, 0.0045), 9, 16), m["iris"], Vector3(ex + float(sx) * 0.001, ey - 0.0008, 0.1045), Vector3.ZERO, Vector3.ONE, "Iris%s" % ("L" if sx < 0.0 else "R"))
		SculptKit.add(head, SculptKit.sculpted_sphere(Vector3(0.005, 0.0058, 0.003), 7, 12), m["pupil"], Vector3(ex + float(sx) * 0.001, ey - 0.0008, 0.1073), Vector3.ZERO, Vector3.ONE, "Pupil%s" % ("L" if sx < 0.0 else "R"))
		SculptKit.add(head, SculptKit.sculpted_sphere(Vector3(0.0025, 0.0026, 0.0016), 5, 8), m["catchlight"], Vector3(ex + float(sx) * 0.001 - 0.0032, ey + 0.0038, 0.1097), Vector3.ZERO, Vector3.ONE, "Glint%s" % ("L" if sx < 0.0 else "R"))
		# Upper eyelid arc.
		var lid := [
			Vector3(ex - 0.022, ey + 0.001, 0.1),
			Vector3(ex - 0.013, ey + 0.010, 0.1055),
			Vector3(ex, ey + 0.0125, 0.1075),
			Vector3(ex + 0.013, ey + 0.010, 0.1055),
			Vector3(ex + 0.022, ey + 0.001, 0.1),
		]
		SculptKit.add(head, SculptKit.tube(lid, [0.003, 0.0048, 0.0056, 0.0048, 0.003], 7, true, Vector3.UP), m["skin"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Lid%s" % ("L" if sx < 0.0 else "R"))
		# Lower lid hint.
		var low := [
			Vector3(ex - 0.019, ey - 0.0095, 0.1005),
			Vector3(ex, ey - 0.0125, 0.1045),
			Vector3(ex + 0.019, ey - 0.0095, 0.1005),
		]
		SculptKit.add(head, SculptKit.tube(low, [0.002, 0.003, 0.002], 6, true, Vector3.UP), m["skin_shade"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "LowLid%s" % ("L" if sx < 0.0 else "R"))
		# Determined eyebrows.
		var brow_path := [
			Vector3(float(sx) * 0.013, 0.1215, 0.107),
			Vector3(float(sx) * 0.036, 0.1275, 0.112),
			Vector3(float(sx) * 0.06, 0.1275, 0.103),
			Vector3(float(sx) * 0.078, 0.121, 0.088),
		]
		SculptKit.add(head, SculptKit.tube(brow_path, [0.0065, 0.009, 0.008, 0.0035], 8, true, Vector3.UP), m["hair"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Brow%s" % ("L" if sx < 0.0 else "R"))
	# Mouth: calm, subtle half-smile.
	var upper_lip := [Vector3(-0.021, 0.0415, 0.099), Vector3(-0.01, 0.0445, 0.1065), Vector3(0.0, 0.0425, 0.109), Vector3(0.01, 0.0445, 0.1065), Vector3(0.021, 0.0415, 0.099)]
	SculptKit.add(head, SculptKit.tube(upper_lip, [0.0022, 0.0036, 0.004, 0.0036, 0.0022], 8, true, Vector3.UP), m["lip"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "UpperLip")
	var lower_lip := [Vector3(-0.018, 0.036, 0.1), Vector3(0.0, 0.0345, 0.107), Vector3(0.018, 0.036, 0.1)]
	SculptKit.add(head, SculptKit.tube(lower_lip, [0.0025, 0.0044, 0.0025], 8, true, Vector3.UP), m["lip"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "LowerLip")
	var mouth_line := [Vector3(-0.022, 0.0395, 0.0995), Vector3(-0.01, 0.0405, 0.1065), Vector3(0.0, 0.0398, 0.1095), Vector3(0.01, 0.0405, 0.1065), Vector3(0.022, 0.0395, 0.0995)]
	SculptKit.add(head, SculptKit.tube(mouth_line, [0.0016, 0.002, 0.0022, 0.002, 0.0016], 7, true, Vector3.UP), m["mouth"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "MouthLine")

	# Hair cap that recedes behind the face.
	var cap_deform := func(pos: Vector3, dir: Vector3) -> Vector3:
		var p := pos
		var face_zone := smoothstep(0.0, 0.45, dir.z) * (1.0 - smoothstep(0.12, 0.38, dir.y))
		var scale := lerpf(1.0, 0.76, face_zone)
		# Longer at the nape.
		if dir.z < 0.0 and dir.y < 0.0:
			p.y += 0.035 * (-dir.y) * (-dir.z)
		return Vector3(p.x * scale, p.y * scale, p.z * scale)
	SculptKit.add(head, SculptKit.sculpted_sphere(Vector3(0.118, 0.132, 0.121), 14, 28, cap_deform), m["hair"], Vector3(0.0, 0.126, -0.014), Vector3.ZERO, Vector3.ONE, "HairCap")

	# Wavy sculpted locks: fringe, crown and flowing side/back locks.
	var locks := [
		# [points], radii, material key
		[[Vector3(-0.045, 0.205, 0.068), Vector3(-0.082, 0.185, 0.09), Vector3(-0.108, 0.148, 0.068), Vector3(-0.112, 0.115, 0.036)], [0.03, 0.034, 0.026, 0.009], "hair"],
		[[Vector3(-0.02, 0.218, 0.074), Vector3(-0.036, 0.196, 0.108), Vector3(-0.058, 0.166, 0.114), Vector3(-0.076, 0.145, 0.098)], [0.032, 0.036, 0.028, 0.009], "hair_hi"],
		[[Vector3(0.012, 0.222, 0.076), Vector3(0.03, 0.2, 0.11), Vector3(0.052, 0.17, 0.114), Vector3(0.068, 0.15, 0.1)], [0.032, 0.036, 0.028, 0.009], "hair"],
		[[Vector3(0.04, 0.212, 0.068), Vector3(0.082, 0.19, 0.088), Vector3(0.106, 0.15, 0.07), Vector3(0.112, 0.118, 0.04)], [0.03, 0.034, 0.026, 0.009], "hair_hi"],
		[[Vector3(0.0, 0.238, 0.03), Vector3(0.024, 0.244, 0.068), Vector3(0.05, 0.23, 0.086), Vector3(0.082, 0.205, 0.072)], [0.034, 0.04, 0.036, 0.014], "hair_hi"],
		[[Vector3(-0.03, 0.238, 0.035), Vector3(-0.062, 0.232, 0.064), Vector3(-0.09, 0.21, 0.068), Vector3(-0.112, 0.185, 0.04)], [0.034, 0.038, 0.032, 0.012], "hair"],
		[[Vector3(-0.09, 0.17, -0.01), Vector3(-0.112, 0.13, -0.03), Vector3(-0.118, 0.07, -0.045), Vector3(-0.098, 0.02, -0.06)], [0.034, 0.038, 0.03, 0.011], "hair"],
		[[Vector3(0.09, 0.17, -0.01), Vector3(0.112, 0.13, -0.03), Vector3(0.118, 0.07, -0.045), Vector3(0.098, 0.02, -0.06)], [0.034, 0.038, 0.03, 0.011], "hair"],
		[[Vector3(-0.05, 0.19, -0.06), Vector3(-0.06, 0.14, -0.095), Vector3(-0.055, 0.08, -0.105), Vector3(-0.04, 0.02, -0.095)], [0.04, 0.042, 0.036, 0.014], "hair_hi"],
		[[Vector3(0.035, 0.19, -0.065), Vector3(0.045, 0.14, -0.1), Vector3(0.04, 0.075, -0.108), Vector3(0.03, 0.025, -0.095)], [0.04, 0.044, 0.036, 0.014], "hair"],
		[[Vector3(0.0, 0.21, -0.075), Vector3(0.0, 0.15, -0.118), Vector3(0.0, 0.085, -0.125), Vector3(0.0, 0.035, -0.108)], [0.042, 0.046, 0.038, 0.014], "hair"],
		[[Vector3(-0.03, 0.22, -0.03), Vector3(-0.04, 0.24, 0.0), Vector3(-0.06, 0.235, 0.03), Vector3(-0.085, 0.215, 0.045)], [0.036, 0.04, 0.034, 0.012], "hair"],
		[[Vector3(0.035, 0.22, -0.03), Vector3(0.05, 0.24, 0.0), Vector3(0.07, 0.23, 0.03), Vector3(0.09, 0.208, 0.042)], [0.036, 0.04, 0.034, 0.012], "hair"],
	]
	for i in locks.size():
		var lock: Array = locks[i]
		SculptKit.add(head, SculptKit.tube(lock[0], lock[1], 9, true, Vector3.UP), m[String(lock[2])], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "HairLock%d" % i)

	# Terracotta headband with knot and trailing tails.
	SculptKit.add(head, SculptKit.band(0.0, 0.168, -0.004, 0.113, 0.122, 0.019, 0.009, 28, 2.1), m["terracotta"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Headband")
	SculptKit.add(head, SculptKit.band(0.0, 0.168, -0.004, 0.115, 0.124, 0.006, 0.006, 28, 2.1), m["gold"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "HeadbandTrim")
	SculptKit.add(head, SculptKit.sculpted_sphere(Vector3(0.024, 0.022, 0.022), 7, 12), m["terracotta"], Vector3(-0.08, 0.17, -0.088), Vector3.ZERO, Vector3.ONE, "HeadbandKnot")
	var tail_a := [Vector3(-0.084, 0.165, -0.096), Vector3(-0.105, 0.11, -0.108), Vector3(-0.112, 0.045, -0.104), Vector3(-0.1, -0.005, -0.09)]
	var tail_b := [Vector3(-0.07, 0.16, -0.1), Vector3(-0.058, 0.11, -0.118), Vector3(-0.05, 0.06, -0.118), Vector3(-0.056, 0.018, -0.105)]
	SculptKit.add(head, SculptKit.tube(tail_a, [Vector2(0.006, 0.02), Vector2(0.006, 0.024), Vector2(0.005, 0.022), Vector2(0.004, 0.012)], 8, true, Vector3(0.0, 0.0, 1.0)), m["terracotta"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "HeadbandTailA")
	SculptKit.add(head, SculptKit.tube(tail_b, [Vector2(0.006, 0.018), Vector2(0.006, 0.022), Vector2(0.005, 0.02), Vector2(0.004, 0.01)], 8, true, Vector3(0.0, 0.0, 1.0)), m["terracotta"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "HeadbandTailB")

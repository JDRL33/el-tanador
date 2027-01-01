extends Node3D

## Stylized third-person David built from layered primitives with a painted
## toon shader. Faces +Z. Procedural animation covers idle, run, aim/charge,
## throw, dodge, call and kneeling for the anointing cinematic.

const HIP_HEIGHT := 0.93

var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _sling_stone: MeshInstance3D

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


func _process(delta: float) -> void:
	if _hips == null:
		return
	_elapsed += delta
	var leg_l := 0.0
	var leg_r := 0.0
	var arm_lx := 0.0
	var arm_rx := 0.0
	var arm_lz := 0.08
	var arm_rz := -0.08
	var torso_x := sin(_elapsed * 1.5) * 0.012
	var torso_y := 0.0
	var head_x := 0.0
	var head_y := 0.0
	var hips_y := HIP_HEIGHT + sin(_elapsed * 1.5) * 0.004

	if _kneeling:
		hips_y = 0.6
		leg_l = 1.12
		leg_r = -1.02
		torso_x = 0.34
		head_x = 0.3
		arm_lx = -0.95
		arm_rx = -0.95
		arm_lz = -0.18
		arm_rz = 0.2
		_torso.rotation.z = lerpf(_torso.rotation.z, 0.0, 1.0 - exp(-10.0 * delta))
	elif _aiming:
		var c := _charge
		hips_y -= 0.035
		leg_l = 0.14
		leg_r = -0.2
		torso_x = 0.07
		torso_y = -0.34 - c * 0.14
		arm_rx = -1.5 - c * 0.18
		arm_rz = 0.22 + sin(_elapsed * lerpf(7.0, 18.0, c)) * (0.12 + 0.2 * c)
		arm_lx = -1.15
		arm_lz = 0.58
		head_x = -0.03
		head_y = 0.26
	elif _speed_ratio > 0.05:
		_walk_phase += delta * (8.0 + 4.0 * _speed_ratio)
		var swing := sin(_walk_phase) * 0.78 * clampf(_speed_ratio, 0.0, 1.3)
		leg_l = swing
		leg_r = -swing
		arm_lx = -swing * 0.62
		arm_rx = swing * 0.62
		hips_y += absf(sin(_walk_phase)) * 0.035 * clampf(_speed_ratio, 0.0, 1.2)
		torso_x = 0.1 * _speed_ratio
		torso_y = sin(_walk_phase) * 0.07 * _speed_ratio
		head_x = -0.04 * _speed_ratio
		head_y = -torso_y * 0.5

	if _throw_t > 0.0:
		_throw_t = maxf(0.0, _throw_t - delta)
		var p := 1.0 - _throw_t / 0.28
		var swing := sin(p * PI)
		arm_rx = lerpf(-1.75, 0.45, p)
		arm_rz = 0.25 - 0.4 * swing
		torso_y = lerpf(-0.42, 0.34, p)
		torso_x += 0.12 * swing
		arm_lx = -0.5
		arm_lz = 0.3

	if _dodge_t > 0.0:
		_dodge_t = maxf(0.0, _dodge_t - delta)
		var p := 1.0 - _dodge_t / 0.3
		var s := sin(p * PI)
		hips_y -= 0.2 * s
		torso_x += 0.65 * s
		torso_y += 0.28 * s
		arm_lx = -0.9 * s
		arm_rx = -0.9 * s
		leg_l += 0.6 * s
		leg_r -= 0.45 * s

	if _call_t > 0.0:
		_call_t = maxf(0.0, _call_t - delta)
		var p := 1.0 - _call_t / 0.9
		var lift := sin(clampf(p * 1.3, 0.0, 1.0) * PI)
		arm_lx = lerpf(arm_lx, -2.25, lift)
		arm_lz = lerpf(arm_lz, 0.25, lift)
		head_x -= 0.1 * lift
		torso_y += 0.12 * lift

	var k := 1.0 - exp(-14.0 * delta)
	_hips.position.y = lerpf(_hips.position.y, hips_y, k)
	_leg_l.rotation.x = lerp_angle(_leg_l.rotation.x, leg_l, k)
	_leg_r.rotation.x = lerp_angle(_leg_r.rotation.x, leg_r, k)
	_arm_l.rotation.x = lerp_angle(_arm_l.rotation.x, arm_lx, k)
	_arm_r.rotation.x = lerp_angle(_arm_r.rotation.x, arm_rx, k)
	_arm_l.rotation.z = lerp_angle(_arm_l.rotation.z, arm_lz, k)
	_arm_r.rotation.z = lerp_angle(_arm_r.rotation.z, arm_rz, k)
	_torso.rotation.x = lerp_angle(_torso.rotation.x, torso_x, k)
	_torso.rotation.y = lerp_angle(_torso.rotation.y, torso_y, k)
	_head.rotation.x = lerp_angle(_head.rotation.x, head_x, k)
	_head.rotation.y = lerp_angle(_head.rotation.y, head_y, k)


func _build() -> void:
	var skin := BlockoutKit.toon(Color("d9a273"), {
		"shadow_tint": Color(0.56, 0.34, 0.36), "rim_color": Color(1.0, 0.78, 0.55),
		"rim_strength": 0.32, "specular_strength": 0.1,
	})
	var hair := BlockoutKit.toon(Color("2f1c16"), {
		"shadow_tint": Color(0.18, 0.11, 0.18), "rim_color": Color(0.98, 0.68, 0.38),
		"rim_strength": 0.5, "specular_strength": 0.22, "shininess": 18.0,
	})
	var linen := BlockoutKit.toon(Color("e7d7b9"), {
		"shadow_tint": Color(0.5, 0.46, 0.6), "rim_color": Color(1.0, 0.85, 0.62),
		"rim_strength": 0.3, "specular_strength": 0.06,
	})
	var linen_shade := BlockoutKit.toon(Color("cdbb9c"), {
		"shadow_tint": Color(0.44, 0.4, 0.54), "rim_color": Color(1.0, 0.82, 0.6),
		"rim_strength": 0.26, "specular_strength": 0.05,
	})
	var olive := BlockoutKit.toon(Color("69784b"), {
		"shadow_tint": Color(0.2, 0.26, 0.36), "rim_color": Color(0.95, 0.86, 0.55),
		"rim_strength": 0.32, "specular_strength": 0.08,
	})
	var olive_dark := BlockoutKit.toon(Color("4f5e3c"), {
		"shadow_tint": Color(0.16, 0.21, 0.31), "rim_color": Color(0.92, 0.82, 0.52),
		"rim_strength": 0.28, "specular_strength": 0.06,
	})
	var leather := BlockoutKit.toon(Color("744a2a"), {
		"shadow_tint": Color(0.28, 0.19, 0.27), "rim_color": Color(1.0, 0.7, 0.42),
		"rim_strength": 0.36, "specular_strength": 0.25, "shininess": 16.0,
	})
	var leather_dark := BlockoutKit.toon(Color("442c1f"), {
		"shadow_tint": Color(0.2, 0.14, 0.22), "rim_color": Color(1.0, 0.66, 0.38),
		"rim_strength": 0.34, "specular_strength": 0.22, "shininess": 16.0,
	})
	var terracotta := BlockoutKit.toon(Color("b8582d"), {
		"shadow_tint": Color(0.42, 0.21, 0.26), "rim_color": Color(1.0, 0.74, 0.46),
		"rim_strength": 0.34, "specular_strength": 0.12,
	})
	var pants := BlockoutKit.toon(Color("7d6a52"), {
		"shadow_tint": Color(0.34, 0.28, 0.38), "rim_color": Color(1.0, 0.8, 0.55),
		"rim_strength": 0.25, "specular_strength": 0.05,
	})
	var eye := BlockoutKit.toon(Color("1c1212"), {"rim_strength": 0.15, "specular_strength": 0.35, "shininess": 30.0})
	var gold := BlockoutKit.toon(Color("e2b25b"), {
		"shadow_tint": Color(0.48, 0.32, 0.28), "rim_strength": 0.5, "specular_strength": 0.55, "shininess": 28.0, "metallic_tint": 0.35,
	})
	var stone_mat := BlockoutKit.toon(Color("efe3cd"), {
		"shadow_tint": Color(0.55, 0.5, 0.6), "rim_strength": 0.4, "specular_strength": 0.2,
	})

	_hips = Node3D.new()
	_hips.name = "Hips"
	_hips.position = Vector3(0.0, HIP_HEIGHT, 0.0)
	add_child(_hips)

	# Under-tunic skirt and trim
	BlockoutKit.cylinder(_hips, Vector3(0.0, -0.14, 0.0), 0.2, 0.3, 0.34, linen_shade)
	BlockoutKit.torus(_hips, Vector3(0.0, -0.295, 0.0), 0.26, 0.315, terracotta)
	BlockoutKit.box(_hips, Vector3(0.0, -0.2, 0.235), Vector3(0.16, 0.3, 0.035), linen, Vector3(-8.0, 0.0, 0.0))

	# Legs
	_leg_l = Node3D.new()
	_leg_l.name = "LegLeft"
	_leg_l.position = Vector3(-0.112, 0.0, 0.0)
	_hips.add_child(_leg_l)
	_build_leg(_leg_l, pants, leather, leather_dark)

	_leg_r = Node3D.new()
	_leg_r.name = "LegRight"
	_leg_r.position = Vector3(0.112, 0.0, 0.0)
	_hips.add_child(_leg_r)
	_build_leg(_leg_r, pants, leather, leather_dark)

	# Torso
	_torso = Node3D.new()
	_torso.name = "Torso"
	_torso.position = Vector3(0.0, 0.03, 0.0)
	_hips.add_child(_torso)

	BlockoutKit.cylinder(_torso, Vector3(0.0, 0.24, 0.0), 0.205, 0.178, 0.45, linen)
	BlockoutKit.sphere(_torso, Vector3(0.0, 0.35, 0.035), Vector3(0.215, 0.175, 0.135), linen)
	BlockoutKit.cylinder(_torso, Vector3(0.0, 0.035, 0.0), 0.2, 0.2, 0.075, leather_dark)
	BlockoutKit.box(_torso, Vector3(0.0, 0.035, 0.185), Vector3(0.075, 0.075, 0.035), gold)
	BlockoutKit.torus(_torso, Vector3(0.0, 0.035, 0.0), 0.19, 0.215, leather)

	# Diagonal leather strap and hip pouch with spare stones
	BlockoutKit.box(_torso, Vector3(0.0, 0.26, 0.142), Vector3(0.055, 0.52, 0.028), leather_dark, Vector3(0.0, 0.0, -0.62))
	BlockoutKit.box(_torso, Vector3(0.0, 0.26, -0.145), Vector3(0.055, 0.52, 0.028), leather_dark, Vector3(0.0, 0.0, -0.62))
	BlockoutKit.box(_torso, Vector3(-0.185, 0.01, 0.09), Vector3(0.12, 0.155, 0.085), leather, Vector3(0.0, -16.0, 0.0))
	BlockoutKit.box(_torso, Vector3(-0.185, 0.085, 0.095), Vector3(0.13, 0.045, 0.09), leather_dark, Vector3(0.0, -16.0, 0.0))
	BlockoutKit.sphere(_torso, Vector3(-0.2, 0.105, 0.09), Vector3(0.03, 0.035, 0.028), stone_mat)
	BlockoutKit.sphere(_torso, Vector3(-0.165, 0.1, 0.105), Vector3(0.027, 0.03, 0.025), stone_mat)
	BlockoutKit.torus(_torso, Vector3(-0.07, 0.07, 0.17), 0.035, 0.052, gold, Vector3(90.0, 0.0, 0.0))

	# Shepherd mantle / short cloak
	BlockoutKit.sphere(_torso, Vector3(0.0, 0.455, -0.015), Vector3(0.3, 0.11, 0.19), olive)
	BlockoutKit.sphere(_torso, Vector3(-0.215, 0.38, -0.03), Vector3(0.13, 0.16, 0.145), olive)
	BlockoutKit.sphere(_torso, Vector3(0.215, 0.38, -0.03), Vector3(0.13, 0.16, 0.145), olive)
	BlockoutKit.sphere(_torso, Vector3(0.0, 0.52, -0.12), Vector3(0.16, 0.13, 0.12), olive_dark)
	BlockoutKit.box(_torso, Vector3(0.0, 0.13, -0.175), Vector3(0.46, 0.66, 0.045), olive_dark, Vector3(-9.0, 0.0, 0.0))
	BlockoutKit.box(_torso, Vector3(-0.17, 0.15, -0.15), Vector3(0.14, 0.6, 0.04), olive, Vector3(-7.0, 0.0, 5.0))
	BlockoutKit.box(_torso, Vector3(0.17, 0.15, -0.15), Vector3(0.14, 0.6, 0.04), olive, Vector3(-7.0, 0.0, -5.0))
	BlockoutKit.box(_torso, Vector3(0.0, -0.185, -0.235), Vector3(0.48, 0.045, 0.05), gold, Vector3(-9.0, 0.0, 0.0))
	BlockoutKit.torus(_torso, Vector3(0.0, 0.5, 0.0), 0.095, 0.145, terracotta)

	# Arms
	_arm_l = Node3D.new()
	_arm_l.name = "ArmLeft"
	_arm_l.position = Vector3(-0.265, 0.45, 0.0)
	_torso.add_child(_arm_l)
	_build_arm(_arm_l, linen, leather, terracotta, skin)

	_arm_r = Node3D.new()
	_arm_r.name = "ArmRight"
	_arm_r.position = Vector3(0.265, 0.45, 0.0)
	_torso.add_child(_arm_r)
	_build_arm(_arm_r, linen, leather, terracotta, skin)
	_sling_stone = BlockoutKit.sphere(_arm_r, Vector3(0.0, -0.555, 0.035), Vector3(0.05, 0.052, 0.05), stone_mat)
	BlockoutKit.torus(_arm_r, Vector3(0.0, -0.5, 0.02), 0.028, 0.048, leather_dark)

	# Neck and head
	BlockoutKit.cylinder(_torso, Vector3(0.0, 0.49, 0.01), 0.06, 0.07, 0.12, skin)
	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, 0.555, 0.015)
	_torso.add_child(_head)

	BlockoutKit.sphere(_head, Vector3(0.0, 0.09, 0.01), Vector3(0.126, 0.146, 0.13), skin)
	BlockoutKit.sphere(_head, Vector3(0.0, 0.132, -0.028), Vector3(0.139, 0.132, 0.14), hair)
	for i in 3:
		var offset_x := -0.06 + i * 0.06
		BlockoutKit.sphere(_head, Vector3(offset_x, 0.158, 0.082), Vector3(0.036, 0.03, 0.028), hair, Vector3(0.0, 0.0, -offset_x * 1.6))
	BlockoutKit.sphere(_head, Vector3(-0.125, 0.085, 0.0), Vector3(0.03, 0.048, 0.03), skin)
	BlockoutKit.sphere(_head, Vector3(0.125, 0.085, 0.0), Vector3(0.03, 0.048, 0.03), skin)
	BlockoutKit.sphere(_head, Vector3(-0.047, 0.095, 0.126), Vector3(0.017, 0.022, 0.013), eye)
	BlockoutKit.sphere(_head, Vector3(0.047, 0.095, 0.126), Vector3(0.017, 0.022, 0.013), eye)
	BlockoutKit.box(_head, Vector3(-0.05, 0.131, 0.126), Vector3(0.048, 0.013, 0.014), hair, Vector3(0.0, 0.0, -0.14))
	BlockoutKit.box(_head, Vector3(0.05, 0.131, 0.126), Vector3(0.048, 0.013, 0.014), hair, Vector3(0.0, 0.0, 0.14))
	BlockoutKit.sphere(_head, Vector3(0.0, 0.072, 0.146), Vector3(0.023, 0.034, 0.034), skin)
	BlockoutKit.box(_head, Vector3(0.0, 0.025, 0.131), Vector3(0.046, 0.011, 0.012), BlockoutKit.toon(Color("8d4c40"), {"rim_strength": 0.15}))
	BlockoutKit.torus(_head, Vector3(0.0, 0.118, 0.0), 0.128, 0.158, terracotta)
	BlockoutKit.box(_head, Vector3(0.0, 0.11, 0.148), Vector3(0.05, 0.045, 0.025), gold)


func _build_leg(leg: Node3D, pants: Material, leather: Material, leather_dark: Material) -> void:
	BlockoutKit.cylinder(leg, Vector3(0.0, -0.22, 0.0), 0.105, 0.088, 0.44, pants)
	BlockoutKit.sphere(leg, Vector3(0.0, -0.44, 0.02), Vector3(0.092, 0.092, 0.095), pants)
	BlockoutKit.cylinder(leg, Vector3(0.0, -0.63, 0.0), 0.083, 0.064, 0.38, leather)
	BlockoutKit.torus(leg, Vector3(0.0, -0.5, 0.0), 0.075, 0.098, leather_dark)
	BlockoutKit.box(leg, Vector3(0.0, -0.87, 0.06), Vector3(0.115, 0.085, 0.26), leather_dark)
	BlockoutKit.box(leg, Vector3(0.0, -0.915, 0.06), Vector3(0.125, 0.025, 0.275), leather)
	BlockoutKit.box(leg, Vector3(0.0, -0.8, 0.02), Vector3(0.13, 0.035, 0.09), leather)


func _build_arm(arm: Node3D, linen: Material, leather: Material, terracotta: Material, skin: Material) -> void:
	BlockoutKit.sphere(arm, Vector3(0.0, -0.055, 0.0), Vector3(0.095, 0.13, 0.1), linen)
	BlockoutKit.cylinder(arm, Vector3(0.0, -0.17, 0.0), 0.076, 0.066, 0.24, linen)
	BlockoutKit.sphere(arm, Vector3(0.0, -0.285, 0.0), Vector3(0.072, 0.07, 0.072), linen)
	BlockoutKit.cylinder(arm, Vector3(0.0, -0.38, 0.0), 0.071, 0.056, 0.22, leather)
	BlockoutKit.torus(arm, Vector3(0.0, -0.288, 0.0), 0.065, 0.086, terracotta)
	BlockoutKit.torus(arm, Vector3(0.0, -0.445, 0.0), 0.054, 0.07, leather)
	BlockoutKit.sphere(arm, Vector3(0.0, -0.51, 0.0), Vector3(0.065, 0.072, 0.062), skin)

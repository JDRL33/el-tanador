extends Node3D

## Stylized prophet Samuel for the anointing cinematic. Faces +Z.

var _body: Node3D
var _arm_horn: Node3D
var _horn: Node3D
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
	_horn_t = move_toward(_horn_t, 1.0 if _horn_raised else 0.0, delta * 1.4)
	var bob := sin(_elapsed * 1.6) * 0.008
	if _walking:
		_walk_phase += delta * 6.0
		bob = absf(sin(_walk_phase)) * 0.03
	_body.position.y = bob
	_body.rotation.z = sin(_elapsed * 3.0 if _walking else _elapsed * 1.1) * (0.035 if _walking else 0.012)
	_arm_horn.rotation.x = lerpf(-0.25, -1.75, smoothstep(0.0, 1.0, _horn_t))
	_horn.rotation.x = lerpf(0.0, 0.95, smoothstep(0.0, 1.0, _horn_t))
	_horn.position = Vector3(0.0, -0.58, 0.12 + 0.16 * _horn_t)


func _build() -> void:
	var robe := BlockoutKit.toon(Color("d5c3a0"), {
		"shadow_tint": Color(0.44, 0.4, 0.55), "rim_color": Color(1.0, 0.83, 0.58), "rim_strength": 0.32,
	})
	var robe_dark := BlockoutKit.toon(Color("6a5a48"), {
		"shadow_tint": Color(0.26, 0.25, 0.38), "rim_color": Color(1.0, 0.78, 0.5), "rim_strength": 0.32,
	})
	var mantle := BlockoutKit.toon(Color("495f6b"), {
		"shadow_tint": Color(0.16, 0.2, 0.32), "rim_color": Color(0.86, 0.9, 0.95), "rim_strength": 0.32,
	})
	var skin := BlockoutKit.toon(Color("c99770"), {
		"shadow_tint": Color(0.5, 0.32, 0.36), "rim_color": Color(1.0, 0.78, 0.55), "rim_strength": 0.3,
	})
	var hair := BlockoutKit.toon(Color("e9e3d8"), {
		"shadow_tint": Color(0.5, 0.5, 0.62), "rim_color": Color(1.0, 0.92, 0.78), "rim_strength": 0.4,
	})
	var leather := BlockoutKit.toon(Color("5c3a24"), {
		"shadow_tint": Color(0.26, 0.18, 0.26), "rim_color": Color(1.0, 0.7, 0.42), "rim_strength": 0.35,
	})
	var bronze := BlockoutKit.toon(Color("c08b45"), {
		"shadow_tint": Color(0.42, 0.3, 0.28), "rim_strength": 0.5, "specular_strength": 0.5, "shininess": 28.0, "metallic_tint": 0.3,
	})
	var eye := BlockoutKit.toon(Color("1c1212"), {"rim_strength": 0.1, "specular_strength": 0.35})

	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)

	# Sandals and long robe
	BlockoutKit.box(_body, Vector3(-0.11, 0.05, 0.06), Vector3(0.13, 0.09, 0.28), leather)
	BlockoutKit.box(_body, Vector3(0.11, 0.05, 0.06), Vector3(0.13, 0.09, 0.28), leather)
	BlockoutKit.cylinder(_body, Vector3(0.0, 0.7, 0.0), 0.21, 0.36, 1.28, robe)
	BlockoutKit.cylinder(_body, Vector3(0.0, 0.15, 0.0), 0.34, 0.38, 0.12, robe_dark)
	BlockoutKit.torus(_body, Vector3(0.0, 0.99, 0.0), 0.2, 0.25, leather)
	BlockoutKit.sphere(_body, Vector3(0.0, 1.15, 0.02), Vector3(0.24, 0.26, 0.19), robe)
	BlockoutKit.box(_body, Vector3(0.0, 0.95, 0.2), Vector3(0.11, 0.68, 0.035), robe_dark)
	BlockoutKit.torus(_body, Vector3(0.0, 1.38, 0.0), 0.13, 0.21, mantle)
	BlockoutKit.cylinder(_body, Vector3(0.0, 0.92, -0.06), 0.26, 0.33, 0.7, mantle, Vector3(-4.0, 0.0, 0.0))
	BlockoutKit.sphere(_body, Vector3(0.0, 1.32, -0.12), Vector3(0.19, 0.13, 0.14), mantle)

	# Left arm holding a tall staff
	BlockoutKit.sphere(_body, Vector3(-0.26, 1.25, 0.0), Vector3(0.12, 0.15, 0.13), robe)
	BlockoutKit.cylinder(_body, Vector3(-0.32, 1.02, 0.04), 0.085, 0.075, 0.42, robe, Vector3(0.0, 0.0, -0.1))
	BlockoutKit.cylinder(_body, Vector3(-0.36, 0.86, 0.14), 0.07, 0.055, 0.3, robe_dark)
	BlockoutKit.sphere(_body, Vector3(-0.37, 0.72, 0.22), Vector3(0.062, 0.07, 0.06), skin)
	BlockoutKit.cylinder(_body, Vector3(-0.42, 1.0, 0.26), 0.028, 0.036, 1.95, leather, Vector3(0.08, 0.0, 0.06))
	BlockoutKit.torus(_body, Vector3(-0.47, 1.98, 0.16), 0.06, 0.105, leather, Vector3(0.0, 0.0, 75.0))
	BlockoutKit.torus(_body, Vector3(-0.38, 0.22, 0.27), 0.03, 0.05, bronze)

	# Right arm with the horn of oil
	_arm_horn = Node3D.new()
	_arm_horn.name = "HornArm"
	_arm_horn.position = Vector3(0.26, 1.27, 0.0)
	_body.add_child(_arm_horn)
	BlockoutKit.sphere(_arm_horn, Vector3(0.02, -0.02, 0.0), Vector3(0.12, 0.15, 0.13), robe)
	BlockoutKit.cylinder(_arm_horn, Vector3(0.05, -0.25, 0.05), 0.085, 0.075, 0.42, robe, Vector3(-0.1, 0.0, 0.08))
	BlockoutKit.cylinder(_arm_horn, Vector3(0.09, -0.42, 0.14), 0.07, 0.055, 0.3, robe_dark)
	BlockoutKit.sphere(_arm_horn, Vector3(0.1, -0.56, 0.21), Vector3(0.062, 0.07, 0.06), skin)
	_horn = Node3D.new()
	_horn.name = "Horn"
	_horn.position = Vector3(0.0, -0.58, 0.12)
	_arm_horn.add_child(_horn)
	BlockoutKit.sphere(_horn, Vector3(0.1, 0.0, 0.26), Vector3(0.105, 0.13, 0.12), leather)
	BlockoutKit.cylinder(_horn, Vector3(0.1, 0.02, 0.43), 0.02, 0.085, 0.28, bronze, Vector3(90.0, 0.0, 0.0))
	BlockoutKit.sphere(_horn, Vector3(0.1, -0.05, 0.16), Vector3(0.055, 0.085, 0.08), bronze)

	# Head, long white hair and beard
	BlockoutKit.cylinder(_body, Vector3(0.0, 1.43, 0.01), 0.066, 0.078, 0.13, skin)
	BlockoutKit.sphere(_body, Vector3(0.0, 1.59, 0.02), Vector3(0.132, 0.15, 0.135), skin)
	BlockoutKit.sphere(_body, Vector3(0.0, 1.64, -0.026), Vector3(0.145, 0.145, 0.145), hair)
	BlockoutKit.sphere(_body, Vector3(-0.125, 1.585, 0.0), Vector3(0.045, 0.1, 0.07), hair)
	BlockoutKit.sphere(_body, Vector3(0.125, 1.585, 0.0), Vector3(0.045, 0.1, 0.07), hair)
	BlockoutKit.sphere(_body, Vector3(0.0, 1.47, 0.085), Vector3(0.135, 0.15, 0.12), hair)
	BlockoutKit.sphere(_body, Vector3(0.0, 1.385, 0.12), Vector3(0.085, 0.14, 0.075), hair)
	BlockoutKit.sphere(_body, Vector3(0.0, 1.62, 0.125), Vector3(0.04, 0.034, 0.038), hair)
	BlockoutKit.sphere(_body, Vector3(-0.048, 1.6, 0.135), Vector3(0.017, 0.02, 0.012), eye)
	BlockoutKit.sphere(_body, Vector3(0.048, 1.6, 0.135), Vector3(0.017, 0.02, 0.012), eye)
	BlockoutKit.box(_body, Vector3(-0.052, 1.64, 0.128), Vector3(0.06, 0.02, 0.02), hair, Vector3(0.0, 0.0, -0.16))
	BlockoutKit.box(_body, Vector3(0.052, 1.64, 0.128), Vector3(0.06, 0.02, 0.02), hair, Vector3(0.0, 0.0, 0.16))
	BlockoutKit.box(_body, Vector3(0.0, 1.53, 0.142), Vector3(0.09, 0.05, 0.06), hair)
	BlockoutKit.torus(_body, Vector3(0.0, 1.66, 0.0), 0.13, 0.165, mantle)

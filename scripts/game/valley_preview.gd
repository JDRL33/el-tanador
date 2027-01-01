extends "res://scripts/game/preview_scene.gd"

## Hito 0 placeholder for Chapter I. It is not the battle yet: it is a lit 3D
## diorama that proves the Compatibility renderer, primitives and scene flow
## work on both Web and Android while the real arena is built in Hito 1.


func _ready() -> void:
	_build_environment()
	_build_terrain()
	_build_goliath()
	_setup_camera(Vector3(0.0, 1.68, 4.3), Vector3(0.25, 2.4, -6.0), 56.0, 0.04)
	_setup_preview_hud(
		"CAPÍTULO I  ·  VISTA PREVIA TÉCNICA",
		"El Valle de Ela",
		"Hito 0: el motor 3D, la navegación y el guardado ya funcionan en web y Android. La batalla jugable contra Goliat llegará en el Hito 1.",
		"Simular victoria",
		_on_simulate_victory,
		"Volver al menú",
		_return_to_menu
	)


func _on_simulate_victory() -> void:
	GameState.complete_chapter(GameProgress.CHAPTER_BATTLE)
	SceneRouter.start_chapter(GameProgress.CHAPTER_PASTURE)


func _build_environment() -> void:
	var env := BlockoutKit.environment(
		Color("1c1638"),
		Color("f39a5c"),
		Color("2a1418"),
		Color("d67b4d"),
		20.0,
		Color("cfa0a6"),
		0.55,
		Color("dd976e"),
		0.0045
	)
	BlockoutKit.add_world_environment(self, env)

	# Low sun behind the giant for a warm rim light.
	BlockoutKit.directional_light(self, Vector3(-12.0, 192.0, 0.0), Color("ffc28a"), 1.35, true)
	# Cool fill from the camera side so the bronze armor keeps readable detail.
	BlockoutKit.directional_light(self, Vector3(-18.0, -28.0, 0.0), Color("786ec4"), 0.35, false)


func _build_terrain() -> void:
	var sand := BlockoutKit.noisy_material(Color("c99a6d"), 7, 0.018, 12.0)
	BlockoutKit.plane(self, Vector3(0.0, 0.0, -30.0), Vector2(180.0, 180.0), sand)

	var dune := BlockoutKit.material(Color("a56b50"), 1.0)
	var dune_far := BlockoutKit.material(Color("7c4a55"), 1.0)
	var mountain := BlockoutKit.material(Color("5e3f59"), 1.0)

	# Distant ridge.
	BlockoutKit.sphere(self, Vector3(-34.0, -6.0, -48.0), Vector3(40.0, 15.0, 16.0), mountain)
	BlockoutKit.sphere(self, Vector3(30.0, -7.0, -54.0), Vector3(46.0, 18.0, 18.0), mountain)

	# Mid-distance dunes framing the arena.
	BlockoutKit.sphere(self, Vector3(-23.0, -3.4, -33.0), Vector3(26.0, 7.5, 12.0), dune_far)
	BlockoutKit.sphere(self, Vector3(22.0, -2.8, -36.0), Vector3(30.0, 8.2, 13.0), dune_far)
	BlockoutKit.sphere(self, Vector3(-10.0, -2.4, -22.0), Vector3(15.0, 5.0, 8.0), dune, Vector3(0.0, 20.0, 0.0))
	BlockoutKit.sphere(self, Vector3(16.0, -2.1, -19.0), Vector3(17.0, 4.4, 8.0), dune, Vector3(0.0, -18.0, 0.0))

	# Rounded foreground boulders for depth.
	var rock := BlockoutKit.material(Color("5f4140"), 0.95)
	var rock_dark := BlockoutKit.material(Color("412c32"), 0.95)
	BlockoutKit.sphere(self, Vector3(-3.3, 0.28, 0.8), Vector3(0.95, 0.48, 0.7), rock_dark, Vector3(0.0, 20.0, -8.0))
	BlockoutKit.sphere(self, Vector3(-3.95, 0.16, 1.65), Vector3(0.5, 0.26, 0.42), rock, Vector3(8.0, -15.0, 0.0))
	BlockoutKit.sphere(self, Vector3(3.9, 0.5, -2.8), Vector3(1.15, 0.68, 0.9), rock, Vector3(0.0, -30.0, 0.0))
	BlockoutKit.sphere(self, Vector3(4.85, 0.28, -2.1), Vector3(0.58, 0.36, 0.5), rock_dark, Vector3(0.0, 25.0, 0.0))
	BlockoutKit.sphere(self, Vector3(2.85, 0.2, 1.2), Vector3(0.55, 0.28, 0.44), rock, Vector3(0.0, 15.0, -5.0))


func _build_goliath() -> void:
	var goliath := Node3D.new()
	goliath.name = "GoliathBlockout"
	goliath.position = Vector3(0.5, 0.0, -5.8)
	goliath.scale = Vector3.ONE * 1.05
	goliath.rotation_degrees = Vector3(0.0, 6.0, 0.0)
	add_child(goliath)

	var bronze := BlockoutKit.material(Color("77522f"), 0.42, 0.62)
	var bronze_dark := BlockoutKit.material(Color("3e2a21"), 0.55, 0.5)
	var bronze_hi := BlockoutKit.material(Color("b27c3e"), 0.35, 0.68)
	var leather := BlockoutKit.material(Color("4b2c24"), 0.9)
	var crimson := BlockoutKit.material(Color("7d2223"), 0.9)
	var skin := BlockoutKit.material(Color("704635"), 0.85)
	var wood := BlockoutKit.material(Color("3a2318"), 0.85)
	var iron := BlockoutKit.material(Color("c6c3bd"), 0.32, 0.85)
	var dark := BlockoutKit.material(Color("22141a"), 0.9)
	var eye_glow := BlockoutKit.material(Color("ffb46a"), 0.4, 0.0, Color("ff9d4d"), 2.2)

	# Cape behind the body.
	BlockoutKit.box(goliath, Vector3(0.0, 2.12, -0.44), Vector3(1.35, 2.1, 0.06), crimson, Vector3(8.0, 0.0, 0.0))

	# Feet and greaves.
	for side in [-1.0, 1.0]:
		BlockoutKit.box(goliath, Vector3(side * 0.33, 0.11, 0.1), Vector3(0.46, 0.22, 0.74), dark)
		BlockoutKit.cylinder(goliath, Vector3(side * 0.33, 0.8, 0.0), 0.25, 0.21, 1.25, bronze_dark)
		BlockoutKit.sphere(goliath, Vector3(side * 0.33, 1.39, 0.12), Vector3(0.27, 0.24, 0.27), bronze_hi)

	# Armored skirt and belt.
	BlockoutKit.cylinder(goliath, Vector3(0.0, 1.62, 0.0), 0.48, 0.66, 0.62, leather)
	BlockoutKit.torus(goliath, Vector3(0.0, 1.34, 0.0), 0.6, 0.69, bronze_hi)
	BlockoutKit.box(goliath, Vector3(0.0, 1.55, 0.55), Vector3(0.32, 0.7, 0.07), crimson, Vector3(-6.0, 0.0, 0.0))
	BlockoutKit.cylinder(goliath, Vector3(0.0, 1.95, 0.0), 0.52, 0.52, 0.18, bronze_dark)

	# Torso and cuirass.
	BlockoutKit.cylinder(goliath, Vector3(0.0, 2.46, 0.0), 0.66, 0.48, 1.0, bronze)
	BlockoutKit.sphere(goliath, Vector3(0.0, 2.56, 0.30), Vector3(0.56, 0.42, 0.34), bronze_hi)
	BlockoutKit.torus(goliath, Vector3(0.0, 2.12, 0.0), 0.5, 0.58, bronze_dark)
	for side in [-1.0, 1.0]:
		BlockoutKit.sphere(goliath, Vector3(side * 0.72, 2.82, 0.0), Vector3(0.38, 0.30, 0.36), bronze_dark)
		BlockoutKit.torus(goliath, Vector3(side * 0.72, 2.62, 0.0), 0.26, 0.33, bronze_hi)

	# Neck and head.
	BlockoutKit.cylinder(goliath, Vector3(0.0, 3.05, 0.03), 0.16, 0.19, 0.24, skin)
	BlockoutKit.sphere(goliath, Vector3(0.0, 3.28, 0.06), Vector3(0.24, 0.28, 0.25), skin)
	BlockoutKit.sphere(goliath, Vector3(0.0, 3.15, 0.25), Vector3(0.20, 0.21, 0.16), dark)
	BlockoutKit.sphere(goliath, Vector3(0.0, 3.29, 0.31), Vector3(0.055, 0.07, 0.075), skin)
	for side in [-1.0, 1.0]:
		BlockoutKit.sphere(goliath, Vector3(side * 0.09, 3.34, 0.285), Vector3(0.026, 0.026, 0.026), eye_glow)

	# Bronze helmet, cheek guards and crimson crest.
	BlockoutKit.sphere(goliath, Vector3(0.0, 3.43, 0.02), Vector3(0.29, 0.25, 0.30), bronze)
	for side in [-1.0, 1.0]:
		BlockoutKit.box(goliath, Vector3(side * 0.25, 3.2, 0.1), Vector3(0.07, 0.28, 0.15), bronze_dark, Vector3(0.0, 0.0, side * 8.0))
	BlockoutKit.box(goliath, Vector3(0.0, 3.75, 0.02), Vector3(0.09, 0.26, 0.56), crimson)
	BlockoutKit.box(goliath, Vector3(0.0, 3.68, -0.34), Vector3(0.09, 0.22, 0.3), crimson, Vector3(-18.0, 0.0, 0.0))

	# Shield arm (screen left) with a big round bronze shield.
	BlockoutKit.cylinder(goliath, Vector3(-0.86, 2.42, 0.06), 0.20, 0.18, 0.8, bronze_dark, Vector3(0.0, 0.0, -28.0))
	BlockoutKit.sphere(goliath, Vector3(-1.04, 2.04, 0.08), Vector3(0.22, 0.22, 0.22), bronze_hi)
	BlockoutKit.cylinder(goliath, Vector3(-1.0, 1.92, 0.26), 0.17, 0.17, 0.56, bronze_dark, Vector3(-52.0, 0.0, 0.0))
	BlockoutKit.cylinder(goliath, Vector3(-0.95, 1.86, 0.52), 0.74, 0.74, 0.14, bronze_hi, Vector3(90.0, 0.0, 0.0))
	BlockoutKit.torus(goliath, Vector3(-0.95, 1.86, 0.56), 0.66, 0.82, bronze_dark, Vector3(90.0, 0.0, 0.0))
	BlockoutKit.sphere(goliath, Vector3(-0.95, 1.86, 0.62), Vector3(0.22, 0.22, 0.12), bronze_dark)
	BlockoutKit.sphere(goliath, Vector3(-0.95, 1.86, 0.7), Vector3(0.1, 0.1, 0.08), bronze)

	# Spear arm (screen right).
	BlockoutKit.cylinder(goliath, Vector3(0.86, 2.42, 0.06), 0.20, 0.18, 0.8, bronze_dark, Vector3(0.0, 0.0, 28.0))
	BlockoutKit.sphere(goliath, Vector3(1.05, 2.04, 0.08), Vector3(0.22, 0.22, 0.22), bronze_hi)
	BlockoutKit.cylinder(goliath, Vector3(1.09, 2.0, 0.3), 0.16, 0.16, 0.52, bronze_dark, Vector3(90.0, 0.0, 0.0))
	BlockoutKit.sphere(goliath, Vector3(1.1, 2.0, 0.52), Vector3(0.2, 0.2, 0.18), skin)

	# Tall spear.
	BlockoutKit.cylinder(goliath, Vector3(1.12, 2.15, 0.54), 0.05, 0.05, 4.45, wood)
	BlockoutKit.cylinder(goliath, Vector3(1.12, 4.58, 0.54), 0.0, 0.11, 0.42, iron)
	BlockoutKit.torus(goliath, Vector3(1.12, 4.36, 0.54), 0.045, 0.09, bronze_hi)

extends "res://scripts/game/preview_scene.gd"

## Hito 0 placeholder for Chapter II. It shows the golden-hour pasture where
## the playable epilogue will take place after Goliath is defeated.

var _wool: StandardMaterial3D
var _wool_shade: StandardMaterial3D
var _sheep_face: StandardMaterial3D
var _hoof: StandardMaterial3D


func _ready() -> void:
	_init_materials()
	_build_environment()
	_build_meadow()
	_build_fence()
	_build_tree(Vector3(2.85, 0.0, -2.5), 1.0)
	_build_tree(Vector3(-3.15, 0.0, -5.0), 0.72)
	_build_flock()
	_build_flowers()
	_setup_camera(Vector3(0.0, 1.6, 4.9), Vector3(0.1, 0.95, -1.8), 55.0, 0.035)
	_setup_preview_hud(
		"CAPÍTULO II  ·  VISTA PREVIA",
		"La Pradera",
		"Hito 0: así se ve la pradera a la que David vuelve tras vencer a Goliat. El epílogo jugable junto al rebaño llegará en el Hito 2.",
		"Volver al menú",
		_return_to_menu,
		"Ir a la batalla",
		_on_go_to_battle
	)


func _on_go_to_battle() -> void:
	SceneRouter.start_chapter(GameProgress.CHAPTER_BATTLE)


func _init_materials() -> void:
	_wool = BlockoutKit.material(Color("f2e6cf"), 1.0)
	_wool_shade = BlockoutKit.material(Color("d6c2a4"), 1.0)
	_sheep_face = BlockoutKit.material(Color("4a322a"), 0.9)
	_hoof = BlockoutKit.material(Color("2a1c1b"), 0.9)


func _build_environment() -> void:
	var env := BlockoutKit.environment(
		Color("35427f"),
		Color("ffb680"),
		Color("33452f"),
		Color("e8a270"),
		16.0,
		Color("b6a8d6"),
		0.62,
		Color("efb794"),
		0.003
	)
	BlockoutKit.add_world_environment(self, env)
	BlockoutKit.directional_light(self, Vector3(-14.0, 168.0, 0.0), Color("ffd3a5"), 1.3, true)
	BlockoutKit.directional_light(self, Vector3(-20.0, -30.0, 0.0), Color("8d9fff"), 0.28, false)


func _build_meadow() -> void:
	var grass := BlockoutKit.noisy_material(Color("5d8a48"), 11, 0.022, 14.0)
	BlockoutKit.plane(self, Vector3(0.0, 0.0, -30.0), Vector2(180.0, 180.0), grass)

	var hill_far := BlockoutKit.material(Color("52775a"), 1.0)
	var hill_mid := BlockoutKit.material(Color("618f4f"), 1.0)
	BlockoutKit.sphere(self, Vector3(-30.0, -6.0, -44.0), Vector3(38.0, 15.0, 16.0), hill_far)
	BlockoutKit.sphere(self, Vector3(26.0, -7.0, -50.0), Vector3(44.0, 18.0, 18.0), hill_far)
	BlockoutKit.sphere(self, Vector3(-17.0, -2.6, -22.0), Vector3(19.0, 6.5, 9.0), hill_mid, Vector3(0.0, 25.0, 0.0))
	BlockoutKit.sphere(self, Vector3(19.0, -2.4, -20.0), Vector3(20.0, 6.0, 9.0), hill_mid, Vector3(0.0, -20.0, 0.0))

	# Dirt path winding toward the sheepfold.
	var dirt := BlockoutKit.noisy_material(Color("b98a62"), 4, 0.03, 4.0)
	BlockoutKit.box(self, Vector3(0.45, 0.011, -1.8), Vector3(1.9, 0.02, 10.5), dirt, Vector3(0.0, 6.0, 0.0))

	# A few meadow stones.
	var stone := BlockoutKit.material(Color("827b72"), 0.95)
	BlockoutKit.sphere(self, Vector3(-2.75, 0.1, 1.3), Vector3(0.36, 0.2, 0.3), stone)
	BlockoutKit.sphere(self, Vector3(2.25, 0.1, 0.4), Vector3(0.3, 0.2, 0.26), stone)
	BlockoutKit.sphere(self, Vector3(-1.85, 0.22, -2.7), Vector3(0.55, 0.36, 0.45), stone)


func _build_fence() -> void:
	var wood := BlockoutKit.material(Color("5a3a28"), 0.9)
	for i in 7:
		var x := -2.7 + i * 0.9
		BlockoutKit.cylinder(self, Vector3(x, 0.55, -6.4), 0.08, 0.1, 1.1, wood)
	BlockoutKit.box(self, Vector3(0.0, 0.86, -6.4), Vector3(5.7, 0.09, 0.09), wood)
	BlockoutKit.box(self, Vector3(0.0, 0.48, -6.4), Vector3(5.7, 0.09, 0.09), wood)


func _build_tree(pos: Vector3, size_scale: float) -> void:
	var tree := Node3D.new()
	tree.name = "OliveTree"
	tree.position = pos
	tree.scale = Vector3.ONE * size_scale
	add_child(tree)

	var wood := BlockoutKit.material(Color("5a3c2b"), 0.92)
	var leaves_dark := BlockoutKit.material(Color("3f6538"), 1.0)
	var leaves_mid := BlockoutKit.material(Color("4a7340"), 1.0)
	var leaves_light := BlockoutKit.material(Color("557f47"), 1.0)

	BlockoutKit.cylinder(tree, Vector3(0.0, 1.0, 0.0), 0.17, 0.24, 2.0, wood)
	BlockoutKit.cylinder(tree, Vector3(0.32, 1.95, 0.0), 0.07, 0.11, 1.0, wood, Vector3(0.0, 0.0, -36.0))
	BlockoutKit.cylinder(tree, Vector3(-0.28, 2.05, 0.05), 0.06, 0.1, 0.9, wood, Vector3(0.0, 0.0, 34.0))
	BlockoutKit.sphere(tree, Vector3(0.0, 2.55, 0.0), Vector3(1.25, 1.05, 1.15), leaves_dark)
	BlockoutKit.sphere(tree, Vector3(-0.62, 2.25, 0.25), Vector3(0.82, 0.68, 0.76), leaves_mid)
	BlockoutKit.sphere(tree, Vector3(0.66, 2.3, -0.1), Vector3(0.86, 0.72, 0.8), leaves_mid)
	BlockoutKit.sphere(tree, Vector3(0.05, 2.95, 0.12), Vector3(0.82, 0.68, 0.76), leaves_light)
	BlockoutKit.sphere(tree, Vector3(-0.25, 2.55, -0.55), Vector3(0.78, 0.62, 0.66), leaves_dark)


func _build_flock() -> void:
	var flock := [
		[Vector3(0.35, 0.0, 0.0), 20.0, 1.0],
		[Vector3(-1.05, 0.0, -1.4), -30.0, 0.95],
		[Vector3(0.9, 0.0, -2.4), 15.0, 1.05],
		[Vector3(-0.25, 0.0, -3.5), 35.0, 0.95],
		[Vector3(1.75, 0.0, -4.3), -35.0, 0.9],
		[Vector3(-1.95, 0.0, -4.4), 55.0, 0.9],
	]
	for entry in flock:
		var sheep_position: Vector3 = entry[0]
		var sheep_facing: float = entry[1]
		var sheep_scale: float = entry[2]
		_spawn_sheep(sheep_position, sheep_facing, sheep_scale)


func _spawn_sheep(pos: Vector3, facing_deg: float, size_scale: float) -> void:
	var sheep := Node3D.new()
	sheep.name = "Sheep"
	sheep.position = pos
	sheep.rotation_degrees = Vector3(0.0, facing_deg, 0.0)
	sheep.scale = Vector3.ONE * size_scale
	add_child(sheep)

	# Fluffy body
	BlockoutKit.sphere(sheep, Vector3(0.0, 0.62, 0.0), Vector3(0.5, 0.42, 0.66), _wool)
	BlockoutKit.sphere(sheep, Vector3(0.0, 0.82, -0.18), Vector3(0.36, 0.3, 0.4), _wool)
	BlockoutKit.sphere(sheep, Vector3(-0.08, 0.66, 0.32), Vector3(0.34, 0.3, 0.3), _wool_shade)

	# Legs
	for x in [-0.26, 0.26]:
		for z in [-0.36, 0.36]:
			BlockoutKit.cylinder(sheep, Vector3(x, 0.17, z), 0.055, 0.05, 0.34, _hoof)

	# Face, snout, ears and woolly cap
	BlockoutKit.sphere(sheep, Vector3(0.0, 0.8, 0.6), Vector3(0.2, 0.24, 0.26), _sheep_face)
	BlockoutKit.sphere(sheep, Vector3(0.0, 0.72, 0.74), Vector3(0.13, 0.13, 0.16), _sheep_face)
	BlockoutKit.sphere(sheep, Vector3(-0.21, 0.9, 0.55), Vector3(0.11, 0.055, 0.08), _sheep_face, Vector3(0.0, 0.0, -25.0))
	BlockoutKit.sphere(sheep, Vector3(0.21, 0.9, 0.55), Vector3(0.11, 0.055, 0.08), _sheep_face, Vector3(0.0, 0.0, 25.0))
	BlockoutKit.sphere(sheep, Vector3(0.0, 0.97, 0.5), Vector3(0.17, 0.12, 0.16), _wool)


func _build_flowers() -> void:
	var stem := BlockoutKit.material(Color("3f6a36"), 0.95)
	var cream := BlockoutKit.material(Color("fff0c9"), 0.9, 0.0, Color("ffe6ad"), 0.35)
	var gold := BlockoutKit.material(Color("f4b85e"), 0.9, 0.0, Color("f4b85e"), 0.3)
	var flowers := [
		[Vector3(1.6, 0.0, 1.6), cream],
		[Vector3(1.9, 0.0, 1.2), gold],
		[Vector3(2.25, 0.0, 1.8), cream],
		[Vector3(1.25, 0.0, 2.1), gold],
		[Vector3(-1.62, 0.0, 1.7), gold],
		[Vector3(-1.95, 0.0, 2.0), cream],
		[Vector3(2.55, 0.0, 0.9), gold],
	]
	for flower in flowers:
		var base: Vector3 = flower[0]
		var petal: Material = flower[1]
		BlockoutKit.cylinder(self, base + Vector3(0.0, 0.12, 0.0), 0.018, 0.022, 0.24, stem)
		BlockoutKit.sphere(self, base + Vector3(0.0, 0.26, 0.0), Vector3(0.065, 0.042, 0.065), petal)
		BlockoutKit.sphere(self, base + Vector3(0.0, 0.275, 0.0), Vector3(0.028, 0.026, 0.028), gold)

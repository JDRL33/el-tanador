extends Node3D

## Valley of Elah arena built from primitive meshes: desert floor, boulder ring,
## distant Philistine camp and the brook where David refills his five stones.

const ARENA_RADIUS := 13.0
const BROOK_CENTER := Vector3(-8.5, 0.0, 3.0)
const BROOK_RADIUS := 2.0

var brook_center := BROOK_CENTER
var brook_radius := BROOK_RADIUS
var arena_radius := ARENA_RADIUS

var _ring_material: StandardMaterial3D
var _beam_material: StandardMaterial3D
var _elapsed := 0.0


func _ready() -> void:
	_build_environment()
	_build_ground()
	_build_boulders()
	_build_distant_camp()
	_build_brook()


func _process(delta: float) -> void:
	_elapsed += delta
	if _ring_material != null:
		_ring_material.albedo_color = Color(0.52, 0.93, 0.84, 0.58 + 0.22 * sin(_elapsed * 3.2))
	if _beam_material != null:
		_beam_material.albedo_color = Color(0.55, 0.94, 0.88, 0.2 + 0.07 * sin(_elapsed * 2.6 + 0.8))


func _build_environment() -> void:
	var env := BlockoutKit.environment(
		Color("171330"),
		Color("f59a5b"),
		Color("2a1418"),
		Color("d67b4d"),
		20.0,
		Color("d39a94"),
		0.56,
		Color("dd976e"),
		0.004
	)
	BlockoutKit.add_world_environment(self, env)

	# Warm three-quarter sun for readable characters and long shadows.
	BlockoutKit.directional_light(self, Vector3(-24.0, 140.0, 0.0), Color("ffc28a"), 1.5, true)
	# Cool fill from the opposite side.
	BlockoutKit.directional_light(self, Vector3(-18.0, -32.0, 0.0), Color("7a76c9"), 0.34, false)


func _build_ground() -> void:
	var sand := BlockoutKit.noisy_material(Color("c99a6d"), 7, 0.018, 12.0)
	BlockoutKit.plane(self, Vector3(0.0, 0.0, -30.0), Vector2(180.0, 180.0), sand)

	var dune := BlockoutKit.material(Color("a56b50"), 1.0)
	var dune_far := BlockoutKit.material(Color("7c4a55"), 1.0)
	var mountain := BlockoutKit.material(Color("5e3f59"), 1.0)

	BlockoutKit.sphere(self, Vector3(-36.0, -6.0, -50.0), Vector3(42.0, 16.0, 16.0), mountain)
	BlockoutKit.sphere(self, Vector3(32.0, -7.0, -56.0), Vector3(48.0, 19.0, 18.0), mountain)
	BlockoutKit.sphere(self, Vector3(-25.0, -3.6, -34.0), Vector3(27.0, 7.8, 12.0), dune_far)
	BlockoutKit.sphere(self, Vector3(24.0, -3.0, -37.0), Vector3(31.0, 8.4, 13.0), dune_far)
	BlockoutKit.sphere(self, Vector3(-11.0, -2.6, -24.0), Vector3(16.0, 5.2, 8.0), dune, Vector3(0.0, 20.0, 0.0))
	BlockoutKit.sphere(self, Vector3(17.0, -2.3, -21.0), Vector3(18.0, 4.6, 8.0), dune, Vector3(0.0, -18.0, 0.0))

	# Soft sand mounds inside the valley for depth, kept away from the combat lane.
	BlockoutKit.sphere(self, Vector3(9.5, -0.9, 8.5), Vector3(4.2, 1.1, 3.0), dune, Vector3(0.0, 25.0, 0.0))
	BlockoutKit.sphere(self, Vector3(-10.5, -0.85, -7.5), Vector3(4.6, 1.0, 3.2), dune, Vector3(0.0, -20.0, 0.0))


func _build_boulders() -> void:
	var rock := BlockoutKit.material(Color("6a4a46"), 0.95)
	var rock_dark := BlockoutKit.material(Color("4a3337"), 0.95)
	var rock_light := BlockoutKit.material(Color("8b6758"), 0.95)
	var rng := RandomNumberGenerator.new()
	rng.seed = 417

	var count := 26
	for i in count:
		var angle := TAU * float(i) / float(count) + rng.randf_range(-0.08, 0.08)
		var radius := 14.3 + rng.randf_range(-0.35, 0.55)
		var x := cos(angle) * radius
		var z := sin(angle) * radius
		var size_x := rng.randf_range(0.75, 1.45)
		var size_y := rng.randf_range(0.55, 1.25)
		var size_z := rng.randf_range(0.7, 1.25)
		var material := rock if i % 3 == 0 else (rock_dark if i % 3 == 1 else rock_light)
		var boulder := BlockoutKit.sphere(self, Vector3(x, size_y * 0.55, z), Vector3(size_x, size_y, size_z), material, Vector3(0.0, rng.randf_range(0.0, 180.0), rng.randf_range(-6.0, 6.0)))
		boulder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	# A few small rocks inside the arena, never blocking the centre or the brook.
	var small_rocks := [
		[Vector3(-4.6, 0.16, 7.2), Vector3(0.55, 0.3, 0.44), rock_dark],
		[Vector3(4.9, 0.2, 6.1), Vector3(0.72, 0.36, 0.55), rock],
		[Vector3(5.9, 0.14, -2.2), Vector3(0.48, 0.26, 0.42), rock_light],
		[Vector3(-5.3, 0.18, -3.6), Vector3(0.62, 0.32, 0.5), rock],
		[Vector3(-11.6, 0.2, 1.2), Vector3(0.7, 0.34, 0.55), rock_dark],
		[Vector3(3.2, 0.12, -9.6), Vector3(0.42, 0.22, 0.36), rock],
	]
	for entry in small_rocks:
		var rock_pos: Vector3 = entry[0]
		var rock_size: Vector3 = entry[1]
		var rock_mat: Material = entry[2]
		BlockoutKit.sphere(self, rock_pos, rock_size, rock_mat)


func _build_distant_camp() -> void:
	var canvas := BlockoutKit.material(Color("b99a76"), 0.95)
	var canvas_dark := BlockoutKit.material(Color("7e6553"), 0.95)
	var crimson := BlockoutKit.material(Color("7d2223"), 0.9)
	var wood := BlockoutKit.material(Color("3a2318"), 0.85)
	var bronze := BlockoutKit.material(Color("b27c3e"), 0.35, 0.68)
	var glow := _glow_material(Color("ffb464"), 0.85)

	var tents := [
		[Vector3(-15.5, 0.0, -16.5), 1.0, canvas],
		[Vector3(-11.2, 0.0, -19.5), 0.85, canvas_dark],
		[Vector3(11.4, 0.0, -18.8), 1.0, canvas],
		[Vector3(15.8, 0.0, -15.6), 0.8, canvas_dark],
	]
	for tent in tents:
		var tent_pos: Vector3 = tent[0]
		var tent_scale: float = tent[1]
		var tent_mat: Material = tent[2]
		var base_y := 1.15 * tent_scale
		BlockoutKit.cylinder(self, tent_pos + Vector3(0.0, base_y, 0.0), 0.04, 1.65 * tent_scale, 2.3 * tent_scale, tent_mat)
		BlockoutKit.cylinder(self, tent_pos + Vector3(0.0, 0.08, 0.8 * tent_scale), 0.05, 0.05, 0.16, wood, Vector3(90.0, 0.0, 0.0))

	# Standards and campfires give the enemy side a readable silhouette.
	var banners := [Vector3(-8.2, 0.0, -19.0), Vector3(8.4, 0.0, -20.2), Vector3(0.0, 0.0, -23.0)]
	for banner_pos in banners:
		BlockoutKit.cylinder(self, banner_pos + Vector3(0.0, 1.9, 0.0), 0.05, 0.07, 3.8, wood)
		BlockoutKit.box(self, banner_pos + Vector3(0.42, 3.1, 0.0), Vector3(0.84, 0.68, 0.05), crimson)
		BlockoutKit.sphere(self, banner_pos + Vector3(0.0, 3.85, 0.0), Vector3(0.11, 0.11, 0.11), bronze)

	for fire_pos in [Vector3(-13.2, 0.16, -14.2), Vector3(13.4, 0.16, -14.4)]:
		BlockoutKit.sphere(self, fire_pos, Vector3(0.35, 0.22, 0.35), glow)
		var fire_light := OmniLight3D.new()
		fire_light.light_color = Color("ffb168")
		fire_light.light_energy = 1.2
		fire_light.omni_range = 6.0
		fire_light.position = fire_pos + Vector3(0.0, 0.7, 0.0)
		add_child(fire_light)


func _build_brook() -> void:
	var pebble := BlockoutKit.material(Color("77716b"), 0.95)
	var pebble_dark := BlockoutKit.material(Color("4f4b50"), 0.95)
	var smooth_stone := BlockoutKit.material(Color("f1e4cd"), 0.78)

	var water := StandardMaterial3D.new()
	water.albedo_color = Color("3f9bb5")
	water.roughness = 0.12
	water.metallic = 0.25
	water.emission_enabled = true
	water.emission = Color("1f6c86")
	water.emission_energy_multiplier = 0.45
	BlockoutKit.plane(self, BROOK_CENTER + Vector3(0.0, 0.025, 0.0), Vector2(3.7, 2.35), water, Vector3(0.0, 22.0, 0.0))

	# Pebble border
	var rng := RandomNumberGenerator.new()
	rng.seed = 902
	for i in 16:
		var angle := TAU * float(i) / 16.0 + rng.randf_range(-0.1, 0.1)
		var radius := BROOK_RADIUS + rng.randf_range(0.05, 0.42)
		var pos := BROOK_CENTER + Vector3(cos(angle) * radius * 0.95, 0.08, sin(angle) * radius * 0.78)
		var size := rng.randf_range(0.14, 0.28)
		BlockoutKit.sphere(self, pos, Vector3(size, size * 0.55, size * 0.85), pebble if i % 2 == 0 else pebble_dark, Vector3(0.0, rng.randf_range(0.0, 180.0), 0.0))

	# The five smooth stones waiting by the water.
	var stones := [Vector3(-0.75, 0.1, 0.25), Vector3(-0.4, 0.1, 0.55), Vector3(0.1, 0.1, 0.62), Vector3(0.5, 0.1, 0.38), Vector3(-0.15, 0.1, -0.15)]
	for offset in stones:
		var stone_pos: Vector3 = BROOK_CENTER + offset
		BlockoutKit.sphere(self, stone_pos, Vector3(0.075, 0.055, 0.07), smooth_stone)
		BlockoutKit.sphere(self, stone_pos + Vector3(0.05, 0.04, -0.02), Vector3(0.06, 0.045, 0.055), smooth_stone)

	# Pulsing refill ring on the ground.
	_ring_material = _glow_material(Color(0.52, 0.93, 0.84, 0.7), 1.0)
	_ring_material.albedo_color = Color(0.52, 0.93, 0.84, 0.7)
	var ring := BlockoutKit.torus(self, BROOK_CENTER + Vector3(0.0, 0.04, 0.0), BROOK_RADIUS - 0.09, BROOK_RADIUS + 0.07, _ring_material)
	ring.name = "BrookRing"
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Soft beacon so the player can find the brook from the far side of the arena.
	_beam_material = _glow_material(Color(0.55, 0.94, 0.88, 0.22), 1.0)
	_beam_material.albedo_color = Color(0.55, 0.94, 0.88, 0.22)
	var beam := BlockoutKit.cylinder(self, BROOK_CENTER + Vector3(0.0, 1.35, 0.0), 0.1, 0.17, 2.5, _beam_material)
	beam.name = "BrookBeacon"
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var beacon_tip := BlockoutKit.sphere(self, BROOK_CENTER + Vector3(0.0, 2.65, 0.0), Vector3(0.13, 0.13, 0.13), _beam_material)
	beacon_tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var label := Label3D.new()
	label.name = "BrookLabel"
	label.text = "ARROYO"
	label.font = load("res://assets/fonts/Inter.ttf") as Font
	label.font_size = 72
	label.pixel_size = 0.0042
	label.modulate = Color("fff2dc")
	label.outline_size = 18
	label.outline_modulate = Color(0.07, 0.04, 0.06, 0.95)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = BROOK_CENTER + Vector3(0.0, 3.05, 0.0)
	label.no_depth_test = false
	add_child(label)


func _glow_material(color: Color, _unused_energy: float = 1.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

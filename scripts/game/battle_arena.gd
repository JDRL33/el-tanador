extends Node3D

## Valley of Elah arena: sculpted dunes, crafted boulders, a Philistine camp
## with striped tents and banners, and the brook where David refills stones.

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
	_build_atmosphere()


func _process(delta: float) -> void:
	_elapsed += delta
	if _ring_material != null:
		_ring_material.albedo_color = Color(0.52, 0.93, 0.84, 0.46 + 0.18 * sin(_elapsed * 3.2))
	if _beam_material != null:
		_beam_material.albedo_color = Color(0.55, 0.94, 0.88, 0.16 + 0.05 * sin(_elapsed * 2.6 + 0.8))


func _build_environment() -> void:
	var env := BlockoutKit.environment(
		Color("27306e"),
		Color("ff9d63"),
		Color("2c1a24"),
		Color("e08a5c"),
		18.0,
		Color("c397a8"),
		0.52,
		Color("e6a077"),
		0.0036
	)
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.02
	env.fog_sky_affect = 0.2
	BlockoutKit.add_world_environment(self, env)

	# Warm low sun for long dramatic shadows and readable characters.
	BlockoutKit.directional_light(self, Vector3(-22.0, 142.0, 0.0), Color("ffc78e"), 1.38, true)
	# Cool sky fill from the opposite side.
	BlockoutKit.directional_light(self, Vector3(-16.0, -30.0, 0.0), Color("7b7fdc"), 0.36, false)

	# Dusk clouds over the distant hills.
	WorldKit.cloud(self, Vector3(-44.0, 20.0, -92.0), 3.2, Color("ffc9a6"), 11)
	WorldKit.cloud(self, Vector3(28.0, 17.0, -88.0), 2.6, Color("f2a98f"), 12)
	WorldKit.cloud(self, Vector3(-6.0, 24.0, -106.0), 3.6, Color("ffd8b8"), 13)
	WorldKit.cloud(self, Vector3(60.0, 21.0, -96.0), 2.6, Color("e8a998"), 14)


func _build_ground() -> void:
	var sand := BlockoutKit.noisy_material(Color("c99a6d"), 7, 0.018, 12.0)
	BlockoutKit.plane(self, Vector3(0.0, 0.0, -30.0), Vector2(180.0, 180.0), sand)

	var dune := BlockoutKit.toon(Color("b07154"), {"shadow_tint": Color(0.3, 0.2, 0.34), "rim_color": Color(1.0, 0.76, 0.55), "rim_strength": 0.28, "specular_strength": 0.0})
	var dune_far := BlockoutKit.toon(Color("87525e"), {"shadow_tint": Color(0.22, 0.16, 0.34), "rim_color": Color(1.0, 0.72, 0.56), "rim_strength": 0.26, "specular_strength": 0.0})
	var mountain := BlockoutKit.toon(Color("5e4462"), {"shadow_tint": Color(0.16, 0.13, 0.3), "rim_color": Color(1.0, 0.7, 0.56), "rim_strength": 0.24, "specular_strength": 0.0})
	var mountain2 := BlockoutKit.toon(Color("6d5274"), {"shadow_tint": Color(0.18, 0.15, 0.33), "rim_color": Color(1.0, 0.72, 0.58), "rim_strength": 0.26, "specular_strength": 0.0})

	# Layered dusk ridges.
	BlockoutKit.sphere(self, Vector3(-42.0, -7.0, -62.0), Vector3(48.0, 18.0, 17.0), mountain2)
	BlockoutKit.sphere(self, Vector3(38.0, -8.0, -64.0), Vector3(52.0, 21.0, 18.0), mountain2)
	BlockoutKit.sphere(self, Vector3(-36.0, -5.0, -48.0), Vector3(38.0, 14.0, 15.0), mountain)
	BlockoutKit.sphere(self, Vector3(32.0, -5.5, -52.0), Vector3(42.0, 16.0, 16.0), mountain)
	BlockoutKit.sphere(self, Vector3(-25.0, -3.2, -34.0), Vector3(27.0, 8.2, 12.0), dune_far)
	BlockoutKit.sphere(self, Vector3(24.0, -2.8, -37.0), Vector3(31.0, 8.8, 13.0), dune_far)
	BlockoutKit.sphere(self, Vector3(-11.0, -2.4, -25.0), Vector3(16.0, 5.4, 8.0), dune, Vector3(0.0, 20.0, 0.0))
	BlockoutKit.sphere(self, Vector3(17.0, -2.2, -22.0), Vector3(18.0, 4.8, 8.0), dune, Vector3(0.0, -18.0, 0.0))
	# Soft sand mounds at the arena edge.
	BlockoutKit.sphere(self, Vector3(10.5, -1.05, 9.2), Vector3(4.4, 1.15, 3.0), dune, Vector3(0.0, 25.0, 0.0))
	BlockoutKit.sphere(self, Vector3(-11.2, -1.0, -8.2), Vector3(4.6, 1.1, 3.2), dune, Vector3(0.0, -20.0, 0.0))

	# Sparse dry desert grass outside the duelling ground.
	var dry_palette := [Color("b99a5f"), Color("c7ab6d"), Color("9a7f4e"), Color("a89058"), Color("c2a05c")]
	var keep_out := func(pos: Vector3) -> bool:
		if Vector2(pos.x - BROOK_CENTER.x, pos.z - BROOK_CENTER.z).length() < 2.6:
			return false
		return pos.length() > 9.4
	WorldKit.grass_field(self, Vector3.ZERO, 9.4, 25.0, 320, 311, keep_out, dry_palette)


func _build_boulders() -> void:
	var rock_a := WorldKit.rock_material(Color("7c5b52"))
	var rock_b := WorldKit.rock_material(Color("5c423f"))
	var rock_c := WorldKit.rock_material(Color("96725d"))
	var mats := [rock_a, rock_b, rock_c]
	var rng := RandomNumberGenerator.new()
	rng.seed = 417
	# Ring of crafted boulders framing the arena.
	var count := 13
	for i in count:
		var angle := TAU * float(i) / float(count) + rng.randf_range(-0.1, 0.1)
		var radius := 14.8 + rng.randf_range(-0.4, 0.6)
		var sx := rng.randf_range(1.0, 1.7)
		var sy := rng.randf_range(0.72, 1.3)
		var sz := rng.randf_range(0.9, 1.5)
		WorldKit.boulder(self, Vector3(cos(angle) * radius, sy * 0.42, sin(angle) * radius), Vector3(sx, sy, sz), mats[i % 3], rng, true)
	# Two larger outcrops on the flanks.
	WorldKit.boulder(self, Vector3(-15.2, 0.8, -8.4), Vector3(2.5, 1.9, 2.1), rock_b, rng, true)
	WorldKit.boulder(self, Vector3(15.4, 0.85, -7.4), Vector3(2.3, 1.75, 1.9), rock_a, rng, true)
	# Small rocks inside the arena (kept clear of the duelling centre).
	var small_rocks := [
		[Vector3(-4.9, 0.12, 7.6), Vector3(0.72, 0.42, 0.56), rock_b],
		[Vector3(5.2, 0.14, 6.4), Vector3(0.86, 0.48, 0.66), rock_a],
		[Vector3(6.2, 0.1, -2.4), Vector3(0.58, 0.32, 0.5), rock_c],
		[Vector3(-5.6, 0.12, -4.0), Vector3(0.72, 0.4, 0.56), rock_a],
		[Vector3(-3.2, 0.1, 11.6), Vector3(0.6, 0.34, 0.48), rock_b],
		[Vector3(3.5, 0.1, -10.6), Vector3(0.52, 0.28, 0.42), rock_a],
	]
	for entry in small_rocks:
		WorldKit.boulder(self, Vector3(entry[0].x, entry[0].y, entry[0].z), entry[1], entry[2], rng, true)
	# A few dry shrubs for foreground colour.
	for sp in [Vector3(-11.8, 0.0, 6.4), Vector3(11.2, 0.0, 5.6), Vector3(-6.8, 0.0, -11.4), Vector3(7.8, 0.0, -11.8)]:
		WorldKit.bush(self, sp, 0.55, rng, 1)


func _build_distant_camp() -> void:
	var canvas := BlockoutKit.toon(Color("c9ad86"), {
		"cloth": true, "shadow_tint": Color(0.36, 0.28, 0.42), "rim_color": Color(1.0, 0.82, 0.58),
		"rim_strength": 0.3, "specular_strength": 0.04, "pattern_strength": 0.16, "pattern_scale": 9.0,
		"pattern_color": Color("a78a66"), "outline": 0.014, "outline_color": Color("2a1a1c"),
	})
	var canvas_dark := BlockoutKit.toon(Color("9d8162"), {
		"cloth": true, "shadow_tint": Color(0.28, 0.22, 0.36), "rim_color": Color(1.0, 0.8, 0.58),
		"rim_strength": 0.28, "specular_strength": 0.04, "pattern_strength": 0.14, "pattern_scale": 8.0,
		"pattern_color": Color("84694f"), "outline": 0.014, "outline_color": Color("2a1a1c"),
	})
	var canvas_light := BlockoutKit.toon(Color("d8c4a2"), {
		"cloth": true, "shadow_tint": Color(0.4, 0.33, 0.47), "rim_color": Color(1.0, 0.86, 0.64),
		"rim_strength": 0.3, "specular_strength": 0.04, "pattern_strength": 0.14, "pattern_scale": 10.0,
		"pattern_color": Color("b8a07e"), "outline": 0.014, "outline_color": Color("2a1a1c"),
	})
	var crimson := BlockoutKit.toon(Color("8c2626"), {
		"cloth": true, "shadow_tint": Color(0.26, 0.12, 0.24), "rim_color": Color(1.0, 0.64, 0.46),
		"rim_strength": 0.32, "specular_strength": 0.05, "pattern_strength": 0.1, "pattern_scale": 12.0,
		"pattern_color": Color("6e1c20"), "outline": 0.012, "outline_color": Color("221116"),
	})
	var indigo := BlockoutKit.toon(Color("3d5872"), {
		"cloth": true, "shadow_tint": Color(0.13, 0.16, 0.3), "rim_color": Color(0.84, 0.88, 0.98),
		"rim_strength": 0.3, "specular_strength": 0.05, "outline": 0.012, "outline_color": Color("161c26"),
	})
	var wood := BlockoutKit.toon(Color("4a2e1c"), {"shadow_tint": Color(0.17, 0.12, 0.22), "rim_color": Color(1.0, 0.72, 0.44), "rim_strength": 0.3, "outline": 0.01, "outline_color": Color("1c1210")})
	var bronze := BlockoutKit.toon(Color("c89a4d"), {"shadow_tint": Color(0.4, 0.26, 0.22), "rim_strength": 0.5, "specular_strength": 0.62, "shininess": 30.0, "metallic_tint": 0.4})
	var iron := BlockoutKit.toon(Color("cfccc3"), {"shadow_tint": Color(0.36, 0.36, 0.5), "rim_strength": 0.5, "specular_strength": 0.6, "shininess": 34.0, "metallic_tint": 0.45})
	var glow := _glow_material(Color("ffb464"), 0.85)
	var dark := BlockoutKit.toon(Color("2a1a1c"), {"shadow_tint": Color(0.12, 0.08, 0.14), "rim_strength": 0.12})

	# Philistine tents (crimson trim) and Israelite tents (indigo trim) on the ridges.
	_add_tent(Vector3(-13.8, 0.0, -16.6), 1.25, 14.0, canvas, crimson, wood, bronze, dark)
	_add_tent(Vector3(-8.8, 0.0, -20.4), 1.0, -10.0, canvas_dark, crimson, wood, bronze, dark)
	_add_tent(Vector3(2.2, 0.0, -23.6), 1.15, 4.0, canvas, crimson, wood, bronze, dark)
	_add_tent(Vector3(9.2, 0.0, -19.6), 1.05, 9.0, canvas_dark, crimson, wood, bronze, dark)
	_add_tent(Vector3(14.4, 0.0, -16.0), 1.3, -16.0, canvas, crimson, wood, bronze, dark)
	_add_tent(Vector3(-21.5, 0.0, -22.0), 0.95, 22.0, canvas_light, indigo, wood, bronze, dark)
	_add_tent(Vector3(20.8, 0.0, -22.4), 0.95, -12.0, canvas_light, indigo, wood, bronze, dark)

	# War standards with hanging banners.
	var banners := [
		[Vector3(-8.6, 0.0, -18.6), 4.7, 0.95, crimson, 1.0],
		[Vector3(9.0, 0.0, -19.2), 4.5, 0.9, crimson, -1.0],
		[Vector3(0.0, 0.0, -24.2), 5.2, 1.05, indigo, 1.0],
	]
	for b in banners:
		var base: Vector3 = b[0]
		var h: float = b[1]
		var bs: float = b[2]
		var cloth_mat: Material = b[3]
		var side_dir: float = b[4]
		SculptKit.add(self, SculptKit.tube([base + Vector3(0.0, 0.0, 0.0), base + Vector3(0.0, h * 0.5, 0.0), base + Vector3(0.02, h, 0.0)], [0.07, 0.055, 0.045], 9, true, Vector3.UP), wood, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "BannerPole")
		SculptKit.add(self, SculptKit.tube([base + Vector3(-0.35 * bs, h - 0.18, 0.0), base + Vector3(0.65 * bs, h - 0.18, 0.0)], [0.045, 0.035], 8, true, Vector3.UP), wood, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "BannerBar")
		SculptKit.add(self, SculptKit.sculpted_sphere(Vector3(0.1, 0.1, 0.1), 8, 12), bronze, base + Vector3(0.02, h + 0.06, 0.0), Vector3.ZERO, Vector3.ONE, "BannerFinial")
		# Hanging cloth with gentle waves.
		var cloth_pts: Array = []
		for k in 6:
			var t := float(k) / 5.0
			cloth_pts.append(base + Vector3((0.16 + 0.12 * sin(t * 5.0)) * bs, h - 0.22 - t * 1.55 * bs, 0.03 * sin(t * 6.0 + side_dir)))
		SculptKit.add(self, SculptKit.tube(cloth_pts, [Vector2(0.02, 0.28 * bs), Vector2(0.02, 0.34 * bs), Vector2(0.02, 0.34 * bs), Vector2(0.02, 0.32 * bs), Vector2(0.016, 0.26 * bs), Vector2(0.012, 0.12 * bs)], 8, true, Vector3(0.0, 0.0, 1.0)), cloth_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "BannerCloth")
		SculptKit.add(self, SculptKit.tube(cloth_pts.slice(1, 5), 0.022, 6, true, Vector3(0.0, 0.0, 1.0)), bronze, base + Vector3(0.0, 0.0, 0.032), Vector3.ZERO, Vector3.ONE, "BannerSigil")

	# Ranks of leaning spears near the camp.
	var spear_spots := [Vector3(-11.6, 0.0, -15.6), Vector3(-10.6, 0.0, -16.2), Vector3(-10.0, 0.0, -15.2), Vector3(-12.3, 0.0, -15.2), Vector3(11.2, 0.0, -15.4), Vector3(12.1, 0.0, -16.0), Vector3(11.9, 0.0, -14.9), Vector3(13.0, 0.0, -15.1)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	for i in spear_spots.size():
		var sp: Vector3 = spear_spots[i]
		var lean := Vector3(rng.randf_range(-0.16, 0.16), 0.0, rng.randf_range(-0.14, 0.14))
		SculptKit.add(self, SculptKit.tube([sp, sp + Vector3(lean.x * 1.2, 1.4, lean.z * 1.2), sp + Vector3(lean.x * 2.6, 2.9 + rng.randf_range(-0.2, 0.3), lean.z * 2.6)], [0.045, 0.04, 0.036], 7, true, Vector3.UP), wood, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "CampSpear%d" % i)
		SculptKit.add(self, SculptKit.sculpted_sphere(Vector3(0.06, 0.17, 0.032), 6, 10), iron, sp + Vector3(lean.x * 2.9, 3.14, lean.z * 2.9), Vector3(rng.randf_range(-8.0, 8.0), 0.0, rng.randf_range(-14.0, 14.0)), Vector3.ONE, "CampSpearTip%d" % i)

	# Campfires with logs and flickering warm light.
	for fire_pos in [Vector3(-11.2, 0.0, -13.8), Vector3(12.2, 0.0, -13.6)]:
		for k in 4:
			var a := TAU * float(k) / 4.0 + 0.4
			SculptKit.add(self, SculptKit.tube([fire_pos + Vector3(cos(a) * 0.42, 0.05, sin(a) * 0.42), fire_pos + Vector3(cos(a) * 0.12, 0.16, sin(a) * 0.12)], [0.035, 0.04], 7, true, Vector3.UP), WorldKit.rock_material(Color("6b6058")), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "FireStone")
		for k in 3:
			var a := TAU * float(k) / 3.0 + 0.2
			SculptKit.add(self, SculptKit.tube([fire_pos + Vector3(cos(a) * 0.38, 0.06, sin(a) * 0.38), fire_pos + Vector3(0.0, 0.2, 0.0)], [0.055, 0.06], 7, true, Vector3.UP), wood, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "FireLog")
		SculptKit.add(self, SculptKit.sculpted_sphere(Vector3(0.24, 0.34, 0.24), 7, 12), glow, fire_pos + Vector3(0.0, 0.42, 0.0), Vector3.ZERO, Vector3.ONE, "Flame")
		SculptKit.add(self, SculptKit.sculpted_sphere(Vector3(0.13, 0.22, 0.13), 6, 10), glow, fire_pos + Vector3(0.08, 0.66, 0.04), Vector3.ZERO, Vector3.ONE, "FlameTip")
		var fire_light := OmniLight3D.new()
		fire_light.light_color = Color("ffb168")
		fire_light.light_energy = 1.4
		fire_light.omni_range = 7.0
		fire_light.position = fire_pos + Vector3(0.0, 0.8, 0.0)
		add_child(fire_light)


func _add_tent(pos: Vector3, sc: float, yaw_deg: float, cloth_mat: Material, trim_mat: Material, wood: Material, bronze: Material, dark: Material) -> void:
	var root := Node3D.new()
	root.name = "Tent"
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	root.scale = Vector3.ONE * sc
	add_child(root)
	# Striped canvas body with sagging folds.
	SculptKit.add(root, SculptKit.vertical_loft([
		{"y": 0.0, "rx": 1.95, "rz": 1.68, "fold": 0.035, "folds": 10, "phase": -0.4, "n": 2.05},
		{"y": 0.35, "rx": 1.86, "rz": 1.6, "fold": 0.045, "folds": 10, "phase": -0.32, "n": 2.05},
		{"y": 1.0, "rx": 1.45, "rz": 1.25, "fold": 0.035, "folds": 10, "phase": -0.15, "n": 2.0},
		{"y": 1.6, "rx": 0.86, "rz": 0.74, "fold": 0.02, "folds": 10, "phase": 0.0, "n": 2.0},
		{"y": 2.15, "rx": 0.34, "rz": 0.3, "fold": 0.0, "n": 2.0},
		{"y": 2.45, "rx": 0.09, "rz": 0.09, "fold": 0.0, "n": 2.0},
	], 28, false, true), cloth_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Canvas")
	# Trim bands.
	SculptKit.add(root, SculptKit.band(0.0, 0.1, 0.0, 1.97, 1.7, 0.09, 0.04, 28, 2.05), trim_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "BaseTrim")
	SculptKit.add(root, SculptKit.band(0.0, 1.28, 0.0, 1.16, 1.0, 0.06, 0.03, 26, 2.0), trim_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "MidTrim")
	SculptKit.add(root, SculptKit.band(0.0, 2.08, 0.0, 0.38, 0.34, 0.055, 0.03, 18, 2.0), trim_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "TopTrim")
	# Entrance opening with rolled flaps.
	SculptKit.add(root, SculptKit.sculpted_sphere(Vector3(0.42, 0.62, 0.12), 9, 16), dark, Vector3(0.0, 0.62, 1.64), Vector3(4.0, 0.0, 0.0), Vector3.ONE, "Entrance")
	for side in [-1.0, 1.0]:
		var sd: float = float(side)
		SculptKit.add(root, SculptKit.tube([Vector3(sd * 0.42, 1.22, 1.56), Vector3(sd * 0.52, 0.72, 1.76), Vector3(sd * 0.6, 0.14, 1.84)], [0.055, 0.065, 0.05], 8, true, Vector3.UP), trim_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "TentFlap")
	# Centre pole, pennant and finial.
	SculptKit.add(root, SculptKit.tube([Vector3(0.0, 2.3, 0.0), Vector3(0.0, 3.1, 0.0)], [0.045, 0.035], 7, true, Vector3.UP), wood, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "TentPole")
	SculptKit.add(root, SculptKit.sculpted_sphere(Vector3(0.09, 0.09, 0.09), 7, 12), bronze, Vector3(0.0, 3.12, 0.0), Vector3.ZERO, Vector3.ONE, "TentFinial")
	SculptKit.add(root, SculptKit.tube([Vector3(0.0, 3.04, 0.0), Vector3(0.26, 3.02, 0.02), Vector3(0.5, 2.96, -0.02), Vector3(0.72, 2.98, 0.02)], [Vector2(0.012, 0.11), Vector2(0.012, 0.14), Vector2(0.01, 0.1), Vector2(0.008, 0.04)], 7, true, Vector3(0.0, 0.0, 1.0)), trim_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Pennant")
	# Guy ropes to pegs.
	for k in 4:
		var a := TAU * float(k) / 4.0 + 0.55
		var top := Vector3(cos(a) * 0.88, 1.58, sin(a) * 0.76)
		var peg := Vector3(cos(a) * 2.5, 0.04, sin(a) * 2.15)
		SculptKit.add(root, SculptKit.tube([top, peg], 0.018, 5, true, Vector3.UP), wood, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "GuyRope")
		SculptKit.add(root, SculptKit.tube([peg + Vector3(0.0, 0.0, 0.0), peg + Vector3(cos(a) * 0.08, 0.24, sin(a) * 0.08)], [0.04, 0.03], 6, true, Vector3.UP), wood, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Peg")


func _build_brook() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 902
	var stone_mat := BlockoutKit.toon(Color("efe3cd"), {"shadow_tint": Color(0.5, 0.46, 0.6), "rim_color": Color(1.0, 0.93, 0.78), "rim_strength": 0.36, "specular_strength": 0.2})
	# A stream (arroyo) running along the western edge of the valley.
	var stream_x := -9.55
	var stream_half := 1.5
	var water_mat := BlockoutKit.water({"flow_speed": 0.22, "alpha": 0.94, "wave_scale": 25.0, "foam_width": 0.13, "sparkle": 0.55, "deep_color": Color(0.06, 0.26, 0.34), "shallow_color": Color(0.22, 0.55, 0.58), "sky_color": Color(1.0, 0.78, 0.6)})
	var water := BlockoutKit.plane(self, Vector3(stream_x, 0.045, 1.0), Vector2(stream_half * 2.0, 42.0), water_mat)
	water.name = "OasisWater"
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Muddy sand banks.
	var bank_mat := BlockoutKit.toon(Color("7a6148"), {
		"shadow_tint": Color(0.26, 0.2, 0.32), "rim_strength": 0.08, "specular_strength": 0.03,
		"pattern_strength": 0.14, "pattern_scale": 36.0, "pattern_color": Color("634e3b"),
	})
	for side in [-1.0, 1.0]:
		var sd: float = float(side)
		var bx := stream_x + sd * (stream_half + 0.12)
		SculptKit.add(self, SculptKit.tube([
			Vector3(bx, 0.006, -19.0), Vector3(bx + 0.03 * sd, 0.006, -7.0), Vector3(bx - 0.03 * sd, 0.006, 6.0), Vector3(bx + 0.02 * sd, 0.006, 22.0),
		], [Vector2(0.013, 0.3), Vector2(0.013, 0.36), Vector2(0.013, 0.34), Vector2(0.013, 0.28)], 10, true, Vector3.UP), bank_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "StreamBank")

	# Reeds and cattails along the shallow edges.
	for spot in [[-1.0, -7.4], [-1.0, -4.8], [-1.0, -1.4], [-1.0, 1.1], [-1.0, 4.8], [-1.0, 6.8], [1.0, -6.9], [1.0, -3.5], [1.0, -0.9], [1.0, 1.6], [1.0, 5.4], [1.0, 7.6]]:
		var rside: float = float(spot[0])
		var rz: float = float(spot[1])
		WorldKit.reed_cluster(self, Vector3(stream_x + rside * (stream_half - 0.08), 0.0, rz), rng, 5, 0.95)

	# Bank stones.
	var bank_mats := [WorldKit.rock_material(Color("7d756d")), WorldKit.rock_material(Color("5e585a")), WorldKit.rock_material(Color("928779"))]
	var i_bank := 0
	for i in 22:
		var bz := -16.0 + float(i) * 1.65 + rng.randf_range(-0.38, 0.38)
		var bside := -1.0 if i % 2 == 0 else 1.0
		if bside > 0.0 and bz > 1.7 and bz < 4.9:
			continue
		var size := rng.randf_range(0.18, 0.34)
		var bx := stream_x + bside * (stream_half + rng.randf_range(0.02, 0.28))
		WorldKit.boulder(self, Vector3(bx, 0.07, bz), Vector3(size, size * 0.55, size * 0.85), bank_mats[i_bank % 3], rng, false)
		i_bank += 1
	# Stepping stones emerging from the current.
	for rz in [-10.4, -6.1, -2.3, 0.5, 6.1, 9.4]:
		var rsize := rng.randf_range(0.14, 0.24)
		WorldKit.boulder(self, Vector3(stream_x + rng.randf_range(-0.9, 0.9), 0.045, float(rz)), Vector3(rsize, rsize * 0.5, rsize * 0.85), bank_mats[rng.randi_range(0, 2)], rng, false)

	# The five smooth stones waiting on the east bank.
	for sp in [Vector3(-7.62, 0.05, 2.5), Vector3(-7.42, 0.05, 2.85), Vector3(-7.25, 0.05, 3.2), Vector3(-7.48, 0.05, 3.6), Vector3(-7.3, 0.05, 3.95)]:
		SculptKit.add(self, SculptKit.sculpted_sphere(Vector3(0.11, 0.07, 0.095), 8, 12, SculptKit.lump(1.1, sp.z * 4.0)), stone_mat, sp, Vector3(0.0, sp.z * 60.0, 0.0), Vector3.ONE, "SmoothStone")

	# Pulsing refill ring on the ground.
	_ring_material = _glow_material(Color(0.52, 0.93, 0.84, 0.6), 1.0)
	_ring_material.albedo_color = Color(0.52, 0.93, 0.84, 0.6)
	var ring := BlockoutKit.torus(self, BROOK_CENTER + Vector3(0.0, 0.05, 0.0), BROOK_RADIUS - 0.07, BROOK_RADIUS + 0.07, _ring_material)
	ring.name = "BrookRing"
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Soft beacon so the player can find the brook from the far side of the arena.
	_beam_material = _glow_material(Color(0.55, 0.94, 0.88, 0.18), 1.0)
	_beam_material.albedo_color = Color(0.55, 0.94, 0.88, 0.18)
	var beam := BlockoutKit.cylinder(self, BROOK_CENTER + Vector3(0.0, 1.35, 0.0), 0.08, 0.16, 2.5, _beam_material)
	beam.name = "BrookBeacon"
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var beacon_tip := BlockoutKit.sphere(self, BROOK_CENTER + Vector3(0.0, 2.65, 0.0), Vector3(0.12, 0.12, 0.12), _beam_material)
	beacon_tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var label := Label3D.new()
	label.name = "BrookLabel"
	label.text = "ARROYO"
	label.font = load("res://assets/fonts/Inter.ttf") as Font
	label.font_size = 72
	label.pixel_size = 0.0011
	label.fixed_size = true
	label.modulate = Color("fff2dc")
	label.outline_size = 18
	label.outline_modulate = Color(0.07, 0.04, 0.06, 0.95)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = BROOK_CENTER + Vector3(0.0, 3.05, 0.0)
	label.no_depth_test = false
	add_child(label)


func _build_atmosphere() -> void:
	WorldKit.pollen(self, Vector3(0.0, 1.8, 0.0), Vector3(13.0, 1.4, 10.0), Color(1.0, 0.82, 0.6), 52, 0.06)
	WorldKit.pollen(self, Vector3(-2.0, 1.0, 3.0), Vector3(9.0, 0.6, 8.0), Color(0.96, 0.74, 0.52), 30, 0.045)


func _glow_material(color: Color, _unused_energy: float = 1.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

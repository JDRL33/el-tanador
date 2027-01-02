extends Node3D

## Act I — La Pradera. A playable, narrated tutorial: guide the flock, solve the
## drawbridge seal with the sling, drive off the wolf and receive Samuel's
## anointing. Progress is stored as stages 0..4 in StoryState.

enum ActState { PLAYING, DEFEAT, COMPLETE }

const PlayerScript := preload("res://scripts/game/third_person_player.gd")
const HudScript := preload("res://scripts/ui/story_hud.gd")
const SheepScript := preload("res://scripts/game/sheep.gd")
const WolfScript := preload("res://scripts/game/wolf.gd")
const SamuelScript := preload("res://scripts/game/samuel_model.gd")

const MAX_STONES := 5
const STONE_RADIUS := 0.11
const GRAVITY := 9.8
const CHARGE_LOCK_THRESHOLD := 0.35
const AIM_CONE_TOUCH_DEG := 11.0
const AIM_CONE_DESKTOP_DEG := 8.5
const PLAYER_HIT_RADIUS := 0.35

const BOUNDS_RADIUS := 22.0
const PLAYER_SPAWN := Vector3(0.9, 0.0, 6.4)
const FOLD_CENTER := Vector3(-2.6, 0.0, -2.8)
const FOLD_RADIUS := 3.0
const FOLD_SLOTS: Array[Vector3] = [
	Vector3(-3.8, 0.0, -3.4), Vector3(-2.7, 0.0, -3.8), Vector3(-1.5, 0.0, -3.5), Vector3(-3.8, 0.0, -2.2),
]
const SHEEP_SPAWNS: Array[Vector3] = [Vector3(0.4, 0.0, 4.3), Vector3(-1.1, 0.0, 3.9), Vector3(1.6, 0.0, 3.7)]
const BROOK_CENTER := Vector3(7.6, 0.0, 2.0)
const BROOK_REFILL_RADIUS := 2.3
const SEAL_POS := Vector3(5.2, 1.3, 0.8)
const BRIDGE_HINGE := Vector3(5.7, 0.06, 2.0)
const BRIDGE_RAISED_DEGREES := 52.0
const LAMB_FAR := Vector3(10.7, 0.0, 2.1)
const WOLF_SPAWN := Vector3(11.6, 0.0, -0.4)
const SAMUEL_SPOT := Vector3(-1.0, 0.0, -2.0)
const KNEEL_SPOT := Vector3(-1.7, 0.0, -0.4)

const NARRATION_DIR := "res://audio/narration/"
const ANOINTING_LINES := [
	{"text": "Y Jehová dijo a Samuel: «Llena tu cuerno de aceite, y ven; te enviaré a Isaí de Belén, porque de sus hijos me he provisto de rey».", "duration": 8.65, "audio": NARRATION_DIR + "anoint_1.wav"},
	{"text": "Cuando Samuel llegó, vio a Eliab y pensó: «Ciertamente este es el ungido».", "duration": 5.65, "audio": NARRATION_DIR + "anoint_2.wav"},
	{"text": "Pero Jehová le dijo: «No mires a su parecer, ni a lo grande de su estatura, porque yo lo desecho; porque Jehová no mira lo que mira el hombre: el hombre mira lo que está delante de sus ojos, pero Jehová mira el corazón».", "duration": 13.95, "audio": NARRATION_DIR + "anoint_3.wav"},
	{"text": "Entonces llamó a David, el menor, que apacentaba las ovejas. Y Jehová dijo: «Levántate y úngelo, porque este es».", "duration": 9.1, "audio": NARRATION_DIR + "anoint_4.wav"},
	{"text": "Y Samuel tomó el cuerno del aceite, y lo ungió en medio de sus hermanos; y desde aquel día en adelante el Espíritu de Jehová vino sobre David.", "duration": 9.4, "audio": NARRATION_DIR + "anoint_5.wav"},
]
const ANOINT_SHOT_DURATIONS: Array[float] = [8.65, 5.65, 13.95, 9.1, 9.4]

var _state: int = ActState.PLAYING
var _stage := 0
var _paused := false
var _in_cinematic := false
var _touch_mode := false
var _look_touch_index := -1
var _defeat_lock := false

var _player
var _hud
var _cinematic: CinematicDirector
var _sheep: Array = []
var _lamb
var _wolf
var _samuel

var _stones := MAX_STONES
var _active_stone: Dictionary = {}
var _stone_node: MeshInstance3D
var _stone_material: ShaderMaterial
var _pending_wolf_delay := -1.0
var _wolf_hits := 0
var _anoint_elapsed := 0.0
var _anoint_playing := false
var _anoint_horn_raised := false
var _anoint_clock_trigger := 32.7

var _bridge_hinge: Node3D
var _seal_node: Node3D
var _seal_glow: MeshInstance3D
var _rope_node: MeshInstance3D
var _seal_active := false
var _brook_ring_material: StandardMaterial3D
var _brook_ring: MeshInstance3D
var _elapsed := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 411
	_touch_mode = _detect_touch_mode()
	_stage = StoryState.stage if StoryState.scene_key == StoryState.SCENE_ACT1 else 0
	_stage = clampi(_stage, 0, StoryState.ACT1_FINAL_STAGE)

	_build_world()
	_build_player()
	_build_actors()
	_build_hud()
	_cinematic = CinematicDirector.new()
	_cinematic.name = "CinematicDirector"
	add_child(_cinematic)

	Audio.play_music("pasture_dawn")
	Audio.play_ambient("meadow")
	_hud.set_player_values(_player.health, _player.max_health)
	_hud.set_stones(_stones, MAX_STONES)
	_hud.set_boss_visible(false)
	_hud.set_reticle_visible(false)
	_hud.set_dash_ready(true)
	_hud.set_objective("ACTO I · LA PRADERA", "")

	_setup_stage()
	if _stage >= 4:
		_show_completed_state()


func _exit_tree() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back()


func _detect_touch_mode() -> bool:
	if OS.get_cmdline_user_args().has("--touch-ui"):
		return true
	if OS.has_feature("android") or OS.has_feature("ios"):
		return true
	return DisplayServer.is_touchscreen_available()


# --- World construction -----------------------------------------------------

func _build_world() -> void:
	var env := BlockoutKit.environment(
		Color("3f73b8"), Color("ffd9a8"), Color("3a4a38"), Color("f0b07c"),
		15.0, Color("b9b4e0"), 0.5, Color("ecc4a2"), 0.0028
	)
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.fog_sky_affect = 0.22
	BlockoutKit.add_world_environment(self, env)
	BlockoutKit.directional_light(self, Vector3(-22.0, 148.0, 0.0), Color("ffd7aa"), 1.16, true)
	BlockoutKit.directional_light(self, Vector3(-16.0, -34.0, 0.0), Color("7d8fe6"), 0.32, false)

	# Meadow floor.
	var grass := BlockoutKit.noisy_material(Color("6b9454"), 11, 0.018, 16.0)
	BlockoutKit.plane(self, Vector3(0.0, 0.0, -20.0), Vector2(150.0, 150.0), grass)
	var paths := _build_paths()

	# Rolling hills and far blue ridges.
	var hill_near := BlockoutKit.toon(Color("4f7752"), {"shadow_tint": Color(0.16, 0.24, 0.36), "rim_color": Color(1.0, 0.86, 0.58), "rim_strength": 0.22, "specular_strength": 0.0})
	var hill_mid := BlockoutKit.toon(Color("426a5d"), {"shadow_tint": Color(0.13, 0.2, 0.33), "rim_color": Color(1.0, 0.82, 0.58), "rim_strength": 0.2, "specular_strength": 0.0})
	var hill_far := BlockoutKit.toon(Color("4b6785"), {"shadow_tint": Color(0.14, 0.18, 0.32), "rim_color": Color(1.0, 0.8, 0.62), "rim_strength": 0.22, "specular_strength": 0.0})
	var hill_far2 := BlockoutKit.toon(Color("5d7a96"), {"shadow_tint": Color(0.18, 0.22, 0.38), "rim_color": Color(1.0, 0.84, 0.68), "rim_strength": 0.24, "specular_strength": 0.0})
	BlockoutKit.sphere(self, Vector3(-30.0, -6.0, -52.0), Vector3(42.0, 15.0, 16.0), hill_far2)
	BlockoutKit.sphere(self, Vector3(28.0, -7.0, -58.0), Vector3(48.0, 18.0, 17.0), hill_far2)
	BlockoutKit.sphere(self, Vector3(-5.0, -4.4, -44.0), Vector3(30.0, 10.0, 12.0), hill_far, Vector3(0.0, 8.0, 0.0))
	BlockoutKit.sphere(self, Vector3(-21.0, -2.6, -27.0), Vector3(20.0, 6.2, 10.0), hill_mid, Vector3(0.0, 20.0, 0.0))
	BlockoutKit.sphere(self, Vector3(22.0, -2.6, -28.0), Vector3(22.0, 6.6, 10.0), hill_mid, Vector3(0.0, -24.0, 0.0))
	BlockoutKit.sphere(self, Vector3(-16.5, -2.2, -17.0), Vector3(13.0, 4.4, 8.0), hill_near, Vector3(0.0, 34.0, 0.0))
	BlockoutKit.sphere(self, Vector3(19.5, -2.2, -15.5), Vector3(14.0, 4.6, 8.0), hill_near, Vector3(0.0, -30.0, 0.0))
	BlockoutKit.sphere(self, Vector3(-25.0, -2.0, 9.0), Vector3(15.0, 4.6, 9.0), hill_near, Vector3(0.0, 50.0, 0.0))
	BlockoutKit.sphere(self, Vector3(24.5, -1.9, 10.0), Vector3(15.0, 4.2, 9.0), hill_near, Vector3(0.0, -40.0, 0.0))

	# Painterly clouds over the hills.
	WorldKit.cloud(self, Vector3(-42.0, 34.0, -88.0), 3.0, Color("f5dfcf"), 1)
	WorldKit.cloud(self, Vector3(24.0, 29.0, -80.0), 2.5, Color("efd2c2"), 2)
	WorldKit.cloud(self, Vector3(-4.0, 40.0, -104.0), 3.4, Color("f8e5d4"), 3)
	WorldKit.cloud(self, Vector3(58.0, 35.0, -92.0), 2.8, Color("eed0be"), 4)
	WorldKit.cloud(self, Vector3(-70.0, 31.0, -84.0), 2.3, Color("f1d4c4"), 5)

	_build_brook_and_bridge()
	_build_fold()
	_build_trees_and_rocks()
	_build_meadow_details(paths)

	# Drifting sunlit pollen.
	WorldKit.pollen(self, Vector3(0.0, 1.6, 1.0), Vector3(15.0, 1.3, 13.0), Color(1.0, 0.9, 0.66), 48, 0.055)


func _build_paths() -> Array:
	var dirt := BlockoutKit.toon(Color("967553"), {
		"shadow_tint": Color(0.36, 0.3, 0.4), "rim_strength": 0.06, "specular_strength": 0.02,
		"ambient_boost": 0.1, "pattern_strength": 0.08, "pattern_scale": 22.0, "pattern_color": Color("826446"),
	})
	var paths := [
		[Vector3(1.05, 0.0, 7.6), Vector3(0.65, 0.0, 5.4), Vector3(0.05, 0.0, 3.2), Vector3(-0.75, 0.0, 1.5), Vector3(-1.65, 0.0, 0.45), Vector3(-2.55, 0.0, -0.2)],
		[Vector3(0.05, 0.0, 3.2), Vector3(1.45, 0.0, 3.05), Vector3(2.9, 0.0, 3.25), Vector3(4.2, 0.0, 2.95), Vector3(4.95, 0.0, 2.35)],
	]
	for path in paths:
		var pts: Array = []
		var radii: Array = []
		for i in path.size():
			var p: Vector3 = path[i]
			pts.append(Vector3(p.x, 0.012, p.z))
			var w := 0.46 + 0.07 * sin(float(i) * 1.7)
			radii.append(Vector2(0.012, w))
		SculptKit.add(self, SculptKit.tube(pts, radii, 14, true, Vector3.UP), dirt, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "DirtPath")
	return paths


func _is_meadow_clear(pos: Vector3, paths: Array) -> bool:
	if pos.x > 5.85 and pos.x < 10.05:
		return false
	if Vector2(pos.x - FOLD_CENTER.x, pos.z - FOLD_CENTER.z).length() < 3.5:
		return false
	for path in paths:
		for i in path.size() - 1:
			if Ballistics.distance_point_to_segment(Vector3(pos.x, 0.0, pos.z), path[i], path[i + 1]) < 0.74:
				return false
	return true


func _build_brook_and_bridge() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7331
	# Flowing stream (arroyo) crossing the meadow from north to south.
	var stream_x := 7.95
	var stream_half := 1.75
	var water_mat := BlockoutKit.water({"flow_speed": 0.2, "alpha": 0.94, "wave_scale": 26.0, "foam_width": 0.12, "sparkle": 0.65})
	var water := BlockoutKit.plane(self, Vector3(stream_x, 0.048, 2.0), Vector2(stream_half * 2.0, 44.0), water_mat)
	water.name = "BrookWater"
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Muddy, pebbled banks along both sides of the stream.
	var bank_mat := BlockoutKit.toon(Color("6f5a45"), {
		"shadow_tint": Color(0.24, 0.22, 0.34), "rim_strength": 0.08, "specular_strength": 0.03,
		"pattern_strength": 0.14, "pattern_scale": 38.0, "pattern_color": Color("5c4937"),
	})
	for side in [-1.0, 1.0]:
		var sd: float = float(side)
		var bx := stream_x + sd * (stream_half + 0.13)
		SculptKit.add(self, SculptKit.tube([
			Vector3(bx, 0.006, -19.0), Vector3(bx + 0.04 * sd, 0.006, -7.0), Vector3(bx - 0.03 * sd, 0.006, 5.0), Vector3(bx + 0.02 * sd, 0.006, 23.0),
		], [Vector2(0.014, 0.34), Vector2(0.014, 0.4), Vector2(0.014, 0.38), Vector2(0.014, 0.32)], 10, true, Vector3.UP), bank_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "StreamBank")

	# Boulders lining both banks (the bridge crossing stays clear).
	var bank_mats := [WorldKit.rock_material(Color("8e867a")), WorldKit.rock_material(Color("6e6866")), WorldKit.rock_material(Color("a39988"))]
	var i_bank := 0
	for i in 24:
		var bz := -16.0 + float(i) * 1.62 + rng.randf_range(-0.38, 0.38)
		if absf(bz - 2.0) < 1.55:
			continue
		var bside := -1.0 if i % 2 == 0 else 1.0
		var size := rng.randf_range(0.2, 0.36)
		var bx := stream_x + bside * (stream_half + rng.randf_range(0.02, 0.26))
		WorldKit.boulder(self, Vector3(bx, 0.07, bz), Vector3(size, size * 0.55, size * 0.85), bank_mats[i_bank % 3], rng, false)
		i_bank += 1
	# A few stepping stones emerging from the current.
	for rz in [-9.6, -6.1, -2.9, 0.3, 5.1, 8.2, 11.6]:
		var rsize := rng.randf_range(0.16, 0.27)
		WorldKit.boulder(self, Vector3(stream_x + rng.randf_range(-1.05, 1.05), 0.045, float(rz)), Vector3(rsize, rsize * 0.5, rsize * 0.85), bank_mats[rng.randi_range(0, 2)], rng, false)

	# Reeds and cattails growing along the shallow edges.
	for spot in [[-1.0, -2.6], [-1.0, 0.45], [-1.0, 4.7], [-1.0, 7.6], [1.0, -3.3], [1.0, -0.4], [1.0, 4.9], [1.0, 8.1], [-1.0, -8.4], [1.0, -8.9]]:
		var rside: float = float(spot[0])
		var rz: float = float(spot[1])
		WorldKit.reed_cluster(self, Vector3(stream_x + rside * (stream_half - 0.1), 0.0, rz), rng, 5, 0.95)

	# Five smooth pale stones resting on the west bank.
	var stone_mat := BlockoutKit.toon(Color("efe3cd"), {"shadow_tint": Color(0.5, 0.46, 0.6), "rim_color": Color(1.0, 0.93, 0.78), "rim_strength": 0.36, "specular_strength": 0.2})
	for sp in [Vector3(6.42, 0.05, 1.35), Vector3(6.28, 0.05, 1.72), Vector3(6.5, 0.05, 2.05), Vector3(6.32, 0.05, 2.42), Vector3(6.56, 0.05, 2.72)]:
		SculptKit.add(self, SculptKit.sculpted_sphere(Vector3(0.12, 0.075, 0.1), 7, 12, SculptKit.lump(1.12, sp.x * 3.0 + sp.z)), stone_mat, sp, Vector3(0.0, sp.x * 70.0, 0.0), Vector3.ONE, "SmoothStone")

	# Gameplay refill ring and floating label.
	_brook_ring_material = BlockoutKit.unshaded(Color(0.55, 0.93, 0.86), 0.4)
	_brook_ring = BlockoutKit.torus(self, BROOK_CENTER + Vector3(0.0, 0.07, 0.0), BROOK_REFILL_RADIUS - 0.045, BROOK_REFILL_RADIUS + 0.045, _brook_ring_material)
	_brook_ring.name = "BrookRing"
	_brook_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var label := Label3D.new()
	label.name = "BrookLabel"
	label.text = "ARROYO"
	label.font = load("res://assets/fonts/Inter.ttf") as Font
	label.font_size = 72
	label.pixel_size = 0.0011
	label.fixed_size = true
	label.modulate = Color("fff2dc")
	label.outline_size = 18
	label.outline_modulate = Color(0.06, 0.07, 0.09, 0.95)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(stream_x, 3.1, 2.0)
	add_child(label)

	# Carved post holding the clay seal.
	var wood := BlockoutKit.toon(Color("7a5435"), {"shadow_tint": Color(0.26, 0.22, 0.38), "rim_color": Color(1.0, 0.76, 0.48), "rim_strength": 0.36, "specular_strength": 0.1, "outline": 0.008})
	var wood_dark := BlockoutKit.toon(Color("553a28"), {"shadow_tint": Color(0.2, 0.16, 0.3), "rim_strength": 0.3, "specular_strength": 0.08, "outline": 0.007})
	var post_base := Vector3(5.2, 0.0, 0.68)
	SculptKit.add(self, SculptKit.sculpted_sphere(Vector3(0.3, 0.16, 0.3), 8, 14), WorldKit.rock_material(Color("8a8176")), post_base + Vector3(0.0, 0.06, 0.0), Vector3.ZERO, Vector3.ONE, "SealBase")
	SculptKit.add(self, SculptKit.vertical_loft([
		{"y": 0.0, "rx": 0.13, "rz": 0.13}, {"y": 0.6, "rx": 0.105, "rz": 0.105}, {"y": 1.06, "rx": 0.12, "rz": 0.12},
	], 14, false, true), wood_dark, post_base, Vector3.ZERO, Vector3.ONE, "SealPost")
	SculptKit.add(self, SculptKit.tube([Vector3(5.2, 0.95, 0.68), Vector3(5.2, 1.16, 0.74), Vector3(5.2, 1.26, 0.8)], [0.07, 0.06, 0.05], 9, true, Vector3.UP), wood, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SealArm")
	SculptKit.add(self, SculptKit.band(5.2, 0.98, 0.68, 0.135, 0.135, 0.035, 0.018, 16, 2.0), BlockoutKit.toon(Color("c89a4d"), {"shadow_tint": Color(0.4, 0.26, 0.22), "rim_strength": 0.5, "specular_strength": 0.6, "shininess": 30.0}), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SealPostBand")

	_seal_node = Node3D.new()
	_seal_node.name = "BridgeSeal"
	_seal_node.position = SEAL_POS
	_seal_node.rotation.y = -0.95
	add_child(_seal_node)
	var clay := BlockoutKit.toon(Color("c06a38"), {"shadow_tint": Color(0.4, 0.22, 0.28), "rim_color": Color(1.0, 0.8, 0.52), "rim_strength": 0.42, "specular_strength": 0.16, "outline": 0.008})
	var seal_gold := BlockoutKit.toon(Color("e6b55b"), {"shadow_tint": Color(0.5, 0.34, 0.26), "rim_color": Color(1.0, 0.92, 0.66), "rim_strength": 0.52, "specular_strength": 0.55, "shininess": 28.0})
	var lump_clay := SculptKit.lump(1.1, 3.3)
	SculptKit.add(_seal_node, SculptKit.sculpted_sphere(Vector3(0.235, 0.235, 0.075), 14, 24, lump_clay), clay, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SealDisc")
	BlockoutKit.torus(_seal_node, Vector3(0.0, 0.0, 0.066), 0.15, 0.192, seal_gold, Vector3(90.0, 0.0, 0.0))
	BlockoutKit.torus(_seal_node, Vector3(0.0, 0.0, 0.066), 0.238, 0.27, seal_gold, Vector3(90.0, 0.0, 0.0))
	# Spiral glyph on the clay face.
	var glyph_pts: Array = []
	for i in 22:
		var t := float(i) / 21.0
		var a := t * TAU * 1.75
		var rr := 0.135 * (1.0 - t * 0.82)
		glyph_pts.append(Vector3(cos(a) * rr, sin(a) * rr, 0.078))
	SculptKit.add(_seal_node, SculptKit.tube(glyph_pts, 0.014, 6, true, Vector3(0.0, 0.0, 1.0)), seal_gold, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SealGlyph")
	_seal_glow = BlockoutKit.sphere(_seal_node, Vector3.ZERO, Vector3(0.4, 0.4, 0.4), BlockoutKit.unshaded(Color("ffe08a"), 0.16))
	_seal_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seal_node.visible = false

	# Wooden plank bridge lying hidden under the brook until the seal breaks.
	_bridge_hinge = Node3D.new()
	_bridge_hinge.name = "BridgeHinge"
	_bridge_hinge.position = BRIDGE_HINGE + Vector3(0.0, -0.72, 0.0)
	add_child(_bridge_hinge)
	for i in 8:
		var px := 0.35 + float(i) * 0.6
		var plank := BlockoutKit.box(_bridge_hinge, Vector3(px, 0.0, 0.0), Vector3(0.52, 0.085, 1.34), wood if i % 3 != 1 else wood_dark, Vector3(rng.randf_range(-1.2, 1.2), rng.randf_range(-1.2, 1.2), 0.0))
		plank.name = "Plank%d" % i
	for side in [-1.0, 1.0]:
		BlockoutKit.box(_bridge_hinge, Vector3(2.4, -0.1, side * 0.48), Vector3(4.95, 0.13, 0.15), wood_dark)
		for px in [0.22, 2.4, 4.58]:
			BlockoutKit.cylinder(_bridge_hinge, Vector3(px, 0.3, side * 0.62), 0.055, 0.07, 0.72, wood_dark)
			BlockoutKit.sphere(_bridge_hinge, Vector3(px, 0.68, side * 0.62), Vector3(0.085, 0.085, 0.085), wood)
		var rail_pts: Array = []
		for k in 13:
			var x := 0.22 + 4.36 * float(k) / 12.0
			var sag := 0.1 * sin((float(k) / 12.0) * PI)
			rail_pts.append(Vector3(x, 0.52 - sag, side * 0.635))
		SculptKit.add(_bridge_hinge, SculptKit.tube(rail_pts, 0.028, 7, true, Vector3.UP), BlockoutKit.toon(Color("b79b6d"), {"rim_strength": 0.3, "specular_strength": 0.08, "outline": 0.006}), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "BridgeRail")
	var rope_pts := [Vector3(5.2, 1.22, 0.78), Vector3(5.42, 1.02, 1.04), Vector3(5.62, 0.72, 1.3), Vector3(5.82, 0.48, 1.46)]
	_rope_node = SculptKit.add(self, SculptKit.tube(rope_pts, 0.026, 7, true, Vector3.UP), BlockoutKit.toon(Color("b79b6d"), {"rim_strength": 0.3, "specular_strength": 0.08}), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "BridgeRope")
	_rope_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rope_node.visible = false


func _build_fold() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 912
	var stone_a := BlockoutKit.toon(Color("9b9283"), {"shadow_tint": Color(0.32, 0.32, 0.48), "rim_color": Color(1.0, 0.86, 0.64), "rim_strength": 0.3, "specular_strength": 0.08, "outline": 0.011, "outline_color": Color("221d24")})
	var stone_b := BlockoutKit.toon(Color("7e766c"), {"shadow_tint": Color(0.26, 0.26, 0.42), "rim_color": Color(1.0, 0.82, 0.6), "rim_strength": 0.28, "specular_strength": 0.08})
	var stone_cap := BlockoutKit.toon(Color("b2a995"), {"shadow_tint": Color(0.38, 0.36, 0.5), "rim_color": Color(1.0, 0.9, 0.7), "rim_strength": 0.34, "specular_strength": 0.1})
	var wood := BlockoutKit.toon(Color("7a5435"), {"shadow_tint": Color(0.26, 0.22, 0.38), "rim_color": Color(1.0, 0.76, 0.48), "rim_strength": 0.36, "specular_strength": 0.1, "outline": 0.008})
	var wood_dark := BlockoutKit.toon(Color("553a28"), {"shadow_tint": Color(0.2, 0.16, 0.3), "rim_strength": 0.3, "specular_strength": 0.08, "outline": 0.007})
	var hay := BlockoutKit.toon(Color("d8ae5c"), {"shadow_tint": Color(0.46, 0.34, 0.34), "rim_color": Color(1.0, 0.9, 0.62), "rim_strength": 0.36, "specular_strength": 0.04, "pattern_strength": 0.22, "pattern_scale": 22.0, "pattern_color": Color("b58a42"), "outline": 0.009})
	var hay_dark := BlockoutKit.toon(Color("b38a44"), {"shadow_tint": Color(0.4, 0.3, 0.32), "rim_strength": 0.3, "specular_strength": 0.04})
	var bronze := BlockoutKit.toon(Color("c89a4d"), {"shadow_tint": Color(0.4, 0.26, 0.22), "rim_color": Color(1.0, 0.9, 0.65), "rim_strength": 0.5, "specular_strength": 0.6, "shininess": 30.0, "metallic_tint": 0.4})

	# Dry-stone wall ring (open at the south gate, theta = 0 is +Z).
	var arc0 := deg_to_rad(33.0)
	var arc1 := deg_to_rad(327.0)
	var wall_sections := [
		{"y": 0.0, "rx": 3.08, "rz": 3.08, "fold": 0.012, "folds": 13, "phase": -0.2, "n": 2.03},
		{"y": 0.34, "rx": 3.07, "rz": 3.07, "fold": 0.012, "folds": 13, "phase": -0.2, "n": 2.03},
		{"y": 0.68, "rx": 3.03, "rz": 3.03, "fold": 0.01, "folds": 13, "phase": -0.2, "n": 2.03},
		{"y": 0.84, "rx": 2.96, "rz": 2.96, "fold": 0.008, "folds": 13, "phase": -0.2, "n": 2.03},
	]
	SculptKit.add(self, SculptKit.arc_loft(wall_sections, arc0, arc1, 60), stone_a, FOLD_CENTER, Vector3.ZERO, Vector3.ONE, "FoldWall")
	# Rounded cap stones along the top.
	var cap_pts: Array = []
	for i in 61:
		var theta := lerpf(arc0, arc1, float(i) / 60.0)
		var rad := 2.98 + 0.035 * sin(theta * 13.0 - 0.2) + 0.02 * sin(theta * 5.0 + 1.0)
		cap_pts.append(FOLD_CENTER + Vector3(sin(theta) * rad, 0.9 + 0.025 * sin(theta * 9.0), cos(theta) * rad))
	SculptKit.add(self, SculptKit.tube(cap_pts, 0.115, 10, true, Vector3.UP), stone_cap, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "FoldCap")
	# Protruding accent stones for a hand-built look.
	for k in 14:
		var theta := lerpf(arc0 + 0.08, arc1 - 0.08, (float(k) + 0.5) / 14.0)
		var wy := 0.26 + 0.24 * (0.5 + 0.5 * sin(float(k) * 2.3))
		var rr := 3.085
		var wp := FOLD_CENTER + Vector3(sin(theta) * rr, wy, cos(theta) * rr)
		SculptKit.add(self, SculptKit.sculpted_sphere(Vector3(0.25, 0.14, 0.1), 8, 14, SculptKit.lump(1.15, float(k))), stone_b if k % 2 == 0 else stone_a, wp, Vector3(0.0, rad_to_deg(theta), 0.0), Vector3.ONE, "WallStone%d" % k)
	# A second lower course of edge stones.
	for k in 10:
		var theta := lerpf(arc0 + 0.15, arc1 - 0.15, float(k) / 9.0)
		var wp := FOLD_CENTER + Vector3(sin(theta) * 2.82, 0.08, cos(theta) * 2.82)
		SculptKit.add(self, SculptKit.sculpted_sphere(Vector3(0.2, 0.12, 0.16), 7, 12, SculptKit.lump(1.18, float(k) + 5.0)), stone_b, wp, Vector3(0.0, rad_to_deg(theta), 0.0), Vector3.ONE, "WallFoot%d" % k)

	# Gate posts, crossbeam and warm lantern.
	var gate_z := 2.88
	for side in [-1.0, 1.0]:
		var sd: float = float(side)
		var post_pos := FOLD_CENTER + Vector3(sd * 1.28, 0.0, gate_z)
		SculptKit.add(self, SculptKit.sculpted_sphere(Vector3(0.24, 0.17, 0.24), 8, 14, SculptKit.lump(1.14, sd + 2.0)), stone_b, post_pos + Vector3(0.0, 0.04, 0.0), Vector3.ZERO, Vector3.ONE, "GateStone")
		SculptKit.add(self, SculptKit.vertical_loft([
			{"y": 0.0, "rx": 0.135, "rz": 0.135}, {"y": 1.0, "rx": 0.11, "rz": 0.11}, {"y": 1.95, "rx": 0.135, "rz": 0.135},
		], 14, false, true), wood_dark, post_pos, Vector3.ZERO, Vector3.ONE, "GatePost")
		SculptKit.add(self, SculptKit.sculpted_sphere(Vector3(0.15, 0.11, 0.15), 8, 12), bronze, post_pos + Vector3(0.0, 1.98, 0.0), Vector3.ZERO, Vector3.ONE, "GateFinial")
		# Half-open slatted wooden gate leaf.
		var leaf := Node3D.new()
		leaf.name = "GateLeaf"
		leaf.position = post_pos + Vector3(-sd * 0.06, 0.72, 0.08)
		leaf.rotation_degrees.y = -sd * 64.0
		add_child(leaf)
		for s in 5:
			var slat_x := -sd * (0.12 + float(s) * 0.22)
			BlockoutKit.box(leaf, Vector3(slat_x, 0.02, 0.0), Vector3(0.07, 0.92, 0.05), wood if s % 2 == 0 else wood_dark, Vector3(0.0, 0.0, sin(float(s) * 0.9) * 2.0))
		BlockoutKit.box(leaf, Vector3(-sd * 0.56, 0.28, 0.028), Vector3(1.02, 0.075, 0.05), wood_dark)
		BlockoutKit.box(leaf, Vector3(-sd * 0.56, -0.25, 0.028), Vector3(1.02, 0.075, 0.05), wood_dark)
	SculptKit.add(self, SculptKit.tube([
		FOLD_CENTER + Vector3(-1.5, 2.02, gate_z), FOLD_CENTER + Vector3(0.0, 2.14, gate_z), FOLD_CENTER + Vector3(1.5, 2.02, gate_z),
	], [0.075, 0.09, 0.075], 10, true, Vector3.UP), wood_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "GateBeam")
	var lantern_pos := FOLD_CENTER + Vector3(0.0, 1.6, gate_z + 0.04)
	SculptKit.add(self, SculptKit.tube([FOLD_CENTER + Vector3(0.0, 2.1, gate_z), lantern_pos + Vector3(0.0, 0.2, 0.0)], 0.016, 6, true, Vector3.UP), wood_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "LanternChain")
	var lantern_glow := BlockoutKit.toon(Color("ffd890"), {"rim_strength": 0.0, "emission_color": Color("ffbe66"), "emission_strength": 2.4})
	SculptKit.add(self, SculptKit.sculpted_sphere(Vector3(0.11, 0.15, 0.11), 9, 14), lantern_glow, lantern_pos, Vector3.ZERO, Vector3.ONE, "LanternGlow")
	BlockoutKit.torus(self, lantern_pos, 0.12, 0.155, bronze, Vector3(0.0, 0.0, 0.0))
	BlockoutKit.cylinder(self, lantern_pos + Vector3(0.0, 0.18, 0.0), 0.02, 0.15, 0.1, bronze)
	var lantern_light := OmniLight3D.new()
	lantern_light.light_color = Color("ffc27a")
	lantern_light.light_energy = 0.7
	lantern_light.omni_range = 4.5
	lantern_light.position = lantern_pos + Vector3(0.0, -0.05, 0.15)
	add_child(lantern_light)

	# Thatched shelter inside the fold.
	var shelter_pos := FOLD_CENTER + Vector3(-0.9, 0.0, -2.55)
	for sx in [-0.85, 0.85]:
		for sz in [-0.55, 0.55]:
			SculptKit.add(self, SculptKit.vertical_loft([
				{"y": 0.0, "rx": 0.06, "rz": 0.06}, {"y": 1.65, "rx": 0.05, "rz": 0.05},
			], 10, false, true), wood_dark, shelter_pos + Vector3(sx, 0.0, sz), Vector3.ZERO, Vector3.ONE, "ShelterPost")
	# Woven back mat and side rail.
	BlockoutKit.box(self, shelter_pos + Vector3(0.0, 0.85, -0.6), Vector3(1.75, 1.2, 0.06), BlockoutKit.toon(Color("9a7448"), {"shadow_tint": Color(0.34, 0.26, 0.36), "rim_strength": 0.24, "pattern_strength": 0.25, "pattern_scale": 26.0, "pattern_color": Color("7c5a36")}), Vector3(0.0, 0.0, 0.0))
	var roof_pos := shelter_pos + Vector3(0.0, 1.95, 0.02)
	SculptKit.add(self, SculptKit.sculpted_sphere(Vector3(1.3, 0.36, 0.96), 12, 22, SculptKit.lump(1.16, 7.7)), hay, roof_pos, Vector3(-4.0, 0.0, 0.0), Vector3.ONE, "ThatchRoof")
	SculptKit.add(self, SculptKit.tube([shelter_pos + Vector3(-1.22, 2.22, 0.05), shelter_pos + Vector3(0.0, 2.3, 0.05), shelter_pos + Vector3(1.22, 2.22, 0.05)], 0.085, 9, true, Vector3.UP), hay_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "RoofRidge")
	SculptKit.add(self, SculptKit.tube([shelter_pos + Vector3(-1.15, 1.72, 0.95), shelter_pos + Vector3(0.0, 1.66, 1.04), shelter_pos + Vector3(1.15, 1.72, 0.95)], 0.07, 8, true, Vector3.UP), hay_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "RoofFringe")

	# Hay bales and feed trough.
	var hay_secs := [{"y": 0.0, "rx": 0.34, "rz": 0.26, "n": 3.0}, {"y": 0.44, "rx": 0.34, "rz": 0.26, "n": 3.0}]
	SculptKit.add(self, SculptKit.vertical_loft(hay_secs, 16, true, true), hay, FOLD_CENTER + Vector3(0.72, 0.0, -2.6), Vector3(0.0, 22.0, 0.0), Vector3.ONE, "HayBaleA")
	SculptKit.add(self, SculptKit.vertical_loft(hay_secs, 16, true, true), hay, FOLD_CENTER + Vector3(1.2, 0.0, -2.25), Vector3(0.0, -18.0, 0.0), Vector3.ONE, "HayBaleB")
	SculptKit.add(self, SculptKit.vertical_loft(hay_secs, 16, true, true), hay, FOLD_CENTER + Vector3(0.95, 0.44, -2.42), Vector3(0.0, 4.0, 0.0), Vector3.ONE, "HayBaleC")
	for b in 3:
		var bpos := [Vector3(0.72, 0.22, -2.6), Vector3(1.2, 0.22, -2.25), Vector3(0.95, 0.66, -2.42)][b] as Vector3
		SculptKit.add(self, SculptKit.band(0.0, 0.0, 0.0, 0.35, 0.27, 0.022, 0.014, 16, 3.0), hay_dark, FOLD_CENTER + bpos, Vector3(0.0, 22.0 - float(b) * 12.0, 0.0), Vector3.ONE, "HayTwine%d" % b)
	var trough_pos := FOLD_CENTER + Vector3(1.65, 0.0, -0.95)
	BlockoutKit.box(self, trough_pos + Vector3(0.0, 0.32, 0.0), Vector3(0.95, 0.28, 0.42), wood, Vector3(0.0, 28.0, 0.0))
	BlockoutKit.box(self, trough_pos + Vector3(0.0, 0.47, 0.0), Vector3(0.82, 0.04, 0.3), BlockoutKit.toon(Color("3a271c"), {"rim_strength": 0.1, "specular_strength": 0.05}), Vector3(0.0, 28.0, 0.0))
	for s in [-1.0, 1.0]:
		BlockoutKit.box(self, trough_pos + Vector3(s * 0.32 * cos(deg_to_rad(28.0)), 0.1, s * -0.32 * sin(deg_to_rad(28.0))), Vector3(0.09, 0.22, 0.44), wood_dark, Vector3(0.0, 28.0, 0.0))


func _build_trees_and_rocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 208
	# Hand-placed sculpted trees: oaks, poplars and silver-green olives.
	WorldKit.tree(self, Vector3(-7.8, 0.0, -8.2), 1.08, 0, rng)
	WorldKit.tree(self, Vector3(12.9, 0.0, -6.4), 1.02, 0, rng)
	WorldKit.tree(self, Vector3(5.4, 0.0, 12.8), 0.98, 0, rng)
	WorldKit.tree(self, Vector3(-14.4, 0.0, 10.6), 1.0, 0, rng)
	WorldKit.tree(self, Vector3(12.2, 0.0, 9.4), 0.98, 2, rng)
	WorldKit.tree(self, Vector3(-11.8, 0.0, 2.8), 0.92, 2, rng)
	WorldKit.tree(self, Vector3(-6.6, 0.0, 9.8), 0.86, 2, rng)
	WorldKit.tree(self, Vector3(-15.4, 0.0, -4.2), 1.08, 1, rng)
	WorldKit.tree(self, Vector3(15.6, 0.0, 2.0), 1.04, 1, rng)
	WorldKit.tree(self, Vector3(2.8, 0.0, -14.0), 1.06, 1, rng)

	# Bushes tucked around trees, the fold and the brook.
	var bushes := [
		[Vector3(-6.9, 0.0, -4.0), 1.0, 0], [Vector3(-0.4, 0.0, -6.9), 0.9, 1], [Vector3(4.6, 0.0, -6.3), 0.95, 0],
		[Vector3(11.4, 0.0, 5.5), 0.85, 1], [Vector3(-8.7, 0.0, 12.3), 1.0, 0], [Vector3(3.0, 0.0, 10.2), 0.85, 1],
		[Vector3(10.6, 0.0, -3.7), 0.9, 0], [Vector3(-12.6, 0.0, -1.4), 0.95, 1], [Vector3(14.0, 0.0, -1.0), 0.9, 1],
	]
	for b in bushes:
		WorldKit.bush(self, b[0], float(b[1]), rng, int(b[2]))

	# Sculpted boulders.
	var rock_mats := [WorldKit.rock_material(Color("8f8072")), WorldKit.rock_material(Color("756c66")), WorldKit.rock_material(Color("a1937f"))]
	var rocks := [
		[Vector3(-8.4, 0.22, 8.2), Vector3(1.05, 0.6, 0.85)], [Vector3(3.7, 0.18, -9.5), Vector3(0.95, 0.55, 0.8)],
		[Vector3(-10.9, 0.22, -6.0), Vector3(1.0, 0.58, 0.82)], [Vector3(13.1, 0.22, 5.1), Vector3(0.95, 0.55, 0.8)],
		[Vector3(-5.3, 0.16, 11.3), Vector3(0.78, 0.44, 0.64)], [Vector3(8.5, 0.16, 11.0), Vector3(0.72, 0.4, 0.6)],
		[Vector3(15.2, 0.2, -3.2), Vector3(0.9, 0.52, 0.76)], [Vector3(-14.6, 0.2, 0.8), Vector3(0.9, 0.54, 0.78)],
		[Vector3(-4.4, 0.14, -10.2), Vector3(0.68, 0.38, 0.56)], [Vector3(9.0, 0.14, -10.6), Vector3(0.7, 0.4, 0.58)],
	]
	for i in rocks.size():
		var rd: Array = rocks[i]
		WorldKit.boulder(self, rd[0], rd[1], rock_mats[i % 3], rng, i % 2 == 0)


func _build_meadow_details(paths: Array) -> void:
	WorldKit.grass_field(self, Vector3.ZERO, 3.4, 22.0, 1050, 23, func(pos: Vector3) -> bool: return _is_meadow_clear(pos, paths))
	WorldKit.flower_field(self, Vector3.ZERO, 4.6, 20.0, 72, 51, func(pos: Vector3) -> bool: return _is_meadow_clear(pos, paths))
	# A little grass inside the fold for a lived-in look.
	WorldKit.grass_field(self, FOLD_CENTER, 0.7, 2.65, 80, 71, func(pos: Vector3) -> bool:
		if pos.distance_to(FOLD_CENTER + Vector3(-0.9, 0.0, -2.55)) < 1.35:
			return false
		if pos.distance_to(FOLD_CENTER + Vector3(1.0, 0.0, -2.4)) < 1.1:
			return false
		return true
	)


# --- Actors and HUD ---------------------------------------------------------

func _build_player() -> void:
	_player = PlayerScript.new()
	_player.name = "Player"
	_player.position = PLAYER_SPAWN
	_player.touch_mode = _touch_mode
	_player.bounds_center = Vector3(0.0, 0.0, 0.0)
	_player.bounds_radius = BOUNDS_RADIUS
	_player.camera_yaw = 0.0
	_player.camera_pitch = 0.1
	add_child(_player)
	_player.sling_released.connect(_on_sling_released)
	_player.damaged.connect(_on_player_damaged)
	_player.died.connect(_on_player_died)
	_player.interact_pressed.connect(_on_interact_pressed)
	_player.dash_started.connect(func() -> void: _hud.set_dash_ready(false))


func _build_actors() -> void:
	for i in 3:
		var sheep = SheepScript.new()
		sheep.name = "Sheep%d" % (i + 1)
		sheep.is_lamb = false
		sheep.position = SHEEP_SPAWNS[i]
		sheep.home_center = SHEEP_SPAWNS[i]
		add_child(sheep)
		_sheep.append(sheep)

	_lamb = SheepScript.new()
	_lamb.name = "Lamb"
	_lamb.is_lamb = true
	_lamb.position = LAMB_FAR
	_lamb.home_center = LAMB_FAR
	add_child(_lamb)

	_samuel = SamuelScript.new()
	_samuel.name = "Samuel"
	_samuel.position = SAMUEL_SPOT
	_samuel.rotation.y = atan2(KNEEL_SPOT.x - SAMUEL_SPOT.x, KNEEL_SPOT.z - SAMUEL_SPOT.z)
	_samuel.visible = false
	add_child(_samuel)


func _build_hud() -> void:
	_hud = HudScript.new()
	_hud.name = "StoryHud"
	add_child(_hud)
	_hud.set_touch_mode(_touch_mode)
	_hud.set_boss_visible(false)
	_hud.set_reticle_visible(false)
	_hud.move_changed.connect(_on_move_changed)
	_hud.sling_pressed.connect(_on_sling_pressed)
	_hud.sling_released.connect(_on_sling_released_ui)
	_hud.dash_pressed.connect(_on_dash_pressed)
	_hud.interact_pressed.connect(_on_interact_pressed)
	_hud.pause_pressed.connect(_pause_game)
	_hud.overlay_primary_pressed.connect(_on_overlay_primary_pressed)
	_hud.overlay_secondary_pressed.connect(_on_overlay_secondary_pressed)


func _setup_stage() -> void:
	# Start from a clean, deterministic stage state.
	for i in _sheep.size():
		_sheep[i].penned = false
		_sheep[i].pen_target = Vector3.ZERO
		_sheep[i].position = SHEEP_SPAWNS[i]
		_sheep[i].home_center = SHEEP_SPAWNS[i]
	_lamb.penned = false
	_lamb._follow_target = null
	_lamb._follow_left = 0.0
	_lamb.position = LAMB_FAR
	_lamb.home_center = LAMB_FAR
	_seal_active = false
	_seal_node.visible = false
	_rope_node.visible = false
	_bridge_hinge.rotation_degrees.z = 0.0
	_bridge_hinge.position = BRIDGE_HINGE + Vector3(0.0, -0.72, 0.0)
	_pending_wolf_delay = -1.0
	_remove_wolf()
	_samuel.visible = false
	_player.position = PLAYER_SPAWN
	_player.global_position = PLAYER_SPAWN
	_player.restore_full_health()
	_stones = MAX_STONES
	_hud.set_stones(_stones, MAX_STONES)
	_player.set_touch_move(Vector2.ZERO)
	_player.input_enabled = true
	_state = ActState.PLAYING
	_in_cinematic = false
	_paused = false

	if _stage >= 1:
		for i in 3:
			_pen_sheep(_sheep[i], FOLD_SLOTS[i])
	if _stage >= 2:
		_bridge_hinge.position = BRIDGE_HINGE
		_lamb.position = LAMB_FAR
	if _stage >= 3:
		_lamb.position = Vector3(-0.2, 0.0, 1.0)
		_lamb.home_center = _lamb.position
		_lamb.call_to_follow(_player, 999.0)
		_player.position = Vector3(0.2, 0.0, 2.0)
		_player.global_position = _player.position
	if _stage >= 4:
		_pen_sheep(_lamb, FOLD_SLOTS[3])
		_samuel.visible = true
		_player.model.set_kneeling(true)
		_player.position = KNEEL_SPOT
		_player.global_position = KNEEL_SPOT
	if _stage == 1:
		_player.position = Vector3(0.4, 0.0, 1.8)
		_player.global_position = _player.position
		_activate_seal()
	elif _stage == 2:
		_player.position = Vector3(5.0, 0.0, 3.6)
		_player.global_position = _player.position
		_lamb.call_to_follow(_player, 999.0)
		_pending_wolf_delay = 1.1
	_refresh_sling_availability()
	_update_objective()


func _show_completed_state() -> void:
	_state = ActState.COMPLETE
	_player.input_enabled = false
	_player.cancel_charge()
	_player.release_pointer()
	_hud.set_reticle_visible(false)
	_hud.set_interact_prompt("")
	_hud.show_end_overlay()


# --- Input ------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_handle_back()
		return
	if _state != ActState.PLAYING or _paused or _in_cinematic:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if not _touch_mode:
			_switch_to_touch_mode()
		if touch.pressed and _look_touch_index == -1:
			_look_touch_index = touch.index
		elif not touch.pressed and touch.index == _look_touch_index:
			_look_touch_index = -1
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _look_touch_index:
			_player.touch_look(drag.relative)
		get_viewport().set_input_as_handled()


func _switch_to_touch_mode() -> void:
	if _touch_mode:
		return
	_touch_mode = true
	_player.touch_mode = true
	_player.set_touch_move(Vector2.ZERO)
	_hud.set_touch_mode(true)
	_player.release_pointer()
	_update_prompt()


func _handle_back() -> void:
	if _in_cinematic:
		_cinematic.skip()
		return
	if _state == ActState.PLAYING:
		if _paused:
			_resume_game()
		else:
			_pause_game()
	else:
		_go_to_menu()


func _on_move_changed(direction: Vector2) -> void:
	if _state == ActState.PLAYING and not _paused and not _in_cinematic and _touch_mode:
		_player.set_touch_move(direction)


func _on_sling_pressed() -> void:
	if _state == ActState.PLAYING and not _paused and not _in_cinematic and _touch_mode:
		_player.touch_sling_down()


func _on_sling_released_ui() -> void:
	if _touch_mode:
		_player.touch_sling_up()


func _on_dash_pressed() -> void:
	if _state == ActState.PLAYING and not _paused and not _in_cinematic and _touch_mode:
		_player.touch_dash()


func _on_interact_pressed() -> void:
	if _state != ActState.PLAYING or _paused or _in_cinematic:
		return
	_call_sheep()


func _on_overlay_primary_pressed() -> void:
	if _paused:
		_resume_game()
	elif _state == ActState.DEFEAT:
		_retry_from_checkpoint()
	elif _state == ActState.COMPLETE:
		_go_to_menu()


func _on_overlay_secondary_pressed() -> void:
	if _state == ActState.COMPLETE:
		_replay_act1()
	else:
		_go_to_menu()


func _go_to_menu() -> void:
	_input_off()
	Audio.stop_narration()
	SceneRouter.go_to_menu()


func _retry_from_checkpoint() -> void:
	_defeat_lock = true
	Audio.stop_narration()
	SceneRouter.restart_current_scene()


func _replay_act1() -> void:
	_defeat_lock = true
	StoryState.save_checkpoint(StoryState.SCENE_ACT1, 0)
	SceneRouter.go_to_act1()


func _input_off() -> void:
	_defeat_lock = true
	_player.input_enabled = false
	_player.cancel_charge()
	_player.set_touch_move(Vector2.ZERO)
	_player.set_sling_available(false)
	_player.release_pointer()


# --- Main loop --------------------------------------------------------------

func _process(delta: float) -> void:
	_elapsed += delta
	if _brook_ring_material != null:
		_brook_ring_material.albedo_color = Color(0.55, 0.93, 0.86, 0.45 + 0.2 * sin(_elapsed * 2.8))
	if _seal_node != null and _seal_node.visible and _seal_glow != null:
		var pulse := 1.0 + 0.14 * sin(_elapsed * 4.2)
		_seal_glow.scale = Vector3(0.32, 0.32, 0.32) * pulse

	if _state != ActState.PLAYING or _paused:
		_hud.set_reticle(0.0, false, false)
		return

	if _in_cinematic:
		if _anoint_playing:
			_anoint_elapsed += delta
			if not _anoint_horn_raised and _anoint_elapsed >= _anoint_clock_trigger:
				_anoint_horn_raised = true
				_samuel.set_horn_raised(true)
				Audio.play_sfx("anoint_chime", -2.0, 1.0)
		return

	if _pending_wolf_delay > 0.0:
		_pending_wolf_delay -= delta
		if _pending_wolf_delay <= 0.0 and _stage == 2 and _wolf == null:
			_spawn_wolf()

	_check_fold_progress()
	_update_reticle()
	_update_prompt()
	_update_objective()
	_hud.set_dash_ready(_player.is_dash_ready())


func _physics_process(delta: float) -> void:
	if _state != ActState.PLAYING or _paused or _in_cinematic:
		return
	if _active_stone.is_empty() and _stones < MAX_STONES:
		if Ballistics.planar_distance(_player.position, BROOK_CENTER) <= BROOK_REFILL_RADIUS:
			_stones = MAX_STONES
			_hud.set_stones(_stones, MAX_STONES)
			_hud.show_toast("Cinco piedras lisas del arroyo", 1.5)
			Audio.play_sfx("refill", -2.0)
			_refresh_sling_availability()
	if not _active_stone.is_empty():
		_step_active_stone(delta)


func _update_objective() -> void:
	if _state != ActState.PLAYING:
		_hud.set_objective("ACTO I · LA PRADERA", "")
		return
	var kicker := "ACTO I · LA PRADERA"
	var text := ""
	match _stage:
		0:
			text = "Llama a las ovejas y guíalas al redil  ·  %d/3" % _penned_sheep_count()
		1:
			if Ballistics.planar_distance(_player.position, SEAL_POS) <= 7.5:
				text = "Apunta al sello de barro con la HONDA y lanza" if _touch_mode else "Apunta al sello de barro y lanza"
			else:
				text = "Sigue el balido: el corderito está al otro lado del arroyo"
		2:
			if _wolf == null:
				text = "Algo se mueve entre los árboles..."
			elif _wolf_hits <= 0:
				text = "Un lobo ronda el rebaño  ·  Espántalo con 2 hondazos"
			else:
				text = "¡Un impacto!  ·  Ahuyenta al lobo con otro hondazo"
		3:
			text = "Lleva al corderito al redil"
		_:
			text = ""
	_hud.set_objective(kicker, text)


func _update_prompt() -> void:
	if _state != ActState.PLAYING or _stage == 4:
		_hud.set_interact_prompt("")
		return
	if _stage == 0:
		if _nearest_unpenned_distance(_sheep, 9.5) < 9.5:
			_hud.set_interact_prompt("Llamar a las ovejas" if _touch_mode else "E  ·  Llamar a las ovejas", "LLAMAR")
		else:
			_hud.set_interact_prompt("")
	elif _stage == 3:
		if not _lamb.penned and Ballistics.planar_distance(_player.position, _lamb.global_position) < 7.5:
			_hud.set_interact_prompt("Llamar al corderito" if _touch_mode else "E  ·  Llamar al corderito", "LLAMAR")
		else:
			_hud.set_interact_prompt("")
	else:
		_hud.set_interact_prompt("")


func _update_reticle() -> void:
	if not _player.charging:
		_hud.set_reticle_visible(false)
		return
	var target := _get_aim_target()
	var cone := AIM_CONE_TOUCH_DEG if _touch_mode else AIM_CONE_DESKTOP_DEG
	var near := false
	if not target.is_empty():
		var angle := Ballistics.aim_angle_degrees(_player.get_aim_origin(), _player.get_aim_direction(), target["position"])
		near = angle <= cone
	var charge_value: float = _player.charge_ratio
	var locked: bool = near and charge_value >= CHARGE_LOCK_THRESHOLD and bool(_player.sling_available) and _active_stone.is_empty()
	_hud.set_reticle_visible(true)
	_hud.set_reticle(charge_value, near, locked)


func _get_aim_target() -> Dictionary:
	if _stage == 1 and _seal_active:
		return {"kind": "seal", "position": SEAL_POS, "radius": 0.42}
	if _stage == 2 and _is_wolf_targetable():
		return {"kind": "wolf", "position": _wolf.get_hit_center(), "radius": 0.58}
	return {}


func _is_wolf_targetable() -> bool:
	return _wolf != null and is_instance_valid(_wolf) and _wolf.active and _wolf.state != 5 and _wolf.state != 6


# --- Sheep, fold and stage progression --------------------------------------

func _nearest_unpenned_distance(flock: Array, max_distance: float) -> float:
	var best := max_distance
	for sheep in flock:
		if sheep.penned:
			continue
		best = minf(best, Ballistics.planar_distance(_player.position, sheep.global_position))
	if _stage >= 2 and not _lamb.penned and not flock.has(_lamb):
		best = minf(best, Ballistics.planar_distance(_player.position, _lamb.global_position))
	return best


func _call_sheep() -> void:
	var called := 0
	for sheep in _sheep:
		if not sheep.penned and Ballistics.planar_distance(_player.position, sheep.global_position) <= 9.5:
			sheep.call_to_follow(_player, 28.0)
			called += 1
	if _stage >= 2 and not _lamb.penned and Ballistics.planar_distance(_player.position, _lamb.global_position) <= 9.5:
		_lamb.call_to_follow(_player, 28.0)
		called += 1
	if called > 0:
		_player.model.trigger_call()
		Audio.play_sfx("shepherd_call", -1.0, 1.0)
		if _stage == 0:
			_hud.show_toast("Las ovejas te siguen. Guíalas al redil.", 2.0)
		elif _stage == 3:
			_hud.show_toast("El corderito te sigue.", 1.6)


func _penned_sheep_count() -> int:
	var count := 0
	for sheep in _sheep:
		if sheep.penned:
			count += 1
	return count


func _pen_sheep(sheep, slot: Vector3) -> void:
	sheep.snap_to_pen(slot)


func _check_fold_progress() -> void:
	if _stage == 0:
		var changed := false
		for i in _sheep.size():
			var sheep = _sheep[i]
			if sheep.penned:
				continue
			if Ballistics.planar_distance(sheep.global_position, FOLD_CENTER) <= FOLD_RADIUS:
				_pen_sheep(sheep, FOLD_SLOTS[i])
				changed = true
		if changed:
			var count := _penned_sheep_count()
			Audio.play_sfx("pen_bell", -3.0, 1.0)
			if count >= 3:
				_advance_to_stage(1)
			else:
				_hud.show_toast("¡Oveja al redil!  %d/3" % count, 1.4)
	elif _stage == 3:
		if not _lamb.penned and Ballistics.planar_distance(_lamb.global_position, FOLD_CENTER) <= FOLD_RADIUS:
			_pen_sheep(_lamb, FOLD_SLOTS[3])
			Audio.play_sfx("pen_bell", -1.0, 1.12)
			_begin_anointing_sequence()


func _advance_to_stage(new_stage: int) -> void:
	_stage = new_stage
	StoryState.save_checkpoint(StoryState.SCENE_ACT1, _stage)
	Audio.play_sfx("checkpoint", -4.0, 1.0)
	if _stage == 1:
		_hud.show_toast("Las tres ovejas están a salvo. Falta el corderito.", 2.6)
		_activate_seal()


# --- Drawbridge puzzle ------------------------------------------------------

func _activate_seal() -> void:
	_seal_active = true
	_seal_node.visible = true
	_rope_node.visible = true


func _on_bridge_released() -> void:
	if _stage != 1 or not _seal_active:
		return
	_seal_active = false
	_seal_node.visible = false
	_rope_node.visible = false
	Audio.play_sfx("seal_break", 0.0, 1.0)
	_spawn_impact_spark(SEAL_POS, Color("ffd98a"))
	_hud.show_toast("El sello se rompe. Las tablas emergen del arroyo.", 2.0)
	var tween := create_tween()
	tween.tween_property(_bridge_hinge, "position:y", BRIDGE_HINGE.y, 0.75).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: Audio.play_sfx("bridge_drop", -1.0, 1.0))
	_lamb.call_to_follow(_player, 120.0)
	_stage = 2
	_wolf_hits = 0
	StoryState.save_checkpoint(StoryState.SCENE_ACT1, 2)
	Audio.play_sfx("checkpoint", -4.0, 1.0)
	_pending_wolf_delay = 1.3


# --- Wolf encounter ---------------------------------------------------------

func _spawn_wolf() -> void:
	if _wolf != null or _stage != 2:
		return
	_wolf = WolfScript.new()
	_wolf.name = "Wolf"
	var spawn_pos := Vector3(_player.position.x + 5.4, 0.0, _player.position.z + 0.8)
	var cam: Camera3D = _player.get_camera()
	if cam != null:
		var forward := -cam.global_transform.basis.z
		forward.y = 0.0
		if forward.length() > 0.01:
			forward = forward.normalized()
			var side := forward.cross(Vector3.UP)
			spawn_pos = _player.position + forward * 5.6 - side * 1.6
	if spawn_pos.x > 13.5:
		spawn_pos.x = 12.5
	spawn_pos.x = clampf(spawn_pos.x, -14.0, 13.5)
	spawn_pos.z = clampf(spawn_pos.z, -13.0, 13.5)
	_wolf.position = Vector3(spawn_pos.x, 0.0, spawn_pos.z)
	_wolf.target = _player
	add_child(_wolf)
	_wolf.lunge.connect(_on_wolf_lunge)
	_wolf.fled.connect(_on_wolf_fled)
	_wolf.hit_taken.connect(_on_wolf_hit_taken)
	Audio.play_sfx("wolf_howl", 0.0, 1.0)
	_hud.show_toast("¡Un lobo!  Esquiva cuando se lance y ahuyéntalo con la honda.", 3.6)


func _remove_wolf() -> void:
	if _wolf != null and is_instance_valid(_wolf):
		_wolf.queue_free()
	_wolf = null
	_wolf_hits = 0


func _on_wolf_lunge(landing_pos: Vector3, radius: float, damage: int) -> void:
	if _state != ActState.PLAYING or _stage != 2:
		return
	if Ballistics.planar_distance(_player.position, landing_pos) <= radius + PLAYER_HIT_RADIUS:
		var was_invulnerable: bool = _player.is_invulnerable()
		_player.apply_damage(damage)
		if was_invulnerable:
			_show_evade_toast()
	else:
		_show_evade_toast()


func _show_evade_toast() -> void:
	_hud.show_toast("¡Esquivado!", 1.0)
	Audio.play_sfx("dodge_whoosh", -4.0, 1.1)


func _on_wolf_hit_taken(hits: int) -> void:
	_wolf_hits = hits
	_hud.show_toast("¡Impacto!  %d/2" % hits, 1.1)
	Audio.play_sfx("stone_hit_body", 0.0, 1.0)


func _on_wolf_fled() -> void:
	if _stage != 2:
		return
	_stage = 3
	StoryState.save_checkpoint(StoryState.SCENE_ACT1, 3)
	_hud.show_toast("El lobo huye. El rebaño está a salvo.", 2.4)
	Audio.play_sfx("checkpoint", -4.0, 1.0)
	for sheep in _sheep:
		if not sheep.penned:
			_pen_sheep(sheep, FOLD_SLOTS[0])


func _on_player_damaged(_amount: int) -> void:
	_hud.set_player_values(_player.health, _player.max_health, true)


func _on_player_died() -> void:
	if _state != ActState.PLAYING or _defeat_lock:
		return
	_state = ActState.DEFEAT
	_player.input_enabled = false
	_player.cancel_charge()
	_player.set_touch_move(Vector2.ZERO)
	_player.set_sling_available(false)
	if _wolf != null and is_instance_valid(_wolf):
		_wolf.active = false
	_look_touch_index = -1
	_hud.set_reticle_visible(false)
	_hud.set_interact_prompt("")
	_hud.set_player_values(0, _player.max_health, true)
	_player.release_pointer()
	_hud.show_defeat_overlay()


# --- Sling ------------------------------------------------------------------

func _refresh_sling_availability() -> void:
	if _player == null:
		return
	var playing := _state == ActState.PLAYING and not _paused and not _in_cinematic
	var can_sling: bool = playing and _active_stone.is_empty() and _stones > 0
	_player.set_sling_available(can_sling)
	if _player.model != null:
		_player.model.set_pouch_stone_visible(_stones > 0 and _active_stone.is_empty())


func _on_sling_released(charge_value: float) -> void:
	if _state != ActState.PLAYING or _paused or _in_cinematic:
		return
	if not _active_stone.is_empty() or _stones <= 0:
		_refresh_sling_availability()
		return
	_stones -= 1
	_hud.set_stones(_stones, MAX_STONES)
	Audio.play_sfx("sling_whoosh", -1.0, lerpf(0.9, 1.15, charge_value))

	var origin: Vector3 = _player.get_aim_origin()
	var aim_dir: Vector3 = _player.get_aim_direction()
	var throw_origin: Vector3 = _player.get_throw_origin()
	var clamped_charge := clampf(charge_value, 0.0, 1.0)
	var speed := lerpf(23.0, 33.0, clamped_charge)
	var spawn := throw_origin + aim_dir * 0.35
	var velocity := Vector3.ZERO
	var locked := false
	var lock_kind := ""
	if clamped_charge >= CHARGE_LOCK_THRESHOLD:
		var target := _get_aim_target()
		if not target.is_empty():
			var cone := AIM_CONE_TOUCH_DEG if _touch_mode else AIM_CONE_DESKTOP_DEG
			if Ballistics.aim_angle_degrees(origin, aim_dir, target["position"]) <= cone:
				locked = true
				lock_kind = String(target["kind"])
				velocity = Ballistics.solve_velocity_to_target(spawn, target["position"], speed, GRAVITY)
	if not locked:
		velocity = (aim_dir * speed + Vector3.UP * 0.8).normalized() * speed
	_spawn_stone(spawn, velocity, lock_kind)
	_refresh_sling_availability()


func _spawn_stone(spawn: Vector3, velocity: Vector3, lock_kind: String) -> void:
	if _stone_material == null:
		_stone_material = BlockoutKit.toon(Color("f2e4ca"), {
			"shadow_tint": Color(0.55, 0.5, 0.62), "rim_color": Color(1.0, 0.92, 0.75),
			"rim_strength": 0.5, "specular_strength": 0.2, "emission_color": Color("ffe7ba"), "emission_strength": 0.7,
		})
	_stone_node = BlockoutKit.sphere(self, spawn, Vector3(STONE_RADIUS, STONE_RADIUS * 0.92, STONE_RADIUS), _stone_material)
	_stone_node.name = "SlingStone"
	_stone_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_active_stone = {"position": spawn, "velocity": velocity, "age": 0.0, "lock_kind": lock_kind}


func _step_active_stone(delta: float) -> void:
	var previous: Vector3 = _active_stone["position"]
	var velocity: Vector3 = _active_stone["velocity"]
	var age: float = float(_active_stone.get("age", 0.0)) + delta
	var lock_kind := String(_active_stone.get("lock_kind", ""))

	if lock_kind == "wolf" and _is_wolf_targetable():
		var target_point: Vector3 = _wolf.get_hit_center()
		var desired := Ballistics.solve_velocity_to_target(previous, target_point, maxf(velocity.length(), 23.0), GRAVITY)
		velocity = velocity.lerp(desired, 0.4)
	elif lock_kind == "seal" and _seal_active:
		var desired := Ballistics.solve_velocity_to_target(previous, SEAL_POS, maxf(velocity.length(), 23.0), GRAVITY)
		velocity = velocity.lerp(desired, 0.4)

	var next_step := Ballistics.step(previous, velocity, delta, GRAVITY)
	var current: Vector3 = next_step["position"]
	var new_velocity: Vector3 = next_step["velocity"]

	var hit_kind := ""
	var hit_pos := Vector3.ZERO
	if _stage == 1 and _seal_active:
		if Ballistics.distance_point_to_segment(SEAL_POS, previous, current) <= 0.42 + STONE_RADIUS:
			hit_kind = "seal"
			hit_pos = Ballistics.closest_point_on_segment(SEAL_POS, previous, current)
	if hit_kind == "" and _is_wolf_targetable():
		var wolf_center: Vector3 = _wolf.get_hit_center()
		if Ballistics.distance_point_to_segment(wolf_center, previous, current) <= 0.58 + STONE_RADIUS:
			hit_kind = "wolf"
			hit_pos = Ballistics.closest_point_on_segment(wolf_center, previous, current)
	if hit_kind == "" and current.y <= STONE_RADIUS:
		hit_kind = "miss"
		hit_pos = Vector3(current.x, 0.0, current.z)
	if hit_kind == "" and (age > 3.0 or Vector2(current.x, current.z).length() > 40.0):
		hit_kind = "miss"
		hit_pos = current

	if hit_kind != "":
		_resolve_stone(hit_kind, hit_pos)
		return

	_active_stone["position"] = current
	_active_stone["velocity"] = new_velocity
	_active_stone["age"] = age
	if _stone_node != null:
		_stone_node.global_position = current


func _resolve_stone(kind: String, hit_position: Vector3) -> void:
	_free_stone_node()
	_active_stone = {}
	match kind:
		"seal":
			_on_bridge_released()
		"wolf":
			if _is_wolf_targetable():
				_spawn_impact_spark(hit_position, Color("fff0cf"))
				_hud.flash_hit_marker(Color("ffd36b"), 0.24)
				_wolf.take_stone_hit()
		"miss":
			Audio.play_sfx("stone_miss", -9.0, 1.0)
	_refresh_sling_availability()
	_update_reticle()


func _free_stone_node() -> void:
	if _stone_node != null and is_instance_valid(_stone_node):
		_stone_node.queue_free()
	_stone_node = null


func _spawn_impact_spark(position: Vector3, color: Color) -> void:
	var material := BlockoutKit.unshaded(color, 0.95)
	var spark := BlockoutKit.sphere(self, position, Vector3(0.14, 0.14, 0.14), material)
	spark.name = "ImpactSpark"
	spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tween := create_tween()
	tween.tween_property(spark, "scale", Vector3(0.45, 0.45, 0.45), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(spark, "position", position + Vector3.UP * 0.28, 0.22)
	tween.tween_callback(spark.queue_free)


# --- Anointing cinematic ----------------------------------------------------

func _begin_anointing_sequence() -> void:
	if _state != ActState.PLAYING or _in_cinematic:
		return
	_in_cinematic = true
	_look_touch_index = -1
	_active_stone = {}
	_free_stone_node()
	_player.set_cinematic_mode(true)
	_player.set_touch_move(Vector2.ZERO)
	_hud.set_reticle_visible(false)
	_hud.set_interact_prompt("")
	_hud.set_objective("ACTO I · LA PRADERA", "")

	# Stage David and Samuel inside the fold.
	_player.position = KNEEL_SPOT
	_player.global_position = KNEEL_SPOT
	_player.model.set_kneeling(true)
	_samuel.position = SAMUEL_SPOT
	_samuel.visible = true
	_samuel.set_walking(false)
	_samuel.set_horn_raised(false)
	_samuel.rotation.y = atan2(KNEEL_SPOT.x - SAMUEL_SPOT.x, KNEEL_SPOT.z - SAMUEL_SPOT.z)
	_player.model.rotation.y = atan2(SAMUEL_SPOT.x - KNEEL_SPOT.x, SAMUEL_SPOT.z - KNEEL_SPOT.z)
	for i in _sheep.size():
		_pen_sheep(_sheep[i], FOLD_SLOTS[i])
	_pen_sheep(_lamb, FOLD_SLOTS[3])
	if _wolf != null and is_instance_valid(_wolf):
		_remove_wolf()

	var p := KNEEL_SPOT
	var s := SAMUEL_SPOT
	var mid := (p + s) * 0.5
	var below := FOLD_CENTER
	var shots := [
		{"from": below + Vector3(8.4, 4.3, 8.0), "to": below + Vector3(5.9, 2.7, 6.4), "look_from": below + Vector3(0.9, 1.15, 0.6), "look_to": below + Vector3(0.9, 1.05, 0.6), "fov_from": 50.0, "fov_to": 44.0, "duration": ANOINT_SHOT_DURATIONS[0]},
		{"from": p + Vector3(2.9, 1.65, 3.0), "to": p + Vector3(2.1, 1.35, 2.1), "look_from": p + Vector3(0.0, 0.95, -0.2), "look_to": p + Vector3(0.0, 0.9, -0.2), "fov_from": 42.0, "fov_to": 38.0, "duration": ANOINT_SHOT_DURATIONS[1]},
		{"from": s + Vector3(2.5, 1.8, 2.3), "to": s + Vector3(1.7, 1.5, 1.5), "look_from": s + Vector3(0.0, 1.3, 0.15), "look_to": s + Vector3(0.0, 1.28, 0.15), "fov_from": 40.0, "fov_to": 34.0, "duration": ANOINT_SHOT_DURATIONS[2]},
		{"from": mid + Vector3(-3.0, 1.95, 2.6), "to": mid + Vector3(-2.0, 1.65, 1.8), "look_from": mid + Vector3(0.0, 1.05, 0.0), "look_to": mid + Vector3(0.0, 1.0, 0.0), "fov_from": 42.0, "fov_to": 38.0, "duration": ANOINT_SHOT_DURATIONS[3]},
		{"from": mid + Vector3(1.65, 1.72, 2.0), "to": mid + Vector3(0.75, 1.32, 1.35), "look_from": mid + Vector3(0.0, 1.12, 0.05), "look_to": mid + Vector3(0.05, 0.95, 0.0), "fov_from": 38.0, "fov_to": 31.0, "duration": ANOINT_SHOT_DURATIONS[4]},
	]
	_anoint_elapsed = 0.0
	_anoint_playing = true
	_anoint_horn_raised = false
	_anoint_clock_trigger = ANOINT_SHOT_DURATIONS[0] + ANOINT_SHOT_DURATIONS[1] + ANOINT_SHOT_DURATIONS[2] + ANOINT_SHOT_DURATIONS[3]
	Audio.play_music("anoint_theme")

	_cinematic.play(shots, ANOINTING_LINES, _hud, true)
	await _cinematic.finished
	_anoint_playing = false
	_in_cinematic = false
	_finish_anointing()


func _finish_anointing() -> void:
	_samuel.set_horn_raised(false)
	_samuel.set_walking(false)
	_stage = 4
	_state = ActState.COMPLETE
	_defeat_lock = true
	Audio.stop_narration()
	Audio.play_music("pasture_dawn")
	_player.set_cinematic_mode(false)
	_player.input_enabled = false
	_player.cancel_charge()
	_player.set_touch_move(Vector2.ZERO)
	_player.set_sling_available(false)
	_player.model.set_kneeling(true)
	_hud.set_reticle_visible(false)
	_hud.set_interact_prompt("")
	_hud.set_objective("ACTO I · LA PRADERA", "")
	StoryState.save_checkpoint(StoryState.SCENE_ACT1, 4, {"anointed": true})
	_hud.show_end_overlay()


# --- Pause ------------------------------------------------------------------

func _pause_game() -> void:
	if _state != ActState.PLAYING or _paused or _in_cinematic:
		return
	_paused = true
	_look_touch_index = -1
	_player.input_enabled = false
	_player.cancel_charge()
	_player.set_touch_move(Vector2.ZERO)
	_player.set_sling_available(false)
	_player.release_pointer()
	if _wolf != null and is_instance_valid(_wolf):
		_wolf.active = false
	_hud.set_reticle_visible(false)
	_hud.set_interact_prompt("")
	_hud.show_pause_overlay()


func _resume_game() -> void:
	if _state != ActState.PLAYING or not _paused:
		return
	_paused = false
	_hud.hide_overlay()
	_player.input_enabled = true
	if _wolf != null and is_instance_valid(_wolf) and _wolf.state != 5 and _wolf.state != 6:
		_wolf.active = true
	_refresh_sling_availability()
	_player.capture_pointer()


# --- Debug / test hooks -----------------------------------------------------

func debug_state_name() -> String:
	if _paused:
		return "paused"
	if _state == ActState.PLAYING:
		return "playing"
	if _state == ActState.DEFEAT:
		return "defeat"
	return "complete"


func debug_pen_all_sheep() -> void:
	for i in _sheep.size():
		_pen_sheep(_sheep[i], FOLD_SLOTS[i])
	_pen_sheep(_lamb, FOLD_SLOTS[3])


func debug_complete_story() -> void:
	if _state != ActState.PLAYING or _in_cinematic:
		return
	for i in _sheep.size():
		_pen_sheep(_sheep[i], FOLD_SLOTS[i])
		_lamb.position = Vector3(0.0, 0.0, 0.0)
	if _wolf != null and is_instance_valid(_wolf):
		_remove_wolf()
	_begin_anointing_sequence()
	if _cinematic.is_playing():
		_cinematic.skip()

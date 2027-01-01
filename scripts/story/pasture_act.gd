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
const BRIDGE_HINGE := Vector3(5.7, 0.25, 2.0)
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
		Color("27407a"), Color("ffb680"), Color("2f3f2e"), Color("e8a270"),
		15.0, Color("a9a7d6"), 0.44, Color("e7bc99"), 0.0026
	)
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 0.95
	BlockoutKit.add_world_environment(self, env)
	BlockoutKit.directional_light(self, Vector3(-24.0, 148.0, 0.0), Color("ffd2a1"), 1.12, true)
	BlockoutKit.directional_light(self, Vector3(-16.0, -34.0, 0.0), Color("7686db"), 0.26, false)

	# Meadow floor and soft dirt paths.
	var grass := BlockoutKit.noisy_material(Color("6b9454"), 11, 0.018, 16.0)
	BlockoutKit.plane(self, Vector3(0.0, 0.0, -20.0), Vector2(150.0, 150.0), grass)
	var dirt := BlockoutKit.material(Color("ad8057"), 1.0)
	BlockoutKit.sphere(self, Vector3(0.4, 0.012, 4.2), Vector3(1.15, 0.014, 4.1), dirt)
	BlockoutKit.sphere(self, Vector3(-1.2, 0.011, 0.3), Vector3(1.6, 0.014, 2.1), dirt, Vector3(0.0, 24.0, 0.0))
	BlockoutKit.sphere(self, Vector3(4.8, 0.011, 2.6), Vector3(2.9, 0.014, 0.95), dirt, Vector3(0.0, 12.0, 0.0))
	BlockoutKit.sphere(self, Vector3(9.8, 0.011, 2.2), Vector3(2.2, 0.014, 0.9), dirt, Vector3(0.0, -8.0, 0.0))

	# Rolling hills and far blue ridges.
	var hill_near := BlockoutKit.material(Color("567f57"), 1.0)
	var hill_far := BlockoutKit.material(Color("46667a"), 1.0)
	BlockoutKit.sphere(self, Vector3(-24.0, -5.0, -38.0), Vector3(34.0, 13.0, 15.0), hill_far)
	BlockoutKit.sphere(self, Vector3(24.0, -6.0, -46.0), Vector3(42.0, 16.0, 17.0), hill_far)
	BlockoutKit.sphere(self, Vector3(-18.5, -2.4, -24.0), Vector3(17.0, 5.4, 9.0), hill_near, Vector3(0.0, 20.0, 0.0))
	BlockoutKit.sphere(self, Vector3(20.0, -2.3, -25.0), Vector3(19.0, 5.6, 9.5), hill_near, Vector3(0.0, -24.0, 0.0))
	BlockoutKit.sphere(self, Vector3(-22.0, -2.2, 7.0), Vector3(14.0, 4.4, 9.0), hill_near, Vector3(0.0, 50.0, 0.0))
	BlockoutKit.sphere(self, Vector3(21.5, -2.0, 9.0), Vector3(14.0, 4.0, 9.0), hill_near, Vector3(0.0, -40.0, 0.0))
	BlockoutKit.sphere(self, Vector3(-5.0, -3.2, -36.0), Vector3(23.0, 7.0, 10.0), hill_far, Vector3(0.0, 8.0, 0.0))

	_build_brook_and_bridge()
	_build_fold()
	_build_trees_and_rocks()
	_build_flowers()


func _build_brook_and_bridge() -> void:
	# Animated water plane, pebbles and reeds.
	var water_mat := BlockoutKit.water({"flow_speed": 0.22, "alpha": 0.94})
	BlockoutKit.plane(self, BROOK_CENTER + Vector3(0.0, 0.035, 0.0), Vector2(5.2, 4.6), water_mat, Vector3(0.0, 8.0, 0.0))
	var pebble := BlockoutKit.toon(Color("8c857b"), {"shadow_tint": Color(0.32, 0.32, 0.45), "rim_strength": 0.3})
	var pebble_dark := BlockoutKit.toon(Color("5f5b62"), {"shadow_tint": Color(0.2, 0.2, 0.32), "rim_strength": 0.28})
	for i in 16:
		var angle := TAU * float(i) / 16.0 + _rng.randf_range(-0.12, 0.12)
		var px := BROOK_CENTER.x + cos(angle) * (2.55 + _rng.randf_range(0.0, 0.4))
		var pz := BROOK_CENTER.z + sin(angle) * (2.25 + _rng.randf_range(0.0, 0.35))
		if absf(pz - 2.0) < 0.8 and px > 5.2 and px < 10.4:
			continue
		var size := _rng.randf_range(0.16, 0.3)
		BlockoutKit.sphere(self, Vector3(px, size * 0.4, pz), Vector3(size, size * 0.5, size * 0.8), pebble if i % 2 == 0 else pebble_dark, Vector3(0.0, _rng.randf_range(0.0, 180.0), 0.0))
	for cluster in [Vector3(5.4, 0.0, -0.3), Vector3(9.9, 0.0, 4.2), Vector3(10.2, 0.0, 0.2), Vector3(5.0, 0.0, 4.4)]:
		for j in 4:
			var offset := Vector3(_rng.randf_range(-0.25, 0.25), 0.0, _rng.randf_range(-0.25, 0.25))
			BlockoutKit.cylinder(self, cluster + offset + Vector3(0.0, 0.42, 0.0), 0.015, 0.024, 0.85 + _rng.randf_range(-0.1, 0.2), pebble_dark if j % 2 == 0 else pebble, Vector3(_rng.randf_range(-8.0, 8.0), 0.0, _rng.randf_range(-8.0, 8.0)))
			BlockoutKit.cylinder(self, cluster + offset + Vector3(0.0, 0.92, 0.0), 0.035, 0.03, 0.24, BlockoutKit.toon(Color("a9824e"), {"rim_strength": 0.2}))

	# Five smooth stones by the water.
	for offset in [Vector3(-1.1, 0.09, 0.8), Vector3(-0.7, 0.09, 1.05), Vector3(-0.3, 0.09, 0.95), Vector3(0.1, 0.09, 1.15), Vector3(0.45, 0.09, 0.85)]:
		BlockoutKit.sphere(self, BROOK_CENTER + offset, Vector3(0.08, 0.06, 0.075), BlockoutKit.toon(Color("efe3cd"), {"rim_strength": 0.3, "specular_strength": 0.2}))

	_brook_ring_material = BlockoutKit.unshaded(Color(0.55, 0.93, 0.86), 0.6)
	_brook_ring = BlockoutKit.torus(self, BROOK_CENTER + Vector3(0.0, 0.06, 0.0), BROOK_REFILL_RADIUS - 0.05, BROOK_REFILL_RADIUS + 0.05, _brook_ring_material)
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
	label.position = BROOK_CENTER + Vector3(0.0, 3.1, 0.0)
	add_child(label)

	# Wooden post with the clay seal that holds the drawbridge rope.
	var wood := BlockoutKit.toon(Color("7a5435"), {"shadow_tint": Color(0.26, 0.22, 0.38), "rim_color": Color(1.0, 0.76, 0.48), "rim_strength": 0.36, "specular_strength": 0.1})
	var wood_dark := BlockoutKit.toon(Color("553a28"), {"shadow_tint": Color(0.2, 0.16, 0.3), "rim_strength": 0.3, "specular_strength": 0.08})
	BlockoutKit.cylinder(self, Vector3(5.2, 0.58, 0.8), 0.09, 0.13, 1.16, wood_dark)
	BlockoutKit.box(self, Vector3(5.2, 1.14, 0.8), Vector3(0.42, 0.09, 0.16), wood, Vector3(0.0, 25.0, 0.0))

	_seal_node = Node3D.new()
	_seal_node.name = "BridgeSeal"
	_seal_node.position = SEAL_POS
	add_child(_seal_node)
	var clay := BlockoutKit.toon(Color("c56f3c"), {"shadow_tint": Color(0.42, 0.23, 0.28), "rim_color": Color(1.0, 0.8, 0.52), "rim_strength": 0.42, "specular_strength": 0.18})
	BlockoutKit.cylinder(_seal_node, Vector3.ZERO, 0.14, 0.17, 0.25, clay)
	BlockoutKit.torus(_seal_node, Vector3(0.0, 0.02, 0.0), 0.15, 0.195, BlockoutKit.toon(Color("e6b55b"), {"shadow_tint": Color(0.5, 0.34, 0.26), "rim_strength": 0.5, "specular_strength": 0.5, "shininess": 28.0}))
	_seal_glow = BlockoutKit.sphere(_seal_node, Vector3(0.0, 0.0, 0.0), Vector3(0.32, 0.32, 0.32), BlockoutKit.unshaded(Color("ffe08a"), 0.22))
	_seal_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seal_node.visible = false

	# Wooden plank platform lying hidden under the brook until the seal breaks.
	_bridge_hinge = Node3D.new()
	_bridge_hinge.name = "BridgeHinge"
	_bridge_hinge.position = BRIDGE_HINGE + Vector3(0.0, -0.72, 0.0)
	add_child(_bridge_hinge)
	BlockoutKit.box(_bridge_hinge, Vector3(2.4, 0.0, 0.0), Vector3(4.8, 0.12, 1.3), wood)
	for i in 5:
		BlockoutKit.box(_bridge_hinge, Vector3(0.55 + i * 0.95, 0.068, 0.0), Vector3(0.82, 0.025, 1.2), wood_dark)
	for side in [-1.0, 1.0]:
		BlockoutKit.box(_bridge_hinge, Vector3(2.4, 0.34, side * 0.58), Vector3(4.6, 0.07, 0.075), wood_dark)
		for x in [0.25, 2.4, 4.55]:
			BlockoutKit.box(_bridge_hinge, Vector3(x, 0.19, side * 0.58), Vector3(0.09, 0.36, 0.09), wood_dark)
	_rope_node = _add_rope(Vector3(5.2, 1.18, 0.8), Vector3(5.7, 0.12, 1.42), BlockoutKit.toon(Color("b79b6d"), {"rim_strength": 0.3, "specular_strength": 0.08}))
	_rope_node.visible = false


func _add_rope(from: Vector3, to: Vector3, material: Material) -> MeshInstance3D:
	var direction := to - from
	var length := maxf(direction.length(), 0.05)
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.022
	mesh.bottom_radius = 0.022
	mesh.height = length
	mesh.radial_segments = 8
	var rope := MeshInstance3D.new()
	rope.mesh = mesh
	rope.material_override = material
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quat := Quaternion(Vector3.UP, direction.normalized())
	rope.transform = Transform3D(Basis(quat), (from + to) * 0.5)
	add_child(rope)
	return rope


func _build_fold() -> void:
	var stone_a := BlockoutKit.toon(Color("9b9384"), {"shadow_tint": Color(0.35, 0.35, 0.5), "rim_color": Color(1.0, 0.86, 0.64), "rim_strength": 0.32, "specular_strength": 0.08})
	var stone_b := BlockoutKit.toon(Color("7c7469"), {"shadow_tint": Color(0.28, 0.28, 0.44), "rim_color": Color(1.0, 0.82, 0.6), "rim_strength": 0.3, "specular_strength": 0.08})
	var wood := BlockoutKit.toon(Color("7a5435"), {"shadow_tint": Color(0.26, 0.22, 0.38), "rim_color": Color(1.0, 0.76, 0.48), "rim_strength": 0.36, "specular_strength": 0.1})
	var wood_dark := BlockoutKit.toon(Color("553a28"), {"shadow_tint": Color(0.2, 0.16, 0.3), "rim_strength": 0.3, "specular_strength": 0.08})
	var hay := BlockoutKit.toon(Color("dcb35f"), {"shadow_tint": Color(0.5, 0.38, 0.36), "rim_color": Color(1.0, 0.9, 0.62), "rim_strength": 0.38, "specular_strength": 0.05})

	var count := 22
	for i in count:
		var angle := TAU * float(i) / float(count)
		if absf(angle) < 0.42 or absf(angle - TAU) < 0.42:
			continue
		var rock_angle := angle + _rng.randf_range(-0.04, 0.04)
		var radius := FOLD_RADIUS + 0.12
		var pos := FOLD_CENTER + Vector3(sin(rock_angle) * radius, 0.32, cos(rock_angle) * radius)
		var size_x := _rng.randf_range(0.42, 0.58)
		var size_y := _rng.randf_range(0.34, 0.5)
		BlockoutKit.sphere(self, pos, Vector3(size_x, size_y, 0.44), stone_a if i % 2 == 0 else stone_b, Vector3(0.0, rad_to_deg(rock_angle), 0.0))
		BlockoutKit.sphere(self, pos + Vector3(0.0, 0.32, 0.0), Vector3(size_x * 0.72, 0.27, 0.36), stone_b if i % 2 == 0 else stone_a, Vector3(0.0, rad_to_deg(rock_angle) + 14.0, 0.0))
	# Gate posts framing the south opening
	for side in [-1.0, 1.0]:
		BlockoutKit.cylinder(self, FOLD_CENTER + Vector3(side * 1.05, 0.72, 2.95), 0.11, 0.15, 1.45, wood_dark)
		BlockoutKit.sphere(self, FOLD_CENTER + Vector3(side * 1.05, 1.5, 2.95), Vector3(0.16, 0.16, 0.16), BlockoutKit.toon(Color("e2b25b"), {"rim_strength": 0.4, "specular_strength": 0.4}))
	# Simple shelter and hay inside the fold
	var shelter_pos := FOLD_CENTER + Vector3(-0.9, 0.0, -2.75)
	for side_x in [-0.8, 0.8]:
		for side_z in [-0.55, 0.55]:
			BlockoutKit.cylinder(self, shelter_pos + Vector3(side_x, 0.75, side_z), 0.06, 0.075, 1.5, wood_dark)
	BlockoutKit.box(self, shelter_pos + Vector3(0.0, 1.55, 0.0), Vector3(2.05, 0.1, 1.55), wood, Vector3(-8.0, 0.0, 0.0))
	BlockoutKit.box(self, shelter_pos + Vector3(0.0, 1.68, 0.0), Vector3(2.2, 0.08, 1.75), hay, Vector3(-8.0, 0.0, 0.0))
	BlockoutKit.sphere(self, FOLD_CENTER + Vector3(0.55, 0.24, -2.65), Vector3(0.65, 0.3, 0.48), hay)
	BlockoutKit.sphere(self, FOLD_CENTER + Vector3(1.15, 0.2, -2.35), Vector3(0.46, 0.24, 0.4), hay)

	# Small round pen marker with flowers outside the wall
	for angle in [1.0, 2.2, 3.9, 5.2]:
		_add_flower(FOLD_CENTER + Vector3(sin(angle) * 3.55, 0.0, cos(angle) * 3.55), angle)


func _build_trees_and_rocks() -> void:
	_add_tree(Vector3(13.6, 0.0, -5.0), 1.12, 0)
	_add_tree(Vector3(14.2, 0.0, 7.8), 0.92, 1)
	_add_tree(Vector3(-12.4, 0.0, 4.2), 1.05, 2)
	_add_tree(Vector3(-9.4, 0.0, -11.2), 0.9, 1)
	_add_tree(Vector3(4.4, 0.0, -12.0), 1.02, 0)
	_add_tree(Vector3(-16.2, 0.0, 13.5), 1.1, 2)
	_add_tree(Vector3(6.2, 0.0, 14.6), 0.96, 0)
	_add_tree(Vector3(18.0, 0.0, -12.0), 1.15, 2)

	var rock_mats := [
		BlockoutKit.toon(Color("8b7b6e"), {"shadow_tint": Color(0.34, 0.32, 0.48), "rim_strength": 0.3}),
		BlockoutKit.toon(Color("6f6663"), {"shadow_tint": Color(0.26, 0.26, 0.42), "rim_strength": 0.28}),
	]
	var rocks := [
		[Vector3(-7.2, 0.35, 7.4), Vector3(1.05, 0.55, 0.8)], [Vector3(-7.9, 0.2, 8.0), Vector3(0.55, 0.3, 0.46)],
		[Vector3(2.6, 0.28, -8.6), Vector3(0.9, 0.46, 0.7)], [Vector3(3.5, 0.16, -8.9), Vector3(0.48, 0.26, 0.4)],
		[Vector3(-10.6, 0.3, -3.6), Vector3(0.92, 0.48, 0.72)], [Vector3(12.6, 0.32, 5.8), Vector3(0.95, 0.52, 0.7)],
		[Vector3(-4.6, 0.22, 10.6), Vector3(0.66, 0.36, 0.52)], [Vector3(12.2, 0.26, -1.6), Vector3(0.78, 0.4, 0.62)],
		[Vector3(-14.0, 0.3, -1.0), Vector3(1.0, 0.5, 0.8)], [Vector3(7.4, 0.2, 10.4), Vector3(0.6, 0.34, 0.5)],
	]
	for i in rocks.size():
		var rock_data: Array = rocks[i]
		BlockoutKit.sphere(self, rock_data[0], rock_data[1], rock_mats[i % 2], Vector3(0.0, i * 31.0, 0.0))


func _add_tree(pos: Vector3, size_scale: float, variant: int) -> void:
	var tree := Node3D.new()
	tree.name = "Tree"
	tree.position = pos
	tree.scale = Vector3.ONE * size_scale
	add_child(tree)
	var wood := BlockoutKit.toon(Color("6a4a32"), {"shadow_tint": Color(0.23, 0.19, 0.34), "rim_color": Color(1.0, 0.78, 0.5), "rim_strength": 0.34, "specular_strength": 0.08})
	var leaf_a := BlockoutKit.toon(Color("557a4a") if variant != 2 else Color("4e7240"), {"shadow_tint": Color(0.18, 0.26, 0.38), "rim_color": Color(1.0, 0.9, 0.6), "rim_strength": 0.36, "specular_strength": 0.04})
	var leaf_b := BlockoutKit.toon(Color("6b9158") if variant != 2 else Color("638750"), {"shadow_tint": Color(0.2, 0.28, 0.4), "rim_color": Color(1.0, 0.92, 0.64), "rim_strength": 0.4, "specular_strength": 0.04})
	var leaf_c := BlockoutKit.toon(Color("7da266"), {"shadow_tint": Color(0.24, 0.3, 0.42), "rim_color": Color(1.0, 0.94, 0.68), "rim_strength": 0.42, "specular_strength": 0.04})
	BlockoutKit.cylinder(tree, Vector3(0.0, 1.2, 0.0), 0.2, 0.34, 2.4, wood)
	BlockoutKit.cylinder(tree, Vector3(-0.45, 2.45, 0.0), 0.1, 0.16, 1.25, wood, Vector3(0.0, 0.0, 34.0))
	BlockoutKit.cylinder(tree, Vector3(0.42, 2.55, 0.1), 0.09, 0.15, 1.2, wood, Vector3(0.0, 0.0, -36.0))
	BlockoutKit.cylinder(tree, Vector3(0.05, 2.7, -0.36), 0.08, 0.13, 1.05, wood, Vector3(-32.0, 0.0, 0.0))
	# Canopy built from clustered leaf clouds, slightly flattened for a painterly silhouette.
	BlockoutKit.sphere(tree, Vector3(0.0, 3.55, 0.0), Vector3(1.65, 1.25, 1.5), leaf_a)
	BlockoutKit.sphere(tree, Vector3(-0.95, 3.15, 0.3), Vector3(1.05, 0.86, 0.95), leaf_b)
	BlockoutKit.sphere(tree, Vector3(0.95, 3.2, -0.15), Vector3(1.1, 0.88, 1.0), leaf_b)
	BlockoutKit.sphere(tree, Vector3(0.15, 4.18, 0.15), Vector3(1.08, 0.86, 1.0), leaf_c)
	BlockoutKit.sphere(tree, Vector3(-0.35, 3.5, -0.85), Vector3(1.0, 0.8, 0.85), leaf_c)
	BlockoutKit.sphere(tree, Vector3(0.55, 3.25, 0.95), Vector3(0.86, 0.72, 0.8), leaf_c)
	BlockoutKit.sphere(tree, Vector3(-0.55, 3.15, 0.95), Vector3(0.82, 0.68, 0.76), leaf_a)


func _build_flowers() -> void:
	var count := 22
	for i in count:
		var angle := _rng.randf_range(0.0, TAU)
		var radius := _rng.randf_range(6.0, 18.0)
		var pos := Vector3(cos(angle) * radius, 0.0, sin(angle) * radius + 2.0)
		if pos.distance_to(BROOK_CENTER) < 3.2 or pos.distance_to(FOLD_CENTER) < 4.0:
			continue
		_add_flower(pos, angle * 3.0, i % 3)


func _add_flower(pos: Vector3, variant: float, color_index_override: int = -1) -> void:
	var stem := BlockoutKit.toon(Color("4d7a43"), {"rim_strength": 0.2, "specular_strength": 0.02})
	var colors := [Color("fff0cf"), Color("f3bd5d"), Color("b688d6")]
	var petals := BlockoutKit.toon(colors[(abs(int(variant * 10.0)) + (color_index_override if color_index_override >= 0 else 0)) % 3], {"rim_strength": 0.35, "specular_strength": 0.05})
	var h := 0.22 + 0.1 * absf(sin(variant))
	BlockoutKit.cylinder(self, pos + Vector3(0.0, h * 0.5, 0.0), 0.018, 0.025, h, stem)
	BlockoutKit.sphere(self, pos + Vector3(0.0, h + 0.02, 0.0), Vector3(0.085, 0.05, 0.085), petals)
	BlockoutKit.sphere(self, pos + Vector3(0.0, h + 0.035, 0.0), Vector3(0.036, 0.032, 0.036), BlockoutKit.toon(Color("e8b04e"), {"rim_strength": 0.3}))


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

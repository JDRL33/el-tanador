extends Control

## Hand-drawn vector illustration for the main menu: Goliath towering on the
## right while David, small and steady, stands in front of him. Drawn with
## CanvasItem primitives in a 600x720 design space anchored to the bottom-right
## so it scales cleanly across phones and browsers without adding textures.

const DESIGN_SIZE := Vector2(600.0, 720.0)
const REFERENCE_STAGE := Vector2(1280.0, 720.0)

const C_BODY := Color("211017")
const C_BODY_DEEP := Color("14090f")
const C_ARMOR := Color("3a1c1e")
const C_ARMOR_LIGHT := Color("552b23")
const C_ARMOR_HI := Color("7c432a")
const C_RED := Color("8c2825")
const C_RED_DARK := Color("50191c")
const C_GOLD := Color("d99a54")
const C_RIM := Color("ffc57f")
const C_FOREGROUND := Color("120a10")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return

	# Never grow the giant past the 1280x720 stage scale, even on tall tablets.
	var scale_factor: float = minf(size.y / DESIGN_SIZE.y, size.x / REFERENCE_STAGE.x)
	var origin := Vector2(size.x - DESIGN_SIZE.x * scale_factor, size.y - DESIGN_SIZE.y * scale_factor)
	draw_set_transform(origin, 0.0, Vector2(scale_factor, scale_factor))

	_draw_spear()
	_draw_cape()
	_draw_back_leg()
	_draw_front_leg()
	_draw_skirt()
	_draw_torso()
	_draw_shield_arm()
	_draw_rear_arm()
	_draw_shoulders()
	_draw_head()
	_draw_david_and_stones()
	_draw_foreground()


# --- Goliath ---------------------------------------------------------------

func _draw_spear() -> void:
	draw_line(Vector2(514, 700), Vector2(506, 86), C_ARMOR_LIGHT, 10.0, true)
	draw_line(Vector2(517, 700), Vector2(509, 88), _a(C_RIM, 0.26), 2.5, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(496, 88), Vector2(505, 16), Vector2(515, 22), Vector2(520, 90), Vector2(508, 108)
	]), C_ARMOR_HI)
	draw_polyline(PackedVector2Array([
		Vector2(505, 20), Vector2(497, 88), Vector2(508, 104)
	]), _a(C_RIM, 0.55), 2.5, true)
	for y in [250.0, 560.0]:
		draw_line(Vector2(500, y), Vector2(518, y + 4), C_GOLD, 5.0, true)


func _draw_cape() -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(392, 206), Vector2(466, 232), Vector2(532, 318), Vector2(556, 430),
		Vector2(552, 520), Vector2(512, 602), Vector2(484, 558), Vector2(492, 470),
		Vector2(468, 372), Vector2(418, 298), Vector2(384, 260)
	]), C_RED_DARK)
	draw_colored_polygon(PackedVector2Array([
		Vector2(430, 236), Vector2(492, 292), Vector2(520, 382), Vector2(514, 486),
		Vector2(492, 540), Vector2(486, 450), Vector2(458, 350), Vector2(410, 276)
	]), C_RED)
	draw_polyline(PackedVector2Array([
		Vector2(466, 232), Vector2(532, 318), Vector2(556, 430), Vector2(552, 520), Vector2(512, 602)
	]), _a(C_RIM, 0.4), 4.0, true)


func _draw_back_leg() -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(352, 414), Vector2(424, 420), Vector2(442, 540), Vector2(374, 552)
	]), C_ARMOR)
	draw_colored_polygon(PackedVector2Array([
		Vector2(372, 538), Vector2(442, 530), Vector2(450, 682), Vector2(396, 694)
	]), C_ARMOR_LIGHT)
	_ellipse(Vector2(410, 542), Vector2(43, 34), C_ARMOR_HI, -0.15)
	_ellipse(Vector2(412, 546), Vector2(33, 24), C_ARMOR, -0.15)
	draw_colored_polygon(PackedVector2Array([
		Vector2(388, 684), Vector2(452, 674), Vector2(482, 706), Vector2(474, 716), Vector2(372, 716)
	]), C_BODY_DEEP)
	draw_line(Vector2(446, 552), Vector2(452, 676), _a(C_RIM, 0.3), 4.0, true)


func _draw_front_leg() -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(242, 410), Vector2(334, 420), Vector2(310, 546), Vector2(240, 544)
	]), C_ARMOR_LIGHT)
	draw_colored_polygon(PackedVector2Array([
		Vector2(234, 534), Vector2(322, 540), Vector2(270, 688), Vector2(192, 688)
	]), C_ARMOR)
	_ellipse(Vector2(276, 542), Vector2(50, 38), C_ARMOR_HI, -0.1)
	_ellipse(Vector2(278, 548), Vector2(38, 27), C_ARMOR_LIGHT, -0.1)
	draw_colored_polygon(PackedVector2Array([
		Vector2(188, 682), Vector2(274, 686), Vector2(286, 706), Vector2(272, 716), Vector2(146, 716), Vector2(154, 698)
	]), C_BODY_DEEP)
	draw_line(Vector2(242, 552), Vector2(198, 682), _a(C_RIM, 0.4), 5.0, true)


func _draw_skirt() -> void:
	var centers := [280.0, 308.0, 336.0, 364.0, 392.0, 420.0]
	for i in centers.size():
		var cx: float = centers[i]
		var bottom := 500.0 if i % 2 == 0 else 488.0
		var color := C_ARMOR if i % 2 == 0 else C_ARMOR_LIGHT
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - 14.0, 388), Vector2(cx + 14.0, 388), Vector2(cx + 12.0, bottom - 16.0),
			Vector2(cx, bottom), Vector2(cx - 12.0, bottom - 16.0)
		]), color)
		draw_line(Vector2(cx - 12.0, 400), Vector2(cx - 10.0, bottom - 18.0), _a(C_RIM, 0.22), 2.5, true)


func _draw_torso() -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(258, 420), Vector2(228, 338), Vector2(224, 270), Vector2(252, 220),
		Vector2(312, 192), Vector2(384, 190), Vector2(438, 210), Vector2(470, 256),
		Vector2(462, 336), Vector2(432, 420), Vector2(344, 436)
	]), C_BODY)

	# Cuirass
	draw_colored_polygon(PackedVector2Array([
		Vector2(244, 300), Vector2(258, 244), Vector2(318, 216), Vector2(388, 216),
		Vector2(440, 246), Vector2(450, 306), Vector2(420, 384), Vector2(334, 418), Vector2(264, 388)
	]), C_ARMOR)
	_ellipse(Vector2(306, 268), Vector2(78, 42), C_ARMOR_LIGHT, -0.14)
	_ellipse(Vector2(398, 264), Vector2(58, 38), C_ARMOR, 0.16)
	draw_polyline(PackedVector2Array([
		Vector2(258, 244), Vector2(318, 216), Vector2(388, 216), Vector2(440, 246)
	]), _a(C_RIM, 0.38), 4.0, true)
	draw_polyline(PackedVector2Array([
		Vector2(450, 306), Vector2(420, 384), Vector2(396, 402)
	]), _a(C_RIM, 0.28), 3.5, true)

	draw_line(Vector2(292, 344), Vector2(384, 350), _a(C_ARMOR_HI, 0.85), 4.0, true)
	draw_line(Vector2(288, 370), Vector2(396, 378), _a(C_ARMOR_HI, 0.7), 4.0, true)

	# Medallion
	_ellipse(Vector2(336, 310), Vector2(20, 23), C_ARMOR_HI)
	_ellipse(Vector2(336, 310), Vector2(12, 14), C_GOLD)

	# Belt
	draw_colored_polygon(PackedVector2Array([
		Vector2(256, 396), Vector2(434, 402), Vector2(438, 432), Vector2(252, 426)
	]), C_BODY_DEEP)
	_ellipse(Vector2(344, 414), Vector2(26, 16), C_ARMOR_HI)
	_ellipse(Vector2(344, 414), Vector2(15, 9), C_GOLD)


func _draw_shield_arm() -> void:
	_limb([Vector2(232, 268), Vector2(172, 348)], 50.0, C_ARMOR)
	_limb([Vector2(172, 348), Vector2(190, 396)], 44.0, C_ARMOR_LIGHT)
	_ellipse(Vector2(174, 350), Vector2(35, 33), C_ARMOR_HI, -0.3)
	_ellipse(Vector2(176, 352), Vector2(23, 21), C_ARMOR, -0.3)

	# Round shield with a warm sunlit rim
	_ellipse(Vector2(132, 380), Vector2(101, 119), _a(C_RIM, 0.55), -0.06)
	_ellipse(Vector2(136, 384), Vector2(96, 114), C_ARMOR_LIGHT, -0.06)
	_ellipse(Vector2(136, 384), Vector2(86, 103), C_ARMOR, -0.06)
	_ellipse(Vector2(136, 384), Vector2(74, 90), C_ARMOR_HI, -0.06)
	_ellipse(Vector2(136, 384), Vector2(68, 83), C_ARMOR, -0.06)
	_ellipse(Vector2(136, 384), Vector2(30, 36), C_BODY_DEEP, -0.06)
	_ellipse(Vector2(134, 382), Vector2(23, 28), C_ARMOR_HI, -0.06)
	_ellipse(Vector2(129, 375), Vector2(11, 13), _a(C_RIM, 0.55), -0.06)

	for i in 8:
		var angle := TAU * float(i) / 8.0 + 0.2
		var rivet := Vector2(136.0 + cos(angle) * 80.0, 384.0 + sin(angle) * 96.0)
		draw_circle(rivet, 3.2, _a(C_GOLD, 0.82))


func _draw_rear_arm() -> void:
	_limb([Vector2(452, 262), Vector2(506, 338)], 46.0, C_ARMOR)
	_limb([Vector2(506, 338), Vector2(506, 300)], 40.0, C_ARMOR_LIGHT)
	_ellipse(Vector2(507, 336), Vector2(31, 30), C_ARMOR_HI, 0.2)
	_ellipse(Vector2(508, 296), Vector2(25, 23), C_BODY)
	draw_line(Vector2(491, 300), Vector2(519, 292), C_GOLD, 4.0, true)


func _draw_shoulders() -> void:
	# Front (left) pauldron
	_ellipse(Vector2(228, 238), Vector2(77, 61), _a(C_RIM, 0.42), -0.18)
	_ellipse(Vector2(232, 244), Vector2(72, 56), C_ARMOR_LIGHT, -0.18)
	_ellipse(Vector2(224, 232), Vector2(54, 38), C_ARMOR, -0.26)

	# Rear (right) pauldron
	_ellipse(Vector2(458, 236), Vector2(67, 57), _a(C_RIM, 0.35), 0.2)
	_ellipse(Vector2(462, 240), Vector2(62, 52), C_ARMOR, 0.2)
	_ellipse(Vector2(466, 230), Vector2(44, 34), C_ARMOR_LIGHT, 0.25)


func _draw_head() -> void:
	_ellipse(Vector2(338, 190), Vector2(48, 34), C_BODY)

	# Head in three-quarter profile facing left
	_ellipse(Vector2(324, 152), Vector2(42, 50), C_BODY, -0.06)
	draw_colored_polygon(PackedVector2Array([
		Vector2(288, 142), Vector2(264, 164), Vector2(289, 170)
	]), C_BODY)
	draw_polyline(PackedVector2Array([
		Vector2(300, 190), Vector2(288, 172), Vector2(292, 156)
	]), _a(C_RIM, 0.28), 3.0, true)

	# Fierce glint under the brow
	draw_line(Vector2(296, 148), Vector2(311, 146), _a(C_RIM, 0.9), 3.0, true)
	draw_circle(Vector2(303, 147), 1.8, Color("1a0a0f"))

	# Beard
	draw_colored_polygon(PackedVector2Array([
		Vector2(288, 170), Vector2(318, 180), Vector2(360, 162), Vector2(368, 198),
		Vector2(350, 236), Vector2(320, 246), Vector2(298, 222), Vector2(282, 188)
	]), C_BODY_DEEP)
	draw_line(Vector2(300, 196), Vector2(310, 226), C_ARMOR, 3.0, true)
	draw_line(Vector2(322, 192), Vector2(328, 232), C_ARMOR, 3.0, true)
	draw_line(Vector2(344, 184), Vector2(342, 222), C_ARMOR, 3.0, true)

	# Bronze helmet
	_ellipse(Vector2(324, 122), Vector2(56, 46), C_ARMOR_LIGHT, -0.06)
	_ellipse(Vector2(320, 126), Vector2(50, 36), C_ARMOR, -0.06)
	draw_polyline(PackedVector2Array([
		Vector2(275, 132), Vector2(305, 126), Vector2(378, 130)
	]), C_GOLD, 6.0, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(270, 130), Vector2(286, 134), Vector2(294, 188), Vector2(278, 178)
	]), C_ARMOR_LIGHT)
	draw_colored_polygon(PackedVector2Array([
		Vector2(362, 130), Vector2(376, 126), Vector2(378, 180), Vector2(362, 190)
	]), C_ARMOR)
	draw_polyline(PackedVector2Array([
		Vector2(278, 110), Vector2(296, 88), Vector2(330, 78), Vector2(366, 88)
	]), _a(C_RIM, 0.45), 4.0, true)

	# Crimson crest sweeping backwards
	_limb([Vector2(296, 100), Vector2(312, 78), Vector2(342, 72), Vector2(376, 84), Vector2(404, 110), Vector2(426, 148)], 18.0, C_RED)
	_limb([Vector2(300, 96), Vector2(316, 74), Vector2(346, 68), Vector2(380, 82), Vector2(408, 108)], 6.0, C_RED_DARK)
	_limb([Vector2(314, 77), Vector2(342, 70), Vector2(376, 82), Vector2(406, 108), Vector2(429, 150)], 3.5, _a(C_RIM, 0.42))


# --- David and the sling ---------------------------------------------------

func _draw_david_and_stones() -> void:
	# Five stones arcing toward the giant's brow (one per stone, subtle).
	var p0 := Vector2(82, 596)
	var p1 := Vector2(118, 240)
	var p2 := Vector2(284, 128)
	for i in range(1, 10):
		var t := float(i) / 10.0
		var point := _quadratic(p0, p1, p2, t)
		var radius := lerpf(2.2, 4.4, t)
		draw_circle(point, radius, _a(C_RIM, 0.10 + 0.36 * t))

	# Legs and sandals
	draw_line(Vector2(46, 686), Vector2(42, 656), C_BODY_DEEP, 7.0, true)
	draw_line(Vector2(57, 686), Vector2(60, 654), C_BODY_DEEP, 7.0, true)
	draw_line(Vector2(40, 688), Vector2(54, 688), C_BODY_DEEP, 5.0, true)
	draw_line(Vector2(55, 688), Vector2(68, 688), C_BODY_DEEP, 5.0, true)

	# Tunic
	draw_colored_polygon(PackedVector2Array([
		Vector2(38, 622), Vector2(62, 620), Vector2(69, 662), Vector2(32, 664)
	]), C_ARMOR_LIGHT)
	draw_line(Vector2(35, 658), Vector2(66, 657), _a(C_RIM, 0.35), 2.5, true)
	_ellipse(Vector2(50, 615), Vector2(13, 16), C_ARMOR, -0.1)
	draw_line(Vector2(39, 636), Vector2(62, 635), C_GOLD, 3.0, true)

	# Head and hair
	draw_circle(Vector2(53, 593), 11.0, C_BODY)
	draw_colored_polygon(PackedVector2Array([
		Vector2(43, 592), Vector2(48, 582), Vector2(62, 583), Vector2(66, 596), Vector2(58, 591)
	]), C_BODY_DEEP)

	# Raised arm whirling the sling
	_limb([Vector2(59, 610), Vector2(72, 600), Vector2(80, 594)], 5.5, C_BODY)
	draw_arc(Vector2(88, 592), 13.0, -1.2, 2.4, 20, _a(C_RIM, 0.65), 2.2, true)
	draw_circle(Vector2(80, 594), 3.0, _a(C_RIM, 0.8))

	# Warm rim light on his sun-facing side
	draw_arc(Vector2(53, 593), 11.0, -0.9, 0.7, 12, _a(C_RIM, 0.45), 2.0, true)
	draw_line(Vector2(63, 626), Vector2(66, 652), _a(C_RIM, 0.3), 2.5, true)


func _draw_foreground() -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, 680), Vector2(70, 688), Vector2(160, 694), Vector2(250, 704),
		Vector2(350, 698), Vector2(460, 682), Vector2(540, 668), Vector2(600, 660),
		Vector2(600, 720), Vector2(0, 720)
	]), C_FOREGROUND)


# --- Drawing helpers -------------------------------------------------------

func _ellipse(center: Vector2, radii: Vector2, color: Color, rotation: float = 0.0, segments: int = 44) -> void:
	var points := PackedVector2Array()
	points.resize(segments)
	for i in segments:
		var angle := TAU * float(i) / float(segments)
		var offset := Vector2(cos(angle) * radii.x, sin(angle) * radii.y).rotated(rotation)
		points[i] = center + offset
	draw_colored_polygon(points, color)


func _limb(points: Array, width: float, color: Color) -> void:
	if points.size() < 2:
		return
	draw_polyline(PackedVector2Array(points), color, width, true)
	for point in points:
		draw_circle(point, width * 0.5, color)


func _quadratic(p0: Vector2, p1: Vector2, p2: Vector2, t: float) -> Vector2:
	var inverse := 1.0 - t
	return (inverse * inverse * p0) + (2.0 * inverse * t * p1) + (t * t * p2)


func _a(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, alpha)

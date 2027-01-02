class_name WorldKit
extends RefCounted

## Environment set-dressing helpers: sculpted trees, bushes, boulders, reeds,
## instanced grass and flowers, pollen motes and stylised clouds.


# --- Materials --------------------------------------------------------------

static func leaf_material(color: Color, outline: float = 0.0) -> ShaderMaterial:
	var opts := {
		"shadow_tint": Color(0.14, 0.22, 0.32), "rim_color": Color(1.0, 0.9, 0.58),
		"rim_strength": 0.42, "specular_strength": 0.04, "sheen": 0.04, "cool_rim_strength": 0.1,
	}
	if outline > 0.0:
		opts["outline"] = outline
		opts["outline_color"] = Color("1c2618")
	return BlockoutKit.toon(color, opts)


static func wood_material(color: Color = Color("6b4a32")) -> ShaderMaterial:
	return BlockoutKit.toon(color, {
		"shadow_tint": Color(0.2, 0.16, 0.3), "rim_color": Color(1.0, 0.78, 0.5),
		"rim_strength": 0.34, "specular_strength": 0.08, "outline": 0.01, "outline_color": Color("231712"),
	})


static func rock_material(color: Color) -> ShaderMaterial:
	return BlockoutKit.toon(color, {
		"shadow_tint": Color(0.26, 0.25, 0.42), "rim_color": Color(1.0, 0.86, 0.64),
		"rim_strength": 0.34, "specular_strength": 0.1, "shininess": 16.0,
		"outline": 0.008, "outline_color": Color("1f1a20"),
	})


# --- Trees ------------------------------------------------------------------

## Builds a sculpted tree (variant 0: broad oak, 1: tall poplar, 2: olive).
static func tree(parent: Node3D, pos: Vector3, size_scale: float, variant: int, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	root.name = "Tree"
	root.position = pos
	root.scale = Vector3.ONE * size_scale
	parent.add_child(root)

	var bark := wood_material(Color("6a4a32") if variant != 2 else Color("7a6650"))
	var leaf_a: ShaderMaterial
	var leaf_b: ShaderMaterial
	var leaf_c: ShaderMaterial
	if variant == 2:
		leaf_a = leaf_material(Color("6f8a6a"), 0.014)
		leaf_b = leaf_material(Color("829b78"), 0.014)
		leaf_c = leaf_material(Color("9aad85"))
	elif variant == 1:
		leaf_a = leaf_material(Color("456b42"), 0.014)
		leaf_b = leaf_material(Color("58804c"), 0.014)
		leaf_c = leaf_material(Color("6f9458"))
	else:
		leaf_a = leaf_material(Color("4b7040"), 0.017)
		leaf_b = leaf_material(Color("5f8749"), 0.017)
		leaf_c = leaf_material(Color("7da05b"))
	var leaf_mats := [leaf_a, leaf_b, leaf_c, leaf_b, leaf_a, leaf_c]

	if variant == 1:
		# Tall poplar: slender trunk and a columnar crown.
		SculptKit.add(root, SculptKit.tube([
			Vector3(0.0, 0.0, 0.0), Vector3(0.06, 0.9, 0.02), Vector3(0.0, 2.2, -0.03), Vector3(0.05, 3.6, 0.02), Vector3(0.0, 4.8, 0.0),
		], [0.36, 0.24, 0.18, 0.12, 0.05], 12, true, Vector3.UP), bark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Trunk")
		for i in 4:
			var a := TAU * float(i) / 4.0 + 0.5
			SculptKit.add(root, SculptKit.tube([Vector3(0.0, 0.12, 0.0), Vector3(sin(a) * 0.34, 0.03, cos(a) * 0.34), Vector3(sin(a) * 0.5, -0.02, cos(a) * 0.5)], [0.16, 0.11, 0.04], 8, true, Vector3.UP), bark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Root")
		var tiers := 10
		for i in tiers:
			var t := float(i) / float(tiers - 1)
			var y := lerpf(2.4, 6.4, t)
			var rad := sin(lerpf(0.15, 0.92, t) * PI) * 1.05 + 0.35
			var off := Vector3(rng.randf_range(-0.22, 0.22), 0.0, rng.randf_range(-0.22, 0.22))
			var rad_v := Vector3(rad * 0.86, 0.72, rad * 0.86)
			SculptKit.add(root, SculptKit.sculpted_sphere(rad_v, 8, 14, _lumpy(1.15, rng.randf_range(0.0, 6.0))), leaf_mats[i % leaf_mats.size()], Vector3(off.x, y, off.z), Vector3(rng.randf_range(-12.0, 12.0), rng.randf_range(0.0, 180.0), 0.0), Vector3.ONE, "Crown%d" % i)
		return root

	# Broad oak / olive.
	var trunk_h := 2.5 if variant != 2 else 2.0
	var lean := Vector3(0.22, 0.0, -0.12) if variant == 2 else Vector3(0.04, 0.0, -0.02)
	SculptKit.add(root, SculptKit.tube([
		Vector3(0.0, 0.0, 0.0), Vector3(0.05, 0.5, 0.02), Vector3(lean.x * 0.6, 1.3, lean.z * 0.6), Vector3(lean.x, 2.0, lean.z), Vector3(lean.x + 0.05, trunk_h + 0.5, lean.z),
	], [0.48 if variant != 2 else 0.38, 0.33, 0.25, 0.21, 0.13], 12, true, Vector3.UP), bark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Trunk")
	for i in 4:
		var a := TAU * float(i) / 4.0 + rng.randf_range(-0.2, 0.2)
		SculptKit.add(root, SculptKit.tube([Vector3(0.0, 0.16, 0.0), Vector3(sin(a) * 0.42, 0.04, cos(a) * 0.42), Vector3(sin(a) * 0.66, -0.02, cos(a) * 0.66)], [0.2, 0.13, 0.045], 8, true, Vector3.UP), bark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Root")
	var crown_center := Vector3(lean.x + 0.05, trunk_h + 1.4, lean.z)
	var clusters: Array = []
	if variant == 2:
		# Gnarled olive: wide, flatter silver-green crown.
		clusters = [
			[Vector3(0.0, 0.2, 0.0), 1.45, 0.86], [Vector3(-1.1, 0.0, 0.25), 1.0, 0.72], [Vector3(1.05, -0.05, -0.2), 1.05, 0.72],
			[Vector3(0.2, -0.1, 0.95), 0.92, 0.68], [Vector3(-0.25, 0.05, -0.95), 0.95, 0.68], [Vector3(-0.7, 0.55, -0.4), 0.85, 0.64],
			[Vector3(0.75, 0.5, 0.45), 0.85, 0.64], [Vector3(0.05, 0.7, 0.1), 0.9, 0.62],
		]
	else:
		clusters = [
			[Vector3(0.0, 0.25, 0.0), 1.75, 0.86], [Vector3(-1.2, 0.0, 0.35), 1.15, 0.78], [Vector3(1.2, -0.05, -0.25), 1.2, 0.78],
			[Vector3(0.25, -0.15, 1.15), 1.05, 0.74], [Vector3(-0.3, 0.05, -1.1), 1.08, 0.74], [Vector3(-0.85, 0.75, -0.45), 0.95, 0.7],
			[Vector3(0.9, 0.7, 0.55), 0.95, 0.7], [Vector3(0.05, 0.95, 0.1), 1.05, 0.7], [Vector3(-0.5, -0.3, 0.9), 0.82, 0.66],
			[Vector3(0.65, -0.25, -0.85), 0.85, 0.66], [Vector3(-1.25, 0.45, 0.9), 0.7, 0.6], [Vector3(1.35, 0.35, 0.75), 0.7, 0.6],
		]
	for i in clusters.size():
		var c: Array = clusters[i]
		var off: Vector3 = c[0]
		var rad: float = c[1]
		var flat: float = c[2]
		var radii := Vector3(rad, rad * flat, rad)
		var lump := _lumpy(1.22, rng.randf_range(0.0, 6.0))
		SculptKit.add(root, SculptKit.sculpted_sphere(radii, 9, 16, lump), leaf_mats[i % leaf_mats.size()], crown_center + off, Vector3(rng.randf_range(-10.0, 10.0), rng.randf_range(0.0, 180.0), 0.0), Vector3.ONE, "Crown%d" % i)
	# Visible limbs reaching into the crown.
	for i in 3:
		var a := TAU * float(i) / 3.0 + 0.6
		var tip := crown_center + Vector3(cos(a) * 1.1, -0.2 + 0.15 * float(i), sin(a) * 1.1)
		SculptKit.add(root, SculptKit.tube([Vector3(lean.x, trunk_h - 0.1, lean.z), Vector3(lean.x + cos(a) * 0.5, trunk_h + 0.55, lean.z + sin(a) * 0.5), tip], [0.17, 0.12, 0.05], 8, true, Vector3.UP), bark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Limb%d" % i)
	return root


static func _lumpy(strength: float, seed_value: float) -> Callable:
	return func(pos: Vector3, dir: Vector3) -> Vector3:
		var n := sin(dir.x * 5.1 + seed_value) * sin(dir.y * 4.3 + seed_value * 1.7) * sin(dir.z * 5.7 + seed_value * 0.6)
		var n2 := sin(dir.x * 11.0 + seed_value * 2.0 + dir.y * 7.0)
		return pos * (1.0 + (strength - 1.0) * (0.65 * n + 0.35 * n2))


## Small leafy bush.
static func bush(parent: Node3D, pos: Vector3, size_scale: float, rng: RandomNumberGenerator, palette: int = 0) -> Node3D:
	var root := Node3D.new()
	root.name = "Bush"
	root.position = pos
	root.scale = Vector3.ONE * size_scale
	parent.add_child(root)
	var mats: Array
	if palette == 0:
		mats = [leaf_material(Color("527746"), 0.012), leaf_material(Color("698f52")), leaf_material(Color("86a862"))]
	else:
		mats = [leaf_material(Color("6f8c65"), 0.012), leaf_material(Color("839e73")), leaf_material(Color("98af80"))]
	var count := 5
	for i in count:
		var a := TAU * float(i) / float(count) + rng.randf_range(-0.3, 0.3)
		var d := rng.randf_range(0.15, 0.42) if i > 0 else 0.0
		var y := rng.randf_range(0.22, 0.45) if i > 0 else 0.48
		var r := rng.randf_range(0.34, 0.46) if i > 0 else 0.52
		SculptKit.add(root, SculptKit.sculpted_sphere(Vector3(r, r * 0.78, r), 8, 14, _lumpy(1.16, rng.randf_range(0.0, 6.0))), mats[i % mats.size()], Vector3(cos(a) * d, y, sin(a) * d), Vector3(rng.randf_range(-8.0, 8.0), rng.randf_range(0.0, 180.0), 0.0), Vector3.ONE, "BushCluster%d" % i)
	return root


## Sculpted boulder cluster. Returns the root node.
static func boulder(parent: Node3D, pos: Vector3, size: Vector3, material: Material, rng: RandomNumberGenerator, with_satellite: bool = true) -> Node3D:
	var root := Node3D.new()
	root.name = "Boulder"
	root.position = pos
	parent.add_child(root)
	var lump := _lumpy(1.26, rng.randf_range(0.0, 6.0))
	SculptKit.add(root, SculptKit.sculpted_sphere(Vector3(size.x, size.y, size.z), 10, 16, lump), material, Vector3.ZERO, Vector3(rng.randf_range(-8.0, 8.0), rng.randf_range(0.0, 180.0), rng.randf_range(-8.0, 8.0)), Vector3.ONE, "Main")
	if with_satellite:
		var a := rng.randf_range(0.0, TAU)
		var off := Vector3(cos(a) * size.x * 0.85, -size.y * 0.25, sin(a) * size.z * 0.85)
		var s := Vector3(size.x * 0.52, size.y * 0.56, size.z * 0.5)
		SculptKit.add(root, SculptKit.sculpted_sphere(s, 8, 12, _lumpy(1.22, rng.randf_range(0.0, 6.0))), material, off, Vector3(rng.randf_range(-10.0, 10.0), rng.randf_range(0.0, 180.0), 0.0), Vector3.ONE, "Satellite")
		if size.x > 0.7:
			var off2 := Vector3(cos(a + 2.3) * size.x * 0.7, -size.y * 0.32, sin(a + 2.3) * size.z * 0.7)
			SculptKit.add(root, SculptKit.sculpted_sphere(s * 0.55, 8, 12, _lumpy(1.25, rng.randf_range(0.0, 6.0))), material, off2, Vector3(0.0, rng.randf_range(0.0, 180.0), 0.0), Vector3.ONE, "Chip")
	return root


# --- Reeds / aquatic plants -------------------------------------------------

static func reed_cluster(parent: Node3D, pos: Vector3, rng: RandomNumberGenerator, count: int = 6, height: float = 1.0) -> void:
	var root := Node3D.new()
	root.name = "Reeds"
	root.position = pos
	parent.add_child(root)
	var stem_mat := BlockoutKit.toon(Color("6d8f4b"), {"shadow_tint": Color(0.18, 0.26, 0.3), "rim_color": Color(1.0, 0.9, 0.6), "rim_strength": 0.3})
	var head_mat := BlockoutKit.toon(Color("7a4d2e"), {"shadow_tint": Color(0.24, 0.16, 0.22), "rim_color": Color(1.0, 0.76, 0.46), "rim_strength": 0.34})
	for i in count:
		var a := rng.randf_range(0.0, TAU)
		var d := rng.randf_range(0.0, 0.32)
		var h := height * rng.randf_range(0.75, 1.2)
		var base := Vector3(cos(a) * d, 0.0, sin(a) * d)
		var bend := Vector3(rng.randf_range(-0.1, 0.1), 0.0, rng.randf_range(-0.1, 0.1))
		var path := [base, base + Vector3(bend.x * 0.4, h * 0.5, bend.z * 0.4), base + Vector3(bend.x, h, bend.z)]
		SculptKit.add(root, SculptKit.tube(path, [0.022, 0.017, 0.009], 6, true, Vector3.UP), stem_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Stem")
		if i % 2 == 0:
			var head_pos: Vector3 = base + Vector3(bend.x, h, bend.z)
			SculptKit.add(root, SculptKit.sculpted_sphere(Vector3(0.042, 0.13, 0.042), 7, 10), head_mat, head_pos + Vector3(0.0, -0.03, 0.0), Vector3(rng.randf_range(-8.0, 8.0), 0.0, rng.randf_range(-8.0, 8.0)), Vector3.ONE, "Cattail")
		else:
			var leaf_path := [base + Vector3(0.02, 0.0, 0.0), base + Vector3(0.1, h * 0.42, 0.05), base + Vector3(0.22, h * 0.66, 0.12)]
			SculptKit.add(root, SculptKit.tube(leaf_path, [Vector2(0.008, 0.03), Vector2(0.007, 0.035), Vector2(0.003, 0.008)], 6, true, Vector3(1.0, 0.0, 0.5)), stem_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Leaf")


# --- Instanced grass and flowers -------------------------------------------

static func _tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in 5:
		var a := TAU * float(b) / 5.0 + 0.4 * float(b % 2)
		var dir := Vector3(cos(a), 0.0, sin(a))
		var side := Vector3(-dir.z, 0.0, dir.x)
		var h := 0.11 + 0.05 * float((b * 3) % 4)
		var w := 0.02
		var lean := dir * (0.04 + 0.02 * float(b % 3))
		var p0 := dir * 0.025 - side * w
		var p1 := dir * 0.025 + side * w
		var pm := dir * 0.025 + dir * (0.02 + 0.012 * float(b % 2)) + Vector3(0.0, h * 0.55, 0.0)
		var pt := dir * 0.025 + lean + Vector3(0.0, h, 0.0)
		var c0 := Color(0.74, 0.74, 0.74, 1.0)
		var c1 := Color(1.0, 1.0, 1.0, 1.0)
		for tri in [[p0, p1, pm, c0, c0, c1], [p0, pm, pt, c0, c1, c1]]:
			var t: Array = tri
			var verts := [t[0], t[1], t[2]]
			var cols := [t[3], t[4], t[5]]
			for k in 3:
				st.set_color(cols[k])
				st.set_uv(Vector2(float(k) / 2.0, 0.0))
				st.add_vertex(verts[k])
	# Finish triangles with explicit indices.
	var mesh := ArrayMesh.new()
	st.generate_normals()
	mesh = st.commit()
	return mesh


## Scatters instanced grass tufts. `filter` receives a Vector3 and returns bool.
static func grass_field(parent: Node3D, center: Vector3, r_min: float, r_max: float, count: int, seed_value: int, filter: Callable = Callable(), palette_override: Array = []) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var mesh := _tuft_mesh()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var palette: Array = [Color("7fae5e"), Color("90be6a"), Color("6d9e56"), Color("a9c873"), Color("88b866")]
	if not palette_override.is_empty():
		palette = palette_override
	var attempts := 0
	while transforms.size() < count and attempts < count * 8:
		attempts += 1
		var a := rng.randf_range(0.0, TAU)
		var d := sqrt(rng.randf_range(r_min * r_min, r_max * r_max))
		var pos := center + Vector3(cos(a) * d, 0.0, sin(a) * d)
		if filter.is_valid() and not bool(filter.call(pos)):
			continue
		var sc := rng.randf_range(0.72, 1.18)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc, sc * rng.randf_range(0.85, 1.3), sc))
		transforms.append(Transform3D(basis, pos))
		var col: Color = palette[rng.randi_range(0, palette.size() - 1)]
		colors.append(Color(col.r * rng.randf_range(0.86, 1.05), col.g * rng.randf_range(0.88, 1.04), col.b * rng.randf_range(0.85, 1.02), 1.0))
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "GrassField"
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)


static func _flower_mesh(petal: Color, center_col: Color, stem_col: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verts: Array = []
	var cols: Array = []
	var h := 0.3
	# Stem: two crossed tapered quads.
	for cross in 2:
		var a := 0.8 * float(cross)
		var side := Vector3(cos(a), 0.0, sin(a)) * 0.013
		var base_l := -side
		var base_r := side
		var top_l := Vector3(0.0, h, 0.0) - side * 0.6
		var top_r := Vector3(0.0, h, 0.0) + side * 0.6
		var dark := Color(stem_col.r * 0.7, stem_col.g * 0.7, stem_col.b * 0.7, 1.0)
		_add_quad(st, base_l, base_r, top_r, top_l, dark, dark, stem_col, stem_col)
	# Petals: five tilted diamonds around the flower center.
	var top := Vector3(0.0, h, 0.0)
	for p in 5:
		var a := TAU * float(p) / 5.0
		var dir := Vector3(cos(a), 0.0, sin(a))
		var perp := Vector3(-dir.z, 0.0, dir.x)
		var tip := top + dir * 0.085 + Vector3(0.0, 0.03, 0.0)
		var mid_a := top + dir * 0.04 + perp * 0.04 + Vector3(0.0, 0.006, 0.0)
		var mid_b := top + dir * 0.04 - perp * 0.04 + Vector3(0.0, 0.006, 0.0)
		var c_tip := petal.lightened(0.22)
		_add_quad(st, mid_a, mid_b, tip, top + dir * 0.01, petal, petal, c_tip, petal)
		_add_quad(st, mid_b, mid_a, top + dir * 0.01, tip, petal, petal, petal, c_tip)
	# Center: tiny octahedron.
	var c := top + Vector3(0.0, 0.022, 0.0)
	var r := 0.026
	var pts := [Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(0, r, 0), Vector3(0, -r, 0), Vector3(0, 0, r), Vector3(0, 0, -r)]
	var tris := [[2, 0, 4], [2, 4, 1], [2, 1, 5], [2, 5, 0], [3, 4, 0], [3, 1, 4], [3, 5, 1], [3, 0, 5]]
	for tri in tris:
		for k in tri:
			verts.append(c + (pts[k] as Vector3) * 1.0)
			cols.append(center_col)
	for i in verts.size():
		st.set_color(cols[i])
		st.add_vertex(verts[i])
	st.generate_normals()
	return st.commit()


static func _add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	var pts := [[a, ca], [b, cb], [c, cc], [a, ca], [c, cc], [d, cd]]
	for pr in pts:
		st.set_color(pr[1])
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(pr[0])


## Scatters instanced wildflowers of several colours.
static func flower_field(parent: Node3D, center: Vector3, r_min: float, r_max: float, count: int, seed_value: int, filter: Callable = Callable()) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var kinds := [
		{"petal": Color("fff1d2"), "center": Color("f2b84b"), "count": 0, "mm": null},
		{"petal": Color("f2bb5e"), "center": Color("b96a2c"), "count": 0, "mm": null},
		{"petal": Color("b88bd9"), "center": Color("f2c95e"), "count": 0, "mm": null},
	]
	var lists: Array = [[], [], []]
	var attempts := 0
	var total := 0
	while total < count and attempts < count * 10:
		attempts += 1
		var a := rng.randf_range(0.0, TAU)
		var d := sqrt(rng.randf_range(r_min * r_min, r_max * r_max))
		var pos := center + Vector3(cos(a) * d, 0.0, sin(a) * d)
		if filter.is_valid() and not bool(filter.call(pos)):
			continue
		var kind := rng.randi_range(0, 2)
		lists[kind].append([pos, rng.randf_range(0.8, 1.45), rng.randf_range(0.0, TAU)])
		total += 1
	for k in 3:
		var items: Array = lists[k]
		if items.is_empty():
			continue
		var mesh := _flower_mesh(kinds[k]["petal"], kinds[k]["center"], Color("4f7a44"))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = items.size()
		for i in items.size():
			var it: Array = items[i]
			var sc: float = it[1]
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(it[2])).scaled(Vector3(sc, sc, sc)), it[0]))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Flowers%d" % k
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mmi)


# --- Atmospheric extras ------------------------------------------------------

## Drifting sunlit pollen / dust motes.
static func pollen(parent: Node3D, center: Vector3, extents: Vector3, color: Color, amount: int = 42, size: float = 0.05) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Pollen"
	p.position = center
	p.amount = amount
	p.lifetime = 14.0
	p.preprocess = 8.0
	p.randomness = 0.8
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.direction = Vector3(1.0, 0.25, 0.35)
	p.spread = 70.0
	p.gravity = Vector3(0.0, 0.015, 0.0)
	p.initial_velocity_min = 0.04
	p.initial_velocity_max = 0.22
	p.angular_velocity_min = -40.0
	p.angular_velocity_max = 40.0
	p.damping_min = 0.02
	p.damping_max = 0.08
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.45
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	p.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(color.r, color.g, color.b, 0.75)
	p.material_override = mat
	p.color = color
	parent.add_child(p)
	return p


## Soft painterly cloud built from overlapping flattened puffs.
static func cloud(parent: Node3D, pos: Vector3, size_scale: float, tint: Color, seed_value: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Cloud"
	root.position = pos
	root.scale = Vector3.ONE * size_scale
	parent.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var mat := BlockoutKit.toon(tint, {
		"shadow_tint": Color(tint.r * 0.74, tint.g * 0.7, tint.b * 0.82), "rim_color": Color(1.0, 0.88, 0.72),
		"rim_strength": 0.5, "specular_strength": 0.02, "emission_color": tint, "emission_strength": 0.1,
		"cool_rim_strength": 0.05,
	})
	var mat_low := BlockoutKit.toon(Color(tint.r * 0.86, tint.g * 0.8, tint.b * 0.88), {
		"shadow_tint": Color(tint.r * 0.62, tint.g * 0.58, tint.b * 0.74), "rim_strength": 0.36,
		"specular_strength": 0.02, "emission_color": tint, "emission_strength": 0.05,
	})
	var puffs := 6
	for i in puffs:
		var t := float(i) / float(puffs - 1) - 0.5
		var off := Vector3(t * 7.5 + rng.randf_range(-0.4, 0.4), 0.5 * sin((t + 0.5) * PI) + rng.randf_range(-0.2, 0.2), rng.randf_range(-0.9, 0.9))
		var r := 1.5 + 1.2 * sin((t + 0.5) * PI) + rng.randf_range(-0.2, 0.3)
		SculptKit.add(root, SculptKit.sculpted_sphere(Vector3(r * 1.25, r * 0.62, r), 8, 14, _lumpy(1.14, rng.randf_range(0.0, 6.0))), mat if i % 2 == 0 else mat_low, off, Vector3.ZERO, Vector3.ONE, "Puff%d" % i)
	return root

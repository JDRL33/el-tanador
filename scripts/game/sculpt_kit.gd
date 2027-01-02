class_name SculptKit
extends RefCounted

## Procedural "sculpting" toolkit: generates smooth, UV-mapped meshes (lofted
## volumes, arcs, tubes, ribbons and sculpted spheres) with proper normals so
## characters read as continuous sculpted forms instead of stacked primitives.


# --- Mesh assembly ----------------------------------------------------------

static func _commit(verts: PackedVector3Array, uvs: PackedVector2Array, indices: PackedInt32Array, flip: bool = false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in verts.size():
		st.set_uv(uvs[i] if i < uvs.size() else Vector2.ZERO)
		st.set_smooth_group(0)
		st.add_vertex(verts[i])
	for i in range(0, indices.size(), 3):
		if flip:
			st.add_index(indices[i])
			st.add_index(indices[i + 1])
			st.add_index(indices[i + 2])
		else:
			st.add_index(indices[i])
			st.add_index(indices[i + 2])
			st.add_index(indices[i + 1])
	st.generate_normals()
	return st.commit()


## Builds a smooth mesh from a list of rings (each ring is an Array of Vector3
## with the same point count). Rings advance "upwards" relative to the shape.
## Caps are optional Vector3 centers for the first and last ring.
static func rings_mesh(rings: Array, cap_start_center = null, cap_end_center = null, closed: bool = true, flip: bool = false, v_from: float = 0.0, v_to: float = 1.0, u_from: float = 0.0, u_to: float = 1.0) -> ArrayMesh:
	var ring_count := rings.size()
	if ring_count < 2:
		return ArrayMesh.new()
	var seg: int = (rings[0] as Array).size()
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	for i in ring_count:
		var ring: Array = rings[i]
		var v := lerpf(v_from, v_to, float(i) / float(ring_count - 1))
		for j in seg:
			verts.append(ring[j])
			uvs.append(Vector2(lerpf(u_from, u_to, float(j) / float(seg)), v))
	var idx := PackedInt32Array()
	var cols := seg if closed else seg - 1
	for i in ring_count - 1:
		for j in cols:
			var j2 := (j + 1) % seg
			var a := i * seg + j
			var b := i * seg + j2
			var c := (i + 1) * seg + j
			var d := (i + 1) * seg + j2
			idx.append(a); idx.append(b); idx.append(c)
			idx.append(b); idx.append(d); idx.append(c)
	if cap_start_center != null:
		var start_c: Vector3 = cap_start_center
		var ci := verts.size()
		verts.append(start_c)
		uvs.append(Vector2(0.5, v_from))
		for j in seg:
			var j2 := (j + 1) % seg
			idx.append(ci); idx.append(j2); idx.append(j)
	if cap_end_center != null:
		var end_c: Vector3 = cap_end_center
		var ci2 := verts.size()
		verts.append(end_c)
		uvs.append(Vector2(0.5, v_to))
		var base := (ring_count - 1) * seg
		for j in seg:
			var j2 := (j + 1) % seg
			idx.append(ci2); idx.append(base + j); idx.append(base + j2)
	return _commit(verts, uvs, idx, flip)


static func _ring_center(ring: Array) -> Vector3:
	var sum := Vector3.ZERO
	for p in ring:
		sum += p
	return sum / float(maxi(ring.size(), 1))


static func _ellipse_point(theta: float, rx: float, rz: float, cx: float, cz: float, n: float, fold: float = 0.0, folds: int = 0, phase: float = 0.0) -> Vector2:
	var s := sin(theta)
	var c := cos(theta)
	var ex := 2.0 / maxf(n, 0.5)
	var px := signf(s) * pow(absf(s), ex) * rx
	var pz := signf(c) * pow(absf(c), ex) * rz
	if fold != 0.0 and folds > 0:
		var k := 1.0 + fold * sin(float(folds) * theta + phase)
		px *= k
		pz *= k
	return Vector2(cx + px, cz + pz)


static func _section_rings(sections: Array, segments: int, arc_start: float = 0.0, arc_end: float = TAU, closed: bool = true) -> Array:
	var rings: Array = []
	for section in sections:
		var d: Dictionary = section
		var y: float = d.get("y", 0.0)
		var rx: float = d.get("rx", 0.1)
		var rz: float = d.get("rz", rx)
		var cx: float = d.get("cx", 0.0)
		var cz: float = d.get("cz", 0.0)
		var n: float = d.get("n", 2.0)
		var fold: float = d.get("fold", 0.0)
		var folds: int = int(d.get("folds", 0))
		var phase: float = d.get("phase", 0.0)
		var ring: Array = []
		var count := segments if closed else segments + 1
		for j in count:
			var t := float(j) / float(segments)
			var theta := lerpf(arc_start, arc_end, t)
			var p := _ellipse_point(theta, rx, rz, cx, cz, n, fold, folds, phase)
			ring.append(Vector3(p.x, y, p.y))
		rings.append(ring)
	return rings


## Vertical loft around the Y axis. Section keys: y, rx, rz, [cx, cz, n, fold,
## folds, phase]. The front of the character is +Z (theta = 0).
static func vertical_loft(sections: Array, segments: int = 24, cap_bottom: bool = true, cap_top: bool = true) -> ArrayMesh:
	var rings := _section_rings(sections, segments)
	var start_c = _ring_center(rings[0]) if cap_bottom else null
	var end_c = _ring_center(rings[rings.size() - 1]) if cap_top else null
	return rings_mesh(rings, start_c, end_c)


## Open or closed partial-arc loft (capes, mantles, draped cloth). Angles are
## measured from the front (+Z) toward +X.
static func arc_loft(sections: Array, arc_start: float, arc_end: float, segments: int = 20, cap_bottom: bool = false, cap_top: bool = false) -> ArrayMesh:
	var rings := _section_rings(sections, segments, arc_start, arc_end, false)
	return rings_mesh(rings, null, null, false, false) if (not cap_bottom and not cap_top) else rings_mesh(rings, _ring_center(rings[0]) if cap_bottom else null, _ring_center(rings[rings.size() - 1]) if cap_top else null, false)


## Sculpted ellipsoid. `deform` receives (pos: Vector3, dir: Vector3) and returns
## the modified local position. Builds shared-vertex rings for clean normals.
static func sculpted_sphere(radii: Vector3, lat_segments: int = 14, lon_segments: int = 28, deform: Callable = Callable(), offset: Vector3 = Vector3.ZERO) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var rings: Array = []
	var ring_count := lat_segments - 1
	for i in range(1, lat_segments):
		var lat := -PI * 0.5 + PI * float(i) / float(lat_segments)
		var cy := sin(lat)
		var cr := cos(lat)
		var ring: Array = []
		for j in lon_segments:
			var lon := TAU * float(j) / float(lon_segments)
			var dir := Vector3(sin(lon) * cr, cy, cos(lon) * cr)
			var p := Vector3(dir.x * radii.x, dir.y * radii.y, dir.z * radii.z)
			if deform.is_valid():
				p = deform.call(p, dir)
			ring.append(p + offset)
		rings.append(ring)
	var bottom_dir := Vector3(0.0, -1.0, 0.0)
	var top_dir := Vector3(0.0, 1.0, 0.0)
	var bottom := Vector3(0.0, -radii.y, 0.0)
	var top := Vector3(0.0, radii.y, 0.0)
	if deform.is_valid():
		bottom = deform.call(bottom, bottom_dir)
		top = deform.call(top, top_dir)
	bottom += offset
	top += offset
	for i in rings.size():
		var ring: Array = rings[i]
		var v := float(i + 1) / float(lat_segments)
		for j in lon_segments:
			verts.append(ring[j])
			uvs.append(Vector2(float(j) / float(lon_segments), v))
	var ci_bottom := verts.size()
	verts.append(bottom)
	uvs.append(Vector2(0.5, 0.0))
	var ci_top := verts.size()
	verts.append(top)
	uvs.append(Vector2(0.5, 1.0))
	# Bottom fan
	for j in lon_segments:
		var j2 := (j + 1) % lon_segments
		idx.append(ci_bottom); idx.append(j2); idx.append(j)
	# Middle quads
	for i in ring_count - 1:
		for j in lon_segments:
			var j2 := (j + 1) % lon_segments
			var a := i * lon_segments + j
			var b := i * lon_segments + j2
			var c := (i + 1) * lon_segments + j
			var d := (i + 1) * lon_segments + j2
			idx.append(a); idx.append(b); idx.append(c)
			idx.append(b); idx.append(d); idx.append(c)
	# Top fan
	var base := (ring_count - 1) * lon_segments
	for j in lon_segments:
		var j2 := (j + 1) % lon_segments
		idx.append(ci_top); idx.append(base + j); idx.append(base + j2)
	return _commit(verts, uvs, idx)


## Sweeps a round or elliptical tube along a path with parallel-transport frames.
## `radii` entries can be floats or Vector2(rx_along_normal, ry_along_binormal).
## `up_hint` controls the initial cross-section orientation.
static func tube(path: Array, radii, segments: int = 10, cap_ends: bool = true, up_hint: Vector3 = Vector3(0.0, 0.0, 1.0)) -> ArrayMesh:
	var n_pts := path.size()
	if n_pts < 2:
		return ArrayMesh.new()
	var rad_list: Array = []
	if radii is Array:
		rad_list = radii
	else:
		var scalar_r := float(radii)
		for _i in n_pts:
			rad_list.append(scalar_r)
	var rings: Array = []
	var prev_t := Vector3.ZERO
	var normal := Vector3.ZERO
	for i in n_pts:
		var p: Vector3 = path[i]
		var t: Vector3
		if i == 0:
			t = (path[1] - p)
		elif i == n_pts - 1:
			t = (p - path[i - 1])
		else:
			t = (path[i + 1] - path[i - 1])
		if t.length() < 0.00001:
			t = Vector3.UP
		t = t.normalized()
		var hint := up_hint
		if absf(t.dot(hint)) > 0.95:
			hint = Vector3.RIGHT if absf(t.dot(Vector3.RIGHT)) < 0.9 else Vector3.UP
		if i == 0:
			normal = (hint - t * t.dot(hint)).normalized()
		else:
			var axis := prev_t.cross(t)
			if axis.length() > 0.00001:
				var angle := prev_t.angle_to(t)
				normal = normal.rotated(axis.normalized(), angle)
			normal = (normal - t * t.dot(normal)).normalized()
		var binormal := t.cross(normal).normalized()
		prev_t = t
		var r = rad_list[mini(i, rad_list.size() - 1)]
		var rx: float
		var ry: float
		if r is Vector2:
			rx = maxf((r as Vector2).x, 0.0008)
			ry = maxf((r as Vector2).y, 0.0008)
		else:
			rx = maxf(float(r), 0.0008)
			ry = rx
		var ring: Array = []
		for j in segments:
			var theta := TAU * float(j) / float(segments)
			ring.append(p + normal * cos(theta) * rx + binormal * sin(theta) * ry)
		rings.append(ring)
	var start_c = path[0] if cap_ends else null
	var end_c = path[n_pts - 1] if cap_ends else null
	return rings_mesh(rings, start_c, end_c)


## Convenience: builds a tapered ring-chain from arrays of points and radii.
static func chain(points: Array, radii: Array, segments: int = 10, cap_ends: bool = true, up_hint: Vector3 = Vector3(0.0, 0.0, 1.0)) -> ArrayMesh:
	return tube(points, radii, segments, cap_ends, up_hint)


## Torus-like ring with a custom elliptical section (belts, trim, cuffs).
static func band(cx: float, y: float, cz: float, rx: float, rz: float, half_height: float, thickness: float, segments: int = 28, n: float = 2.0) -> ArrayMesh:
	# Build as a vertical loft whose outer profile bulges slightly.
	var rings: Array = []
	var steps := 6
	for s in steps + 1:
		var a := -PI * 0.5 + PI * float(s) / float(steps)
		var bulge := cos(a)
		rings.append(_section_ring_pts(y + sin(a) * half_height, cx, cz, rx + bulge * thickness, rz + bulge * thickness, n, segments))
	var start_c = _ring_center(rings[0])
	var end_c = _ring_center(rings[rings.size() - 1])
	return rings_mesh(rings, start_c, end_c)


static func _section_ring_pts(y: float, cx: float, cz: float, rx: float, rz: float, n: float, segments: int) -> Array:
	var ring: Array = []
	for j in segments:
		var theta := TAU * float(j) / float(segments)
		var p := _ellipse_point(theta, rx, rz, cx, cz, n)
		ring.append(Vector3(p.x, y, p.y))
	return ring


## Deformation callback for lumpy organic shapes (rocks, foliage, clouds).
static func lump(strength: float, seed_value: float) -> Callable:
	return func(pos: Vector3, dir: Vector3) -> Vector3:
		var n := sin(dir.x * 5.1 + seed_value) * sin(dir.y * 4.3 + seed_value * 1.7) * sin(dir.z * 5.7 + seed_value * 0.6)
		var n2 := sin(dir.x * 11.0 + seed_value * 2.0 + dir.y * 7.0)
		return pos * (1.0 + (strength - 1.0) * (0.65 * n + 0.35 * n2))


## Adds a generated mesh to the tree.
static func add(parent: Node3D, mesh: ArrayMesh, mat: Material, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO, scale_v: Vector3 = Vector3.ONE, node_name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scale_v
	if node_name != "":
		mi.name = node_name
	parent.add_child(mi)
	return mi

class_name BlockoutKit
extends RefCounted

## Small helpers to assemble the Hito 0 dioramas out of primitive meshes. These
## placeholders validate rendering, lighting and scene flow on web and Android;
## real level assets replace them in later milestones.

const STYLIZED_SHADER := preload("res://shaders/stylized.gdshader")
const STYLIZED_CLOTH_SHADER := preload("res://shaders/stylized_cloth.gdshader")
const OUTLINE_SHADER := preload("res://shaders/outline.gdshader")
const WATER_SHADER := preload("res://shaders/water.gdshader")

static var _outline_cache: Dictionary = {}


## Stylized painted material used by characters and hero props. Accepts shader
## overrides plus `cloth` (double-sided) and `outline` (ink outline width).
static func toon(color: Color, overrides: Dictionary = {}) -> ShaderMaterial:
	var opts := overrides.duplicate()
	var use_cloth: bool = bool(opts.get("cloth", false))
	var outline_w: float = float(opts.get("outline", 0.0))
	var outline_col: Color = opts.get("outline_color", Color("140b10"))
	opts.erase("cloth")
	opts.erase("outline")
	opts.erase("outline_color")
	var mat := ShaderMaterial.new()
	mat.shader = STYLIZED_CLOTH_SHADER if use_cloth else STYLIZED_SHADER
	mat.set_shader_parameter("albedo_color", color)
	for key in opts.keys():
		mat.set_shader_parameter(String(key), opts[key])
	if outline_w > 0.0:
		mat.next_pass = outline_material(outline_w, outline_col)
	return mat


## Shared inverted-hull outline material (cached by width and color).
static func outline_material(width: float, color: Color = Color("140b10")) -> ShaderMaterial:
	var key := "%.4f_%s" % [width, color.to_html(false)]
	if _outline_cache.has(key):
		return _outline_cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = OUTLINE_SHADER
	mat.set_shader_parameter("outline_color", color)
	mat.set_shader_parameter("outline_width", width)
	_outline_cache[key] = mat
	return mat


static func water(params: Dictionary = {}) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = WATER_SHADER
	mat.set_shader_parameter("alpha", 1.0)
	for key in params.keys():
		mat.set_shader_parameter(String(key), params[key])
	return mat


## Flat unshaded transparent material for rings, beacons and telegraphs.
static func unshaded(color: Color, alpha: float = 1.0, double_sided: bool = true) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, alpha)
	if double_sided:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


static func material(color: Color, roughness: float = 0.9, metallic: float = 0.0, emission_color: Color = Color(0, 0, 0, 0), emission_energy: float = 0.0, double_sided: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission_color
		mat.emission_energy_multiplier = emission_energy
	if double_sided:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


static func noisy_material(color: Color, seed_value: int = 1, noise_frequency: float = 0.018, uv_scale: float = 10.0) -> StandardMaterial3D:
	var mat := material(color, 1.0, 0.0)
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = noise_frequency
	noise.fractal_octaves = 4

	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.70, 0.70, 0.70, 1.0))
	ramp.set_color(1, Color(1.0, 1.0, 1.0, 1.0))

	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.noise = noise
	texture.color_ramp = ramp

	mat.albedo_texture = texture
	mat.uv1_scale = Vector3(uv_scale, uv_scale, 1.0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return mat


static func environment(sky_top: Color, sky_horizon: Color, ground_bottom: Color, ground_horizon: Color, sun_angle_max: float, ambient_color: Color, ambient_energy: float, fog_color: Color, fog_density: float) -> Environment:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = sky_top
	sky_material.sky_horizon_color = sky_horizon
	sky_material.sky_curve = 0.12
	sky_material.sky_energy_multiplier = 1.0
	sky_material.ground_bottom_color = ground_bottom
	sky_material.ground_horizon_color = ground_horizon
	sky_material.ground_curve = 0.08
	sky_material.ground_energy_multiplier = 1.0
	sky_material.sun_angle_max = sun_angle_max
	sky_material.sun_curve = 0.12

	var sky := Sky.new()
	sky.sky_material = sky_material

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient_color
	env.ambient_light_energy = ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.fog_enabled = fog_density > 0.0
	env.fog_light_color = fog_color
	env.fog_density = fog_density
	env.fog_sky_affect = 0.15
	return env


static func add_world_environment(parent: Node3D, env: Environment) -> WorldEnvironment:
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	parent.add_child(world_env)
	return world_env


static func directional_light(parent: Node3D, rotation_deg: Vector3, color: Color, energy: float, shadows: bool = true) -> DirectionalLight3D:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = rotation_deg
	light.light_color = color
	light.light_energy = energy
	light.shadow_enabled = shadows
	light.directional_shadow_max_distance = 45.0
	parent.add_child(light)
	return light


static func _instance(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3, scale_vector: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = mat
	instance.position = pos
	instance.rotation_degrees = rot_deg
	instance.scale = scale_vector
	parent.add_child(instance)
	return instance


static func sphere(parent: Node3D, pos: Vector3, radii: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	return _instance(parent, mesh, mat, pos, rot_deg, radii)


static func box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _instance(parent, mesh, mat, pos, rot_deg, Vector3.ONE)


static func cylinder(parent: Node3D, pos: Vector3, top_radius: float, bottom_radius: float, height: float, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = 24
	mesh.rings = 1
	return _instance(parent, mesh, mat, pos, rot_deg, Vector3.ONE)


static func capsule(parent: Node3D, pos: Vector3, radius: float, height: float, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 6
	return _instance(parent, mesh, mat, pos, rot_deg, Vector3.ONE)


static func plane(parent: Node3D, pos: Vector3, size: Vector2, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = size
	return _instance(parent, mesh, mat, pos, rot_deg, Vector3.ONE)


static func torus(parent: Node3D, pos: Vector3, inner_radius: float, outer_radius: float, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner_radius
	mesh.outer_radius = outer_radius
	mesh.rings = 32
	mesh.ring_segments = 12
	return _instance(parent, mesh, mat, pos, rot_deg, Vector3.ONE)

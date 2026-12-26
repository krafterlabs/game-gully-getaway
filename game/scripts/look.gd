# Turns plain materials into the bending PBR shader. Model material names start with a surface class.
extends RefCounted

const SHADER := preload("res://shaders/bend.gdshader")
const DETAIL := preload("res://art/rough_normal.png")
# class -> [normal strength, texture tiles per metre]
const BUMPS := {"plaster": [0.6, 0.45], "bark": [1.4, 1.6], "leaf": [0.9, 1.8], "plain": [0.25, 1.2]}

static var _done := {}

static func shaded(source: StandardMaterial3D, ao: Texture2D = null) -> ShaderMaterial:
	if _done.has(source):
		return _done[source]
	var kind := source.resource_name.get_slice("_", 0)
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("albedo", source.albedo_color)
	material.set_shader_parameter("roughness", source.roughness)
	material.set_shader_parameter("metallic", source.metallic)
	if ao:
		material.set_shader_parameter("ao_tex", ao)
	if source.albedo_texture:
		material.set_shader_parameter("albedo_tex", source.albedo_texture)
	if source.emission_enabled:
		material.set_shader_parameter("emission", source.emission)
		material.set_shader_parameter("emission_energy", source.emission_energy_multiplier)
	if kind in BUMPS:
		material.set_shader_parameter("normal_tex", DETAIL)
		material.set_shader_parameter("normal_strength", BUMPS[kind][0])
		material.set_shader_parameter("uv_scale", Vector2.ONE * BUMPS[kind][1])
		material.set_shader_parameter("object_uv", true)
	elif kind == "paint":
		material.set_shader_parameter("clearcoat", 0.7)
	_done[source] = material
	return material

const GLOW_RANGE := 4.0

static var _merged := {}

static func _baked(ao: Texture2D, glossy: bool) -> ShaderMaterial:
	var key := [ao, glossy]
	if not _merged.has(key):
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter("baked", true)
		if glossy:
			material.set_shader_parameter("clearcoat", 0.7)
		if ao:
			material.set_shader_parameter("ao_tex", ao)
		_merged[key] = material
	return _merged[key]

# A glow below 1 arrives from the model importer as a darker glow colour at strength 1, so both count.
static func glow(source: StandardMaterial3D) -> float:
	if not source.emission_enabled:
		return 0.0
	var of := source.albedo_color.srgb_to_linear().get_luminance()
	return source.emission_energy_multiplier * minf(source.emission.srgb_to_linear().get_luminance() / maxf(of, 0.001), 1.0)

# Every flat material becomes vertex data, so a model is at most two draw calls:
# one matte surface and one clear-coated paint surface.
# lods must be off for a mesh that relies on its cuts to follow the road curve: they are flat, so LOD drops them
static func merge(mesh: ArrayMesh, ao: Texture2D = null, lods := false, coated := true) -> void:
	var groups := {}
	for i in mesh.get_surface_count():
		var source := mesh.surface_get_material(i) as StandardMaterial3D
		var arrays := mesh.surface_get_arrays(i)
		var glossy := coated and source.resource_name.begins_with("paint")
		if not groups.has(glossy):
			groups[glossy] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(),
				PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
		var group: Array = groups[glossy]
		var count: int = arrays[Mesh.ARRAY_VERTEX].size()
		var colour := source.albedo_color
		colour.a = glow(source) / GLOW_RANGE
		for index: int in arrays[Mesh.ARRAY_INDEX]:
			group[5].append(index + group[0].size())
		group[0].append_array(arrays[Mesh.ARRAY_VERTEX])
		group[1].append_array(arrays[Mesh.ARRAY_NORMAL])
		group[2].append_array(arrays[Mesh.ARRAY_TEX_UV])
		var flat := PackedVector2Array()
		flat.resize(count)
		# the shader reads a metal of 2 as "this is a leaf"
		flat.fill(Vector2(source.roughness, 2.0 if source.resource_name.begins_with("leaf") else source.metallic))
		group[3].append_array(flat)
		var same := PackedColorArray()
		same.resize(count)
		same.fill(colour)
		group[4].append_array(same)
	var built := ImporterMesh.new()
	for glossy: bool in groups:
		var group: Array = groups[glossy]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = group[0]
		arrays[Mesh.ARRAY_NORMAL] = group[1]
		arrays[Mesh.ARRAY_TEX_UV] = group[2]
		arrays[Mesh.ARRAY_TEX_UV2] = group[3]
		arrays[Mesh.ARRAY_COLOR] = group[4]
		arrays[Mesh.ARRAY_INDEX] = group[5]
		built.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, _baked(ao, glossy))
	if lods:
		built.generate_lods(60.0, 25.0, [])
	mesh.clear_surfaces()
	built.get_mesh(mesh)

# Meshes are shared by every instance, so doing this once per scene is enough.
# coated off folds paint into the matte surface: one draw call, for scenery nobody sees up close
static func apply(scene: PackedScene, coated := true) -> void:
	var baked := "res://models/ao/%s.png" % scene.resource_path.get_file().get_basename()
	var ao: Texture2D = load(baked) if ResourceLoader.exists(baked) else null
	var node := scene.instantiate()
	for mesh_node: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := mesh_node.mesh as ArrayMesh
		# a second apply finds shader materials and leaves the mesh alone
		if mesh.surface_get_material(0) is StandardMaterial3D:
			merge(mesh, ao, true, coated)
			# the bend moves vertices sideways; without the margin they get culled. Only sideways:
			# a box grown toward the camera looks near, and then no distant model drops detail
			var box := mesh.get_aabb()
			mesh.custom_aabb = AABB(box.position - Vector3(14, 0.5, 0.5), box.size + Vector3(28, 1, 1))
	node.free()

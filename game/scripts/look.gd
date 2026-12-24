# Turns plain materials into the bending PBR shader. Model material names start with a surface class.
extends RefCounted

const SHADER := preload("res://shaders/bend.gdshader")
const DETAIL := preload("res://art/rough_normal.png")
# class -> [normal strength, texture tiles per metre]
const BUMPS := {"plaster": [0.6, 0.45], "bark": [1.4, 1.6], "leaf": [0.9, 1.8], "plain": [0.25, 1.2]}

static var _done := {}

static func convert(source: StandardMaterial3D) -> ShaderMaterial:
	if _done.has(source):
		return _done[source]
	var kind := source.resource_name.get_slice("_", 0)
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("albedo", source.albedo_color)
	material.set_shader_parameter("roughness", source.roughness)
	material.set_shader_parameter("metallic", source.metallic)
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

# Meshes are shared by every instance, so doing this once per scene is enough.
static func apply(scene: PackedScene) -> void:
	var node := scene.instantiate()
	for mesh_node: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := mesh_node.mesh
		for i in mesh.get_surface_count():
			var material := mesh.surface_get_material(i)
			if material is StandardMaterial3D:
				mesh.surface_set_material(i, convert(material))
		# the bend moves vertices sideways; without the margin they get culled
		mesh.custom_aabb = mesh.get_aabb().grow(14.0)
	node.free()

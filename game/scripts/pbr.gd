# Adds PBR detail to the imported models. Material names start with a surface class.
extends RefCounted

const DETAIL := preload("res://art/rough_normal.png")
# class -> [normal strength, triplanar scale]
const BUMPS := {"plaster": [0.6, 0.45], "bark": [1.4, 1.6], "leaf": [0.9, 1.8], "plain": [0.25, 1.2]}

static func apply(scene: PackedScene) -> void:
	var node := scene.instantiate()
	for mesh_node: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in mesh_node.mesh.get_surface_count():
			_enhance(mesh_node.mesh.surface_get_material(i))
	node.free()

# Materials are shared by every instance, so changing them once is enough.
static func _enhance(material: StandardMaterial3D) -> void:
	var kind := material.resource_name.get_slice("_", 0)
	if kind in BUMPS:
		material.normal_enabled = true
		material.normal_texture = DETAIL
		material.normal_scale = BUMPS[kind][0]
		material.uv1_triplanar = true
		material.uv1_scale = Vector3.ONE * BUMPS[kind][1]
	elif kind == "paint":
		material.clearcoat_enabled = true
		material.clearcoat = 0.7
		material.clearcoat_roughness = 0.15

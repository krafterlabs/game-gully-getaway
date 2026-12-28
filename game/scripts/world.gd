# Lights, sky, road, city zones, skyline and weather. scroll() moves it all toward the camera.
extends Node3D

const Rules := preload("res://scripts/rules.gd")
const Look := preload("res://scripts/look.gd")
const Hills := preload("res://scripts/hills.gd")
const FONT := preload("res://fonts/display.tres")
const ROAD_WIDTH := 7.2
const LENGTH := 160.0
const SEGMENT := 7.0
const SEGMENTS := 18
# what lines the road in each zone, in Rules.ZONES order
const HOMES := [
	[preload("res://models/building_a.glb"), preload("res://models/building_c.glb"), preload("res://models/building_b.glb"),
		preload("res://models/building_e.glb")],
	[preload("res://models/heritage.glb"), preload("res://models/heritage.glb"), preload("res://models/building_d.glb")],
	[preload("res://models/shack.glb"), preload("res://models/shack.glb"), preload("res://models/building_d.glb"),
		preload("res://models/building_f.glb")],
]
const TREES: Array[PackedScene] = [preload("res://models/tree.glb"), preload("res://models/palm.glb"), preload("res://models/gulmohar.glb")]
const LAMP := preload("res://models/lamp.glb")
const STALL := preload("res://models/stall.glb")
const BILLBOARD := preload("res://models/billboard.glb")
const TOWERS: Array[PackedScene] = [preload("res://models/slab_tower.glb"), preload("res://models/round_tower.glb"),
	preload("res://models/stepped_tower.glb")]
# the city behind the street drifts by slower than the road, which reads as distance
const FAR_PACE := 0.6
const FAR_STEP := 16.0
const FAR_ROWS := 12
const FAR_RANKS := 1
const ARCH := preload("res://models/arch.glb")
const SIGNS := [["HORN OK\nPLEASE", "लोकल\nट्रेन", "CITY\nBUS"], ["मंज़िल\nदूर नहीं", "SPEED\nTHRILLS", "गरम चाय\nआगे"], ["गड्ढे\nसावधान", "चाय\n₹10", "HORN OK\nPLEASE"]]
const BUNTING := [Color("e8407a"), Color("ffbe0b"), Color("2a9d8f"), Color("f4f1e8")]
const SKY := preload("res://shaders/sky.gdshader")
const CURVE := 0.0016
const SUN_ENERGY := 1.15
# keep equal to bend.gdshader: beyond this the road stops bending, or far towers swing across the view
const BEND_REACH := 110.0

# how far ahead the tunnel into the next district appears
const TUNNEL_AHEAD := 115.0

var zone := 0
# the distance at which the run passes from one district into the next
var border := 1e9
var _fogged := false
var _raining := false
var _bonus := false
var _hills := Hills.new()
# everything that is city, hidden on the hill road
var _city: Array[Node3D] = []
var _verges: Array[MeshInstance3D] = []
var _tunnel: Node3D
# darkness and sunset colour, from Rules.light_at
var _light := Vector2.ZERO
var _slices: Array[Node3D] = []
var _ground := {}
var _labels: Array[Label3D] = []
var _far: Array[MultiMeshInstance3D] = []
# the moving towers' places, one list for each set: not read back from the graphics card
var _places: Array[Array] = []
var _marks: MeshInstance3D
var _festoons: Array[ArrayMesh] = []
var _landmark: Node3D
var _rng := RandomNumberGenerator.new()
var _env: Environment
var _sun: DirectionalLight3D
var _sky: ShaderMaterial
var _rain: GPUParticles3D
var _materials := {}
var _plains := {}
var _travelled := 0.0
# where the last tick started, to draw the road between two ticks
var _was := 0.0

func _ready() -> void:
	_rng.seed = 11
	# runs before main scrolls, so a paused road stays still
	process_physics_priority = -1
	for set_: Array in HOMES:
		for scene: PackedScene in set_:
			Look.apply(scene, false)
	for scene: PackedScene in TREES + [LAMP, STALL, BILLBOARD, ARCH] + TOWERS:
		Look.apply(scene, false)
	_sky_and_light()
	_build_ground()
	_build_skylines()
	_build_rain()
	_build_tunnel()
	_build_marks()
	_build_festoons()
	for i in SEGMENTS:
		var slice := Node3D.new()
		slice.position.z = -i * SEGMENT + SEGMENT * 2
		slice.set_meta("index", i)
		add_child(slice)
		_slices.append(slice)
		_fill(slice)
	_hills.hide()
	add_child(_hills)
	set_zone(0)

func _sky_and_light() -> void:
	_sky = ShaderMaterial.new()
	_sky.shader = SKY
	var sky := Sky.new()
	sky.sky_material = _sky
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	# the sky changes through the day: keep its reflection small and spread the work over frames
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	# part sky, part warm bounce off the street, so shade does not turn navy
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.ambient_light_color = Color("e8ddcc")
	_env.ambient_light_sky_contribution = 0.45
	_env.ambient_light_energy = 0.7
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.tonemap_exposure = 0.95
	_env.tonemap_white = 4.0
	# bloom: windows, lamps and the low sun spill light
	_env.glow_enabled = true
	_env.glow_intensity = 0.7
	_env.glow_bloom = 0.04
	_env.glow_hdr_threshold = 0.9
	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_light_color = Color("cfe6fb")
	_env.fog_depth_begin = 70.0
	_env.fog_depth_end = 260.0
	_env.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = _env
	add_child(world)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-48, -32, 0)
	_sun.light_color = Color("fff3de")
	_sun.light_energy = SUN_ENERGY
	_sun.shadow_enabled = true
	_sun.shadow_blur = 1.2
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 30.0
	add_child(_sun)

# One of each thing the road can show, for the warm-up at load.
func warm_up(into: Node3D) -> void:
	var scenes: Array = TREES + [LAMP, STALL, ARCH] + TOWERS
	for set_: Array in HOMES:
		scenes += set_
	for scene: PackedScene in scenes:
		_prop(scene, Vector3.ZERO, 0.0, into)
	_sign(Vector3.ZERO, SIGNS[0][0], into)
	_labels.pop_back()
	var tunnel: Node3D = _tunnel.duplicate()
	tunnel.position = Vector3.ZERO
	tunnel.visible = true
	into.add_child(tunnel)
	for mesh: Mesh in [_festoons[0], _marks.mesh, _far[0].multimesh.mesh]:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		into.add_child(node)
	# instanced drawing needs its own shader variant
	into.add_child(_far[0].duplicate())
	var rain: GPUParticles3D = _rain.duplicate()
	rain.position = Vector3.UP
	rain.emitting = true
	into.add_child(rain)
	_hills.warm_up(into)

# Cached: scenery is rebuilt all the time, and Look keeps every material it converts.
func _material(color: Color, rough := 0.9) -> ShaderMaterial:
	var key := [color, rough]
	if _materials.has(key):
		return _materials[key]
	var source := StandardMaterial3D.new()
	source.albedo_color = color
	source.roughness = rough
	_materials[key] = Look.shaded(source)
	return _materials[key]

func _surface(name: String, width: float, x: float, y: float, tile: float) -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = Look.SHADER
	material.set_shader_parameter("albedo_tex", load("res://art/%s_albedo.jpg" % name))
	material.set_shader_parameter("normal_tex", load("res://art/%s_normal.jpg" % name))
	material.set_shader_parameter("rough_tex", load("res://art/%s_rough.jpg" % name))
	material.set_shader_parameter("normal_strength", 1.0)
	if name == "asphalt":
		# the photo is pale concrete grey; obstacles read better against dark road
		material.set_shader_parameter("albedo", Color(0.45, 0.47, 0.53))
		material.set_shader_parameter("wear", 1.0)
	material.set_shader_parameter("roughness", 1.0)
	material.set_shader_parameter("uv_scale", Vector2(width / tile, LENGTH / tile))
	_ground[material] = tile
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(width, LENGTH)
	# enough vertices along the road for the curve to look smooth
	mesh.subdivide_depth = 80
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = Vector3(x, y, -LENGTH / 2 + 25)
	node.extra_cull_margin = 14.0
	add_child(node)
	return node

# Many boxes in one mesh cost one draw call for each material, not one for each box.
func _add_box(tools: Dictionary, size: Vector3, at: Vector3, material: Material, cuts := 0) -> void:
	if not tools.has(material):
		tools[material] = SurfaceTool.new()
	var box := BoxMesh.new()
	box.size = size
	box.subdivide_depth = cuts
	tools[material].append_from(box, 0, Transform3D(Basis(), at))

func _joined(tools: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for material: Material in tools:
		tools[material].set_material(material)
		tools[material].commit(mesh)
	return mesh

func _scenery_mesh(mesh: Mesh, parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.extra_cull_margin = 14.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func _build_ground() -> void:
	_surface("asphalt", ROAD_WIDTH, 0, 0, 3.6)
	for side in [-1.0, 1.0]:
		_city.append(_surface("paver", 2.8, side * (ROAD_WIDTH / 2 + 1.4), 0.1, 2.4))
		_verges.append(_surface("verge", 24, side * 18.4, 0.02, 6.0))

# Lane dashes, the yellow lines and the painted kerb. They repeat every SEGMENT, so one mesh
# that slides forward and jumps back one length stands for the whole road.
func _build_marks() -> void:
	var tools := {}
	var white := _material(Color("e9e6dc"), 0.55)
	var dark := _material(Color("222328"), 0.7)
	var yellow := _material(Color("f0b91c"), 0.55)
	for side in [-1.0, 1.0]:
		_add_box(tools, Vector3(0.14, 0.012, LENGTH), Vector3(side * (ROAD_WIDTH / 2 - 0.25), 0.008, -55), yellow, 80)
		for i in SEGMENTS:
			var z := -i * SEGMENT + SEGMENT * 2
			_add_box(tools, Vector3(0.12, 0.012, 2.4), Vector3(side * 1.1, 0.008, z), white, 3)
			for k in 4:
				_add_box(tools, Vector3(0.3, 0.3, SEGMENT / 4), Vector3(side * (ROAD_WIDTH / 2 + 0.15), 0.06, z - SEGMENT / 2 + (k + 0.5) * SEGMENT / 4),
					white if k % 2 == 0 else dark)
	_marks = _scenery_mesh(_joined(tools), self)

func _prop(scene: PackedScene, at: Vector3, turn: float, parent: Node3D) -> Node3D:
	var node: Node3D = scene.instantiate()
	node.position = at
	node.rotation.y = turn
	for mesh: GeometryInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		# the street drops detail sooner than what you steer around
		mesh.lod_bias = 0.25
		# scenery shadows would draw the whole street twice
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

# Towers behind the street on both sides, and the zone's landmark far ahead.
# One instanced draw for each tower model. The first set of each moves, the second closes the road.
func _build_skylines() -> void:
	var moving := [[], [], []]
	for row in FAR_ROWS:
		for side in [-1.0, 1.0]:
			for rank in FAR_RANKS:
				var x: float = side * ([16.0, 30.0][rank] + _rng.randf_range(0.0, 8.0))
				var z := 16.0 - row * FAR_STEP - rank * FAR_STEP / FAR_RANKS
				var kind := _rng.randi_range(0, TOWERS.size() - 1)
				var turn := _rng.randi_range(0, 3) * PI / 2
				var girth := _rng.randf_range(0.65, 0.9) if rank == 0 else _rng.randf_range(0.85, 1.15)
				var size := Vector3(girth, girth * _rng.randf_range(0.9, 1.2) * (1.0 + rank * 0.3), girth)
				moving[kind].append(Transform3D(Basis(Vector3.UP, turn).scaled_local(size), Vector3(x, 0, z)))
	# the city carries on past the end of the road, so there is never bare sky ahead
	var still := [[], [], []]
	for i in 13:
		var x := (i - 6) * 7.5 + _rng.randf_range(-2.0, 2.0)
		var at := Vector3(x, 0, -150.0 - _rng.randf_range(0.0, 30.0))
		var kind := _rng.randi_range(0, TOWERS.size() - 1)
		var turn := _rng.randi_range(0, 3) * PI / 2
		var girth := _rng.randf_range(0.8, 1.1)
		var size := Vector3(girth, girth * _rng.randf_range(0.6, 1.5), girth)
		still[kind].append(Transform3D(Basis(Vector3.UP, turn).scaled_local(size), at))
	for kind in TOWERS.size():
		_far.append(_instances(TOWERS[kind], moving[kind]))
		_places.append(moving[kind])
		_city.append(_instances(TOWERS[kind], still[kind]))
	_city.append_array(_far)
	_landmark = _prop(ARCH, Vector3(0, 0, -112), 0, self)
	_landmark.scale = Vector3.ONE * 1.6

func _instances(scene: PackedScene, places: Array) -> MultiMeshInstance3D:
	var model := scene.instantiate()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = (model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	model.free()
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.extra_cull_margin = 14.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

const TUNNEL_LENGTH := 36.0

# The way from one district into the next is through a lit tunnel.
func _build_tunnel() -> void:
	_tunnel = Node3D.new()
	_tunnel.visible = false
	add_child(_tunnel)
	var concrete := _material(Color("6c6f78"), 0.9)
	var lamp := _material(Color("ffd98a"), 0.5)
	var tools := {}
	for side in [-1.0, 1.0]:
		_add_box(tools, Vector3(0.8, 5.0, TUNNEL_LENGTH), Vector3(side * 6.4, 2.5, 0), concrete, 24)
	# ribs with a light strip, open between them so the run stays readable
	for i in 7:
		var z := -TUNNEL_LENGTH / 2 + i * TUNNEL_LENGTH / 6
		_add_box(tools, Vector3(13.6, 0.7, 1.2), Vector3(0, 5.3, z), concrete)
		for side in [-1.0, 1.0]:
			_add_box(tools, Vector3(0.1, 0.18, 2.4), Vector3(side * 5.9, 3.6, z), lamp)
	_scenery_mesh(_joined(tools), _tunnel)

func open_tunnel(distance: float) -> void:
	border = distance + TUNNEL_AHEAD

func set_tunnel(distance: float) -> void:
	var z := distance - border
	var moved_on := absf(z - _tunnel.position.z) > TUNNEL_LENGTH
	_tunnel.position.z = z
	if moved_on:
		_tunnel.reset_physics_interpolation()
	_tunnel.visible = z > -120.0 and z < TUNNEL_LENGTH

# One slice of road: lane dashes, painted kerb, and things beside it.
func _fill(slice: Node3D) -> void:
	for child in slice.get_children():
		_labels.erase(child.get_node_or_null("Sign"))
		slice.remove_child(child)
		child.queue_free()
	var index: int = slice.get_meta("index")
	# how far into the run this slice will be when it is reached
	var narrow := is_gully(_travelled - slice.position.z)
	for side in [-1.0, 1.0]:
		var facing := 0.0 if side < 0 else PI
		var homes: Array = HOMES[zone]
		var home := _prop(homes[_rng.randi_range(0, homes.size() - 1)],
			Vector3(side * (_rng.randf_range(6.6, 6.9) if narrow else _rng.randf_range(8.8, 9.8)), 0, _rng.randf_range(-0.8, 0.8)), facing, slice)
		# no two roofs in line
		home.scale.y = _rng.randf_range(0.85, 1.25)
		if narrow:
			continue
		match (index + (1 if side > 0 else 0)) % 6:
			0, 3:
				# palms by the water, flowering trees among the rest
				var tree: int = 1 if zone == 0 else (2 if _rng.randf() < 0.4 else 0)
				var planted := _prop(TREES[tree], Vector3(side * 5.6, 0.1, 2.6), _rng.randf() * TAU, slice)
				planted.scale = Vector3.ONE * _rng.randf_range(0.85, 1.2)
			1:
				_prop(LAMP, Vector3(side * 4.4, 0.1, 0), facing, slice)
			2:
				_prop(STALL, Vector3(side * 5.5, 0.1, 0), facing, slice)
			4:
				_prop(LAMP, Vector3(side * 4.4, 0.1, 0), facing, slice)
			5:
				_sign(Vector3(side * 6.0, 0.1, 0), SIGNS[zone][_rng.randi_range(0, 2)], slice)

	if narrow:
		_festoon(slice)

# Washing lines and paper bunting strung across a gully.
func _festoon(slice: Node3D) -> void:
	var node := _scenery_mesh(_festoons[_rng.randi_range(0, _festoons.size() - 1)], slice)
	node.position.z = _rng.randf_range(-2.0, 2.0)

func _build_festoons() -> void:
	for variant in 4:
		var tools := {}
		# Look.merge folds the colours into the vertices: one draw call a line
		_add_box(tools, Vector3(12.6, 0.03, 0.03), Vector3(0, 5.6, 0), _plain(Color("22232a")), 16)
		for i in 15:
			_add_box(tools, Vector3(0.3, 0.4, 0.02), Vector3(-5.6 + i * 0.8, 5.38, 0), _plain(BUNTING[_rng.randi_range(0, 3)]))
		var mesh := _joined(tools)
		Look.merge(mesh)
		_festoons.append(mesh)

func _plain(colour: Color) -> StandardMaterial3D:
	if not _plains.has(colour):
		var source := StandardMaterial3D.new()
		source.albedo_color = colour
		source.roughness = 0.8
		_plains[colour] = source
	return _plains[colour]

# In the middle of every district the road runs through old lanes.
static func is_gully(distance: float) -> bool:
	var into := fposmod(distance, Rules.ZONE_LENGTH)
	return into > Rules.ZONE_LENGTH * 0.45 and into < Rules.ZONE_LENGTH * 0.75

func _sign(at: Vector3, text: String, parent: Node3D) -> void:
	var board := _prop(BILLBOARD, at, -PI / 2, parent)
	var label := Label3D.new()
	label.name = "Sign"
	label.text = text
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.font = FONT
	label.font_size = 96
	label.pixel_size = 0.0055
	label.modulate = Color("fff8e7")
	label.outline_size = 0
	label.line_spacing = -40
	label.rotation.y = PI / 2
	label.position = Vector3(0.09, 3.1, 0)
	board.add_child(label)
	_labels.append(label)

func _build_rain() -> void:
	var drop := BoxMesh.new()
	drop.size = Vector3(0.015, 0.5, 0.015)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.8, 0.88, 1.0, 0.55)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = paint
	var fall := ParticleProcessMaterial.new()
	fall.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3(9, 0.5, 14)
	fall.direction = Vector3(0.1, -1, 0.2)
	fall.spread = 2.0
	fall.initial_velocity_min = 22.0
	fall.initial_velocity_max = 28.0
	_rain = GPUParticles3D.new()
	_rain.process_material = fall
	_rain.draw_pass_1 = drop
	_rain.amount = 500
	_rain.lifetime = 0.6
	_rain.position = Vector3(0, 11, -13)
	_rain.emitting = false
	add_child(_rain)

func set_glow(on: bool) -> void:
	_env.glow_enabled = on

func set_shadows(on: bool) -> void:
	_sun.shadow_enabled = on

func set_rain(on: bool) -> void:
	_raining = on
	_rain.emitting = on
	_apply_light()
	# a wet road shines
	for material: ShaderMaterial in _ground:
		material.set_shader_parameter("roughness", 0.3 if on else 1.0)

# through a portal: the hill road at golden hour
func set_bonus(on: bool) -> void:
	_bonus = on
	_hills.visible = on
	for node in _city + _slices:
		node.visible = not on
	_landmark.visible = not on and Rules.ZONES[zone] == "Qila Bazaar"
	# meadow on the hills, street dirt in town
	for verge in _verges:
		(verge.mesh as PlaneMesh).material.set_shader_parameter("albedo", Color(0.42, 0.85, 0.34) if on else Color.WHITE)
	_apply_light()

func set_time(seconds: float) -> void:
	var light := Rules.light_at(seconds)
	# the sky is costly to redraw, so only on a visible step
	if light.distance_to(_light) < 0.02 and not (light != _light and (light.x == 0.0 or light.x == 1.0) and light.y < 0.02):
		return
	_light = light
	_apply_light()

func set_fog(on: bool) -> void:
	_fogged = on
	_apply_light()

func _apply_light() -> void:
	var night := _light.x
	var dusk := _light.y
	var top := Color("1f6fd6").lerp(Color("0b1238"), night).lerp(Color("4a4f96"), dusk)
	var horizon := Color("bfe6ff").lerp(Color("2b3566"), night).lerp(Color("ff9c5c"), dusk)
	if _bonus:
		night = 0.0
		dusk = 0.75
		top = Color("41639f")
		horizon = Color("ffb877")
	_sky.set_shader_parameter("top", top)
	RenderingServer.global_shader_parameter_set("rim_light", horizon.lerp(Color.BLACK, night * 0.5))
	_sky.set_shader_parameter("horizon", horizon)
	_sky.set_shader_parameter("glow", Color("fff2cc").lerp(Color("dfe6ff"), night).lerp(Color("ffb060"), dusk))
	# the sun sinks as it turns orange; after dark the moon stands high
	_sky.set_shader_parameter("orb", Vector3(-0.2, lerpf(lerpf(0.26, 0.3, night), 0.1, dusk), -1.0))
	_sky.set_shader_parameter("night", night)
	_sky.set_shader_parameter("cloud", 0.8 if _raining else 0.45)
	_sky.set_shader_parameter("brightness", 0.55 if _raining else 1.0)
	_sun.light_color = Color("fff3de").lerp(Color("93a8ff"), night).lerp(Color("ffa865"), dusk)
	_sun.light_energy = lerpf(SUN_ENERGY, 0.35, night) * (0.55 if _raining else 1.0)
	# night keeps enough fill that obstacles stay readable
	_env.ambient_light_color = Color("e8ddcc").lerp(Color("8290c8"), night)
	_env.ambient_light_energy = lerpf(0.7, 0.6, night)
	_env.fog_light_color = Color("8d9bab") if _raining else Color("cfe6fb").lerp(Color("232c52"), night).lerp(Color("f2a878"), dusk)
	# the peaks stay clear of the haze
	_env.fog_depth_begin = 20.0 if _fogged else (130.0 if _bonus else 70.0)
	_env.fog_depth_end = 75.0 if _fogged else (90.0 if _raining else 260.0)
	_env.fog_sky_affect = 0.8 if _raining or _fogged else 0.0
	if _fogged:
		# pale even after dark, or the fog is only more night
		_env.fog_light_color = Color("c3ccd6").lerp(Color("5d667c"), night)
	RenderingServer.global_shader_parameter_set("night", night)
	RenderingServer.global_shader_parameter_set("lamp_glow", lerpf(0.35, 1.8, night))

# how far the road swings at this point: a long bend with a shorter one riding on it, never the same twice running
static func curve_at(travel: float) -> float:
	return CURVE * (0.65 * sin(travel / 130.0) + 0.35 * sin(travel / 53.0))

# New slices take the new look as they wrap round, so the city changes as you drive into it.
func set_zone(value: int) -> void:
	zone = value
	_landmark.visible = not _bonus and Rules.ZONES[value] == "Qila Bazaar"

func reset(value := 0) -> void:
	_light = Vector2.ZERO
	set_bonus(false)
	set_rain(false)
	set_fog(false)
	border = 1e9
	_travelled = 0.0
	_was = 0.0
	if _marks:
		_marks.position.z = 0.0
		_marks.reset_physics_interpolation()
	set_zone(value)
	if _tunnel:
		_tunnel.visible = false
	for slice in _slices:
		_fill(slice)

func _physics_process(_delta: float) -> void:
	_was = _travelled

# Metres driven at this fraction of the way from the last tick to the next.
func travel_at(fraction: float) -> float:
	return lerpf(_was, _travelled, fraction)

# The engine draws nodes between ticks, but not shader values: the road follows here.
func _process(_delta: float) -> void:
	var travel := travel_at(Engine.get_physics_interpolation_fraction())
	RenderingServer.global_shader_parameter_set("road_curve", curve_at(travel))
	RenderingServer.global_shader_parameter_set("road_travel", travel)
	for material: ShaderMaterial in _ground:
		material.set_shader_parameter("scroll", fposmod(-travel / _ground[material], 1.0))

func scroll(step: float) -> void:
	_travelled += step
	var curve := curve_at(_travelled)
	var wrapped: Array[Node3D] = []
	for kind in _far.size():
		var towers := _far[kind]
		towers.position.z += step * FAR_PACE
		for i in _places[kind].size():
			var at: Transform3D = _places[kind][i]
			if towers.position.z + at.origin.z > 20.0:
				at.origin.z -= FAR_STEP * FAR_ROWS
				_places[kind][i] = at
				towers.multimesh.set_instance_transform(i, at)
				towers.multimesh.reset_instance_physics_interpolation(i)
	_hills.scroll(step)
	_marks.position.z = fposmod(_travelled, SEGMENT)
	# jumped back one length: it must not be drawn sliding there
	if fposmod(_travelled - step, SEGMENT) > _marks.position.z:
		wrapped.append(_marks)
	for slice in _slices:
		slice.position.z += step
		if slice.position.z > 3 * SEGMENT:
			slice.position.z -= SEGMENT * SEGMENTS
			_fill(slice)
			wrapped.append(slice)
	# text is not drawn by the bend shader, so it is moved to match
	for label in _labels:
		var board: Node3D = label.get_parent()
		var ahead := clampf(board.global_position.z, -BEND_REACH, 0.0)
		label.global_position.x = board.global_position.x + curve * ahead * ahead
		label.global_position.z = board.global_position.z + 0.1
	# recycled to the far end: it must not be drawn flying there
	for node in wrapped:
		node.reset_physics_interpolation()

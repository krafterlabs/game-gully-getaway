# Lights, sky, road, city zones, skyline and weather. scroll() moves it all toward the camera.
extends Node3D

const Rules := preload("res://scripts/rules.gd")
const Look := preload("res://scripts/look.gd")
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
const SCOOTER := preload("res://models/scooter.glb")
const BILLBOARD := preload("res://models/billboard.glb")
const MILESTONE := preload("res://models/milestone.glb")
const TOWERS: Array[PackedScene] = [preload("res://models/slab_tower.glb"), preload("res://models/round_tower.glb"),
	preload("res://models/stepped_tower.glb")]
# the city behind the street drifts by slower than the road, which reads as distance
const FAR_PACE := 0.6
const FAR_STEP := 12.0
const FAR_ROWS := 16
const ARCH := preload("res://models/arch.glb")
const SIGNS := [["HORN OK\nPLEASE", "लोकल\nट्रेन", "CITY\nBUS"], ["मंज़िल\nदूर नहीं", "SPEED\nTHRILLS", "गरम चाय\nआगे"], ["गड्ढे\nसावधान", "चाय\n₹10", "HORN OK\nPLEASE"]]
const BUNTING := [Color("e8407a"), Color("ffbe0b"), Color("2a9d8f"), Color("f4f1e8")]
const SKY := preload("res://shaders/sky.gdshader")
const CURVE := 0.0016
const SUN_ENERGY := 1.15
# keep equal to bend.gdshader: beyond this the road stops bending, or far towers swing across the view
const BEND_REACH := 110.0

var zone := 0
var _raining := false
var _bonus := false
var _tunnel: Node3D
# darkness and sunset colour, from Rules.light_at
var _light := Vector2.ZERO
var _slices: Array[Node3D] = []
var _ground := {}
var _labels: Array[Label3D] = []
var _far: Array[Node3D] = []
var _landmark: Node3D
var _rng := RandomNumberGenerator.new()
var _env: Environment
var _sun: DirectionalLight3D
var _sky: ShaderMaterial
var _rain: GPUParticles3D
var _materials := {}
var _boxes := {}
var _travelled := 0.0
# where the last tick started, to draw the road between two ticks
var _was := 0.0

func _ready() -> void:
	_rng.seed = 11
	# runs before main scrolls, so a paused road stays still
	process_physics_priority = -1
	for set_: Array in HOMES:
		for scene: PackedScene in set_:
			Look.apply(scene)
	for scene: PackedScene in TREES + [LAMP, STALL, SCOOTER, BILLBOARD, MILESTONE, ARCH] + TOWERS:
		Look.apply(scene)
	_sky_and_light()
	_build_ground()
	_build_skylines()
	_build_rain()
	_build_tunnel()
	for i in SEGMENTS:
		var slice := Node3D.new()
		slice.position.z = -i * SEGMENT + SEGMENT * 2
		slice.set_meta("index", i)
		add_child(slice)
		_slices.append(slice)
		_fill(slice)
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
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 1.12
	_env.adjustment_contrast = 1.05
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.tonemap_exposure = 0.95
	_env.tonemap_white = 4.0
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
	_sun.directional_shadow_max_distance = 45.0
	add_child(_sun)

# One of each thing the road can show, for the warm-up at load.
func warm_up(into: Node3D) -> void:
	var scenes: Array = TREES + [LAMP, STALL, SCOOTER, MILESTONE, ARCH] + TOWERS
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
	for colour: Color in BUNTING + [Color("22232a")]:
		_box(Vector3.ONE * 0.1, Vector3.ZERO, _material(colour, 0.8), into)
	var rain: GPUParticles3D = _rain.duplicate()
	rain.position = Vector3.UP
	rain.emitting = true
	into.add_child(rain)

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

func _surface(name: String, width: float, x: float, y: float, tile: float) -> void:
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

func _box(size: Vector3, at: Vector3, material: Material, parent: Node3D = self, cuts := 0) -> void:
	var key := [size, material, cuts]
	if not _boxes.has(key):
		var made := BoxMesh.new()
		made.size = size
		made.subdivide_depth = cuts
		made.material = material
		_boxes[key] = made
	var mesh: BoxMesh = _boxes[key]
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.extra_cull_margin = 14.0
	parent.add_child(node)

func _build_ground() -> void:
	_surface("asphalt", ROAD_WIDTH, 0, 0, 3.6)
	for side in [-1.0, 1.0]:
		_surface("paver", 2.8, side * (ROAD_WIDTH / 2 + 1.4), 0.1, 2.4)
		_surface("verge", 24, side * 18.4, 0.02, 6.0)
		_box(Vector3(0.14, 0.012, LENGTH), Vector3(side * (ROAD_WIDTH / 2 - 0.25), 0.008, -55), _material(Color("f0b91c"), 0.55), self, 80)

func _prop(scene: PackedScene, at: Vector3, turn: float, parent: Node3D) -> Node3D:
	var node: Node3D = scene.instantiate()
	node.position = at
	node.rotation.y = turn
	parent.add_child(node)
	return node

# Towers in two ranks behind the street on both sides, and the zone's landmark far ahead.
func _build_skylines() -> void:
	for row in FAR_ROWS:
		for side in [-1.0, 1.0]:
			for rank in 3:
				var x: float = side * ([16.0, 26.0, 40.0][rank] + _rng.randf_range(0.0, 6.0))
				var z := 16.0 - row * FAR_STEP - rank * FAR_STEP / 3
				var node := _prop(TOWERS[_rng.randi_range(0, TOWERS.size() - 1)], Vector3(x, 0, z), _rng.randi_range(0, 3) * PI / 2, self)
				var girth := _rng.randf_range(0.65, 0.9) if rank == 0 else _rng.randf_range(0.85, 1.15)
				node.scale = Vector3(girth, girth * _rng.randf_range(0.9, 1.2) * (1.0 + rank * 0.2), girth)
				# too far off for its shadow to reach the road
				for mesh: GeometryInstance3D in node.find_children("*", "MeshInstance3D", true, false):
					mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_far.append(node)
	# the city carries on past the end of the road, so there is never bare sky ahead
	for i in 13:
		var x := (i - 6) * 7.5 + _rng.randf_range(-2.0, 2.0)
		var end := _prop(TOWERS[_rng.randi_range(0, TOWERS.size() - 1)], Vector3(x, 0, -150.0 - _rng.randf_range(0.0, 30.0)), _rng.randi_range(0, 3) * PI / 2, self)
		var girth := _rng.randf_range(0.8, 1.1)
		end.scale = Vector3(girth, girth * _rng.randf_range(0.6, 1.5), girth)
		for mesh: GeometryInstance3D in end.find_children("*", "MeshInstance3D", true, false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_landmark = _prop(ARCH, Vector3(0, 0, -112), 0, self)
	_landmark.scale = Vector3.ONE * 1.6

const TUNNEL_LENGTH := 36.0

# The way from one district into the next is through a lit tunnel.
func _build_tunnel() -> void:
	_tunnel = Node3D.new()
	_tunnel.visible = false
	add_child(_tunnel)
	var concrete := _material(Color("6c6f78"), 0.9)
	var lamp := _material(Color("ffd98a"), 0.5)
	for side in [-1.0, 1.0]:
		_box(Vector3(0.8, 5.0, TUNNEL_LENGTH), Vector3(side * 6.4, 2.5, 0), concrete, _tunnel, 24)
	# ribs with a light strip, open between them so the run stays readable
	for i in 7:
		var z := -TUNNEL_LENGTH / 2 + i * TUNNEL_LENGTH / 6
		_box(Vector3(13.6, 0.7, 1.2), Vector3(0, 5.3, z), concrete, _tunnel)
		for side in [-1.0, 1.0]:
			_box(Vector3(0.1, 0.18, 2.4), Vector3(side * 5.9, 3.6, z), lamp, _tunnel)

func set_tunnel(distance: float) -> void:
	# the nearest district border that has not been left behind
	var border := ceilf((distance - TUNNEL_LENGTH) / Rules.ZONE_LENGTH) * Rules.ZONE_LENGTH
	var z := distance - maxf(border, Rules.ZONE_LENGTH)
	var moved_on := absf(z - _tunnel.position.z) > TUNNEL_LENGTH
	_tunnel.position.z = z
	if moved_on:
		_tunnel.reset_physics_interpolation()
	_tunnel.visible = _tunnel.position.z > -120.0

# One slice of road: lane dashes, painted kerb, and things beside it.
func _fill(slice: Node3D) -> void:
	for child in slice.get_children():
		_labels.erase(child.get_node_or_null("Sign"))
		slice.remove_child(child)
		child.queue_free()
	var index: int = slice.get_meta("index")
	# how far into the run this slice will be when it is reached
	var narrow := is_gully(_travelled - slice.position.z)
	var white := _material(Color("e9e6dc"), 0.55)
	var dark := _material(Color("222328"), 0.7)
	for side in [-1.0, 1.0]:
		var facing := 0.0 if side < 0 else PI
		_box(Vector3(0.12, 0.012, 2.4), Vector3(side * 1.1, 0.008, 0), white, slice, 3)
		for k in 4:
			_box(Vector3(0.3, 0.3, SEGMENT / 4), Vector3(side * (ROAD_WIDTH / 2 + 0.15), 0.06, -SEGMENT / 2 + (k + 0.5) * SEGMENT / 4),
				white if k % 2 == 0 else dark, slice)
		var homes: Array = HOMES[zone]
		_prop(homes[_rng.randi_range(0, homes.size() - 1)],
			Vector3(side * (_rng.randf_range(6.6, 6.9) if narrow else _rng.randf_range(8.8, 9.8)), 0, _rng.randf_range(-0.8, 0.8)), facing, slice)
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
				_prop(SCOOTER, Vector3(side * 4.5, 0.1, 2.2), _rng.randf_range(-0.4, 0.4), slice)
			4:
				_prop(LAMP, Vector3(side * 4.4, 0.1, 0), facing, slice)
				_prop(MILESTONE, Vector3(side * 4.3, 0.1, 2.4), 0, slice)
			5:
				_sign(Vector3(side * 6.0, 0.1, 0), SIGNS[zone][_rng.randi_range(0, 2)], slice)

	if narrow:
		_festoon(slice)

# Washing lines and paper bunting strung across a gully.
func _festoon(slice: Node3D) -> void:
	var cord := _material(Color("22232a"), 0.8)
	var at := _rng.randf_range(-2.0, 2.0)
	_box(Vector3(12.6, 0.03, 0.03), Vector3(0, 5.6, at), cord, slice, 16)
	for i in 15:
		_box(Vector3(0.3, 0.4, 0.02), Vector3(-5.6 + i * 0.8, 5.38, at), _material(BUNTING[_rng.randi_range(0, 3)], 0.8), slice)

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

func set_rain(on: bool) -> void:
	_raining = on
	_rain.emitting = on
	_apply_light()
	# a wet road shines
	for material: ShaderMaterial in _ground:
		material.set_shader_parameter("roughness", 0.3 if on else 1.0)

# through a portal the sky turns violet
func set_bonus(on: bool) -> void:
	_bonus = on
	_apply_light()

func set_time(seconds: float) -> void:
	var light := Rules.light_at(seconds)
	# the sky is costly to redraw, so only on a visible step
	if light.distance_to(_light) < 0.02 and not (light != _light and (light.x == 0.0 or light.x == 1.0) and light.y < 0.02):
		return
	_light = light
	_apply_light()

func _apply_light() -> void:
	var night := _light.x
	var dusk := _light.y
	var top := Color("1f6fd6").lerp(Color("0b1238"), night).lerp(Color("4a4f96"), dusk)
	var horizon := Color("bfe6ff").lerp(Color("2b3566"), night).lerp(Color("ff9c5c"), dusk)
	if _bonus:
		top = Color("3a1466")
		horizon = Color("ff6fd0")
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
	_env.fog_depth_end = 90.0 if _raining else 260.0
	_env.fog_sky_affect = 0.8 if _raining else 0.0
	RenderingServer.global_shader_parameter_set("night", night)
	RenderingServer.global_shader_parameter_set("lamp_glow", lerpf(0.35, 1.8, night))

# New slices take the new look as they wrap round, so the city changes as you drive into it.
func set_zone(value: int) -> void:
	zone = value
	_landmark.visible = Rules.ZONES[value] == "Qila Bazaar"

func reset() -> void:
	_light = Vector2.ZERO
	_bonus = false
	set_rain(false)
	_travelled = 0.0
	_was = 0.0
	set_zone(0)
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
	RenderingServer.global_shader_parameter_set("road_curve", CURVE * sin(travel / 130.0))
	RenderingServer.global_shader_parameter_set("road_travel", travel)
	for material: ShaderMaterial in _ground:
		material.set_shader_parameter("scroll", fposmod(-travel / _ground[material], 1.0))

func scroll(step: float) -> void:
	_travelled += step
	var curve := CURVE * sin(_travelled / 130.0)
	var wrapped: Array[Node3D] = []
	for tower in _far:
		tower.position.z += step * FAR_PACE
		if tower.position.z > 20.0:
			tower.position.z -= FAR_STEP * FAR_ROWS
			wrapped.append(tower)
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

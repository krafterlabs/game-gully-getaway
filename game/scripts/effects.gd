# One-shot bursts: road dust, bits of a wreck, a barricade's planks. CPU particles, so any phone can draw them.
extends Node3D

var _dust := _burst(_puff(), 14, 0.45, Vector2(0.8, 2.2), [Color(0.62, 0.56, 0.47, 0.55)])
var _wreck := _burst(_chip(Vector3(0.18, 0.06, 0.13)), 30, 1.1, Vector2(3.0, 8.0),
	[Color("2b2d33"), Color("c9ccd1"), Color("9fc3da"), Color("ffbe0b")])
var _planks := _burst(_chip(Vector3(0.52, 0.2, 0.07)), 14, 0.9, Vector2(4.0, 8.0),
	[Color("ffcc00"), Color("ffcc00"), Color("17171a"), Color("7c828c")])

func _ready() -> void:
	# dust hangs low, spreads sideways and is left behind
	_dust.direction = Vector3(0, 0.25, 1)
	_dust.spread = 85.0
	_dust.gravity = Vector3(0, 0.5, 5.0)
	var fade := Gradient.new()
	fade.set_color(1, Color(1, 1, 1, 0))
	_dust.color_ramp = fade
	for particles in [_dust, _wreck, _planks]:
		add_child(particles)

func dust(at: Vector3) -> void:
	_fire(_dust, at + Vector3(0, 0.2, 1.3))

func wreck(at: Vector3) -> void:
	_fire(_wreck, at + Vector3(0, 0.8, -0.6))

func planks(at: Vector3) -> void:
	_fire(_planks, at + Vector3(0, 0.8, 0))

func _fire(particles: CPUParticles3D, at: Vector3) -> void:
	particles.position = at
	particles.reset_physics_interpolation()
	particles.restart()

static func _puff() -> Mesh:
	var puff := SphereMesh.new()
	puff.radius = 0.16
	puff.height = 0.26
	puff.radial_segments = 8
	puff.rings = 4
	puff.material = _material(true)
	return puff

static func _chip(size: Vector3) -> Mesh:
	var chip := BoxMesh.new()
	chip.size = size
	chip.material = _material(false)
	return chip

static func _material(soft: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	if soft:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material

# each particle takes one of the colours
static func _burst(mesh: Mesh, amount: int, lifetime: float, speed: Vector2, colours: Array) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	var pick := Gradient.new()
	pick.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	pick.offsets = PackedFloat32Array(range(colours.size()).map(func(i: int) -> float: return float(i) / colours.size()))
	pick.colors = PackedColorArray(colours)
	particles.color_initial_ramp = pick
	particles.mesh = mesh
	particles.emitting = false
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = amount
	particles.lifetime = lifetime
	particles.direction = Vector3(0, 1, -0.4)
	particles.spread = 60.0
	particles.initial_velocity_min = speed.x
	particles.initial_velocity_max = speed.y
	particles.angle_max = 360.0
	particles.scale_amount_min = 0.6
	particles.scale_amount_max = 1.8
	return particles

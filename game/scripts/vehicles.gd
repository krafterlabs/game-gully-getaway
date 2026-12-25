# The vehicles a player can pick, and how each one moves.
extends RefCounted

# Collected coins or goal (metres in one run) unlock a vehicle.
# steer: lane-change speed, hop: jump strength, pace: speed multiplier,
# grip: below 1 it skids past the lane, width: how close an obstacle must be to hit. flank: half the body's width, which a wreck lies on.
# upgrades are earned one per mastery level, by total metres driven in that vehicle.
const ALL := {
	"Auto": {"scene": preload("res://models/rickshaw.glb"), "size": 2, "flank": 0.69, "steer": 14.0, "hop": 9.5, "pace": 1.0, "grip": 0.85, "width": 1.3,
		"lean": 0.012, "turn": 0.02, "coins": 0, "goal": 0, "perk": "Near miss pays double", "minus": "Ordinary speed",
		"blinker": Vector3(0.66, 0.72, 1.2), "upgrades": ["hop", "grip", "pace"]},
	"E-rickshaw": {"scene": preload("res://models/erickshaw.glb"), "size": 2, "flank": 0.66, "steer": 12.0, "hop": 9.2, "pace": 0.92, "grip": 0.95, "width": 1.3,
		"lean": 0.02, "turn": 0.015, "coins": 300, "goal": 800, "perk": "Boosters last longer", "minus": "Slow",
		"blinker": Vector3(0.63, 0.66, 1.16), "upgrades": ["steer", "hop", "pace"]},
	"Car": {"scene": preload("res://models/car.glb"), "size": 3, "flank": 0.8, "steer": 12.5, "hop": 7.4, "pace": 1.12, "grip": 0.6, "width": 1.3,
		"lean": 0.006, "turn": 0.025, "coins": 1500, "goal": 2000, "perk": "Starts with a shield", "minus": "Cannot hop barricades",
		"blinker": Vector3(0.74, 0.9, 1.4), "upgrades": ["grip", "steer", "pace"]},
	"Bike": {"scene": preload("res://models/bike.glb"), "size": 1, "flank": 0.2, "steer": 18.0, "hop": 10.0, "pace": 1.08, "grip": 0.7, "width": 1.0,
		"lean": -0.035, "turn": 0.012, "coins": 3000, "goal": 3500, "perk": "+1 on every coin", "minus": "Skids",
		"blinker": Vector3(0.22, 0.76, 1.0), "upgrades": ["hop", "grip", "pace"]},
}
const LEVEL_AT: Array[int] = [1500, 5000, 12000]
const GAIN := {"hop": 0.7, "steer": 2.5, "pace": 0.07, "grip": 0.15}
const GAIN_TEXT := {"hop": "Jumps higher", "steer": "Changes lane faster", "pace": "Goes faster", "grip": "Skids less"}

static func level(metres: int) -> int:
	return LEVEL_AT.filter(func(at: int) -> bool: return metres >= at).size()

# A vehicle's numbers after the upgrades its mileage has earned.
static func stats(name: String, metres: int) -> Dictionary:
	var out: Dictionary = ALL[name].duplicate()
	for i in level(metres):
		var key: String = out["upgrades"][i]
		out[key] += GAIN[key]
	out["grip"] = minf(out["grip"], 1.0)
	return out

const BEAM := preload("res://shaders/beam.gdshader")
static var _beam: PlaneMesh

# Headlights: a pool of light on the road ahead of the bumper, which the shader shows only after dark.
static func add_headlights(body: Node3D) -> void:
	if not _beam:
		_beam = PlaneMesh.new()
		_beam.size = Vector2(2.6, 6.0)
		_beam.subdivide_depth = 8
		var material := ShaderMaterial.new()
		material.shader = BEAM
		_beam.material = material
	var pool := MeshInstance3D.new()
	pool.name = "Beam"
	pool.mesh = _beam
	# forward is -Z, and the plane's UV.y grows toward +Z
	pool.position = Vector3(0, 0.03, -4.0)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.extra_cull_margin = 14.0
	body.add_child(pool)

static var _amber: BoxMesh

# One amber turn lamp; unshaded, so it reads by day and night.
static func blinker() -> MeshInstance3D:
	if not _amber:
		_amber = BoxMesh.new()
		_amber.size = Vector3(0.18, 0.14, 0.1)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("ffa200")
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_amber.material = material
	var lamp := MeshInstance3D.new()
	lamp.mesh = _amber
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return lamp

# Hidden until a lane change; "blinker" is where the right one sits, the left mirrors it.
static func add_indicators(body: Node3D, name: String) -> void:
	var at: Vector3 = ALL[name]["blinker"]
	for side: Array in [["BlinkL", -1.0], ["BlinkR", 1.0]]:
		var lamp := blinker()
		lamp.name = side[0]
		lamp.position = Vector3(at.x * side[1], at.y, at.z)
		lamp.visible = false
		body.add_child(lamp)

# speed, turning, jump and grip from 0 to 1, for the vehicle card
static func bars(stats: Dictionary) -> Array:
	return [["Speed", inverse_lerp(0.8, 1.3, stats["pace"])], ["Turning", inverse_lerp(8.0, 20.0, stats["steer"])],
		["Jump", inverse_lerp(6.0, 11.0, stats["hop"])], ["Grip", inverse_lerp(0.3, 1.0, stats["grip"])]]

# Turns every wheel node by the distance covered; the radius is the height of its axle.
static func roll_wheels(body: Node3D, distance: float) -> void:
	for wheel: Node3D in body.find_children("wheel*", "Node3D", true, false):
		if wheel.position.y > 0.0:
			# forward is -Z, so the top of a wheel moves that way
			wheel.rotation.x = fposmod(wheel.rotation.x - distance / wheel.position.y, TAU)

# How tall the body stands, 1 at rest, this many seconds after touching down.
static func squash(since: float) -> float:
	return 1.0 - 0.16 * exp(-9.0 * since) * cos(20.0 * since)

# A damped spring as (value, velocity). Small fixed steps, so a slow phone sees the same sway.
static func spring(state: Vector2, target: float, delta: float) -> Vector2:
	var left := minf(delta, 0.1)
	while left > 0.0:
		var step := minf(left, 1.0 / 120.0)
		state.y += (170.0 * (target - state.x) - 16.0 * state.y) * step
		state.x += state.y * step
		left -= step
	return state

# How far a wreck has rolled over, 0 to 1: it falls faster and faster, then bounces once.
static func topple(done: float) -> float:
	if done < 0.6:
		return pow(done / 0.6, 2.0)
	return 1.0 - 0.14 * sin(PI * (done - 0.6) / 0.4)

static func land(body: Node3D, time: float) -> void:
	body.set_meta("landed", time)

# The driver, if the model shows one: breathes, leans into turns, looks about.
static func drive(body: Node3D, side_speed: float, time: float, rising := 0.0, glance := false) -> void:
	var torso := body.find_child("torso", true, false) as Node3D
	var head := body.find_child("head", true, false) as Node3D
	if torso:
		torso.rotation.z = lerpf(torso.rotation.z, clampf(-side_speed * 0.014, -0.16, 0.16) + 0.025 * sin(time * 2.3), 0.2)
		torso.rotation.x = lerpf(torso.rotation.x, clampf(-rising * 0.015, -0.14, 0.14) + 0.015 * sin(time * 3.1), 0.2)
	if not head:
		return
	if torso:
		# the neck goes where the shoulders go
		if not head.has_meta("home"):
			head.set_meta("home", head.position)
		head.position = torso.position + torso.basis * (head.get_meta("home") - torso.position)
	var look := 2.5 if glance else clampf(-side_speed * 0.05, -0.6, 0.6) + 0.22 * sin(time * 0.9) * sin(time * 0.37)
	head.rotation.y = lerpf(head.rotation.y, look, 0.18)

# glance: the driver turns to look over a shoulder at whoever is behind.
static func animate(body: Node3D, name: String, side_speed: float, time: float, height: float, rising: float, glance := false, delta := 1.0 / 60.0) -> void:
	var stats: Dictionary = ALL[name]
	drive(body, side_speed, time, rising, glance)
	for wheel: Node3D in body.find_children("wheel_f*", "Node3D", true, false):
		wheel.rotation.y = lerpf(wheel.rotation.y, clampf(-side_speed * 0.035, -0.45, 0.45), 0.3)
	# sprung, so it leans into a lane change and rocks back after it
	var sway := spring(body.get_meta("sway", Vector2.ZERO), -side_speed * stats["lean"], delta)
	body.set_meta("sway", sway)
	var roll := sway.x
	var pitch := rising * 0.012
	var bob := 0.0
	var tall := squash(time - body.get_meta("landed", -100.0))
	match name:
		"Auto":
			# the three-wheeler shakes with its two-stroke engine
			roll += 0.018 * sin(time * 23.0)
			bob = 0.014 * sin(time * 31.0)
		"E-rickshaw":
			# light and tall: slow, soft sway
			roll += 0.035 * sin(time * 4.0)
			bob = 0.02 * sin(time * 8.0)
			pitch = rising * 0.008
		"Car":
			# suspension: nose up on take-off
			bob = 0.008 * sin(time * 19.0)
			tall += 0.012 * sin(time * 11.0)
			pitch = rising * 0.016
		"Bike":
			# wheelie off the ground, big lean into a turn
			pitch = rising * (0.06 if rising > 0.0 else 0.012)
			bob = 0.006 * sin(time * 37.0)
	if height > 0.0:
		# stretched while it flies up
		tall += clampf(rising * 0.008, 0.0, 0.07)
	body.rotation = Vector3(lerpf(body.rotation.x, pitch if height > 0.0 else 0.0, 0.35), lerpf(body.rotation.y, -side_speed * stats["turn"], 0.3), roll)
	body.scale = Vector3(1.0 / sqrt(tall), tall, 1.0 / sqrt(tall))
	body.position.y = height + (bob if height == 0.0 else 0.0)

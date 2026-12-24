# The vehicles a player can pick, and how each one moves.
extends RefCounted

# Collected coins or goal (metres in one run) unlock a vehicle.
# steer: lane-change speed, hop: jump strength, pace: speed multiplier,
# grip: below 1 it skids past the lane, width: how close an obstacle must be to hit.
# upgrades are earned one per mastery level, by total metres driven in that vehicle.
const ALL := {
	"Auto": {"scene": preload("res://models/rickshaw.glb"), "steer": 14.0, "hop": 9.5, "pace": 1.0, "grip": 0.85, "width": 1.3,
		"lean": 0.012, "turn": 0.02, "coins": 0, "goal": 0, "perk": "Near miss pays double", "minus": "Ordinary speed",
		"upgrades": ["hop", "grip", "pace"]},
	"E-rickshaw": {"scene": preload("res://models/erickshaw.glb"), "steer": 12.0, "hop": 9.2, "pace": 0.92, "grip": 0.95, "width": 1.3,
		"lean": 0.02, "turn": 0.015, "coins": 300, "goal": 800, "perk": "Boosters last longer", "minus": "Slow",
		"upgrades": ["steer", "hop", "pace"]},
	"Car": {"scene": preload("res://models/car.glb"), "steer": 12.5, "hop": 7.4, "pace": 1.12, "grip": 0.6, "width": 1.3,
		"lean": 0.006, "turn": 0.025, "coins": 1500, "goal": 2000, "perk": "Starts with a shield", "minus": "Cannot hop barricades",
		"upgrades": ["grip", "steer", "pace"]},
	"Bike": {"scene": preload("res://models/bike.glb"), "steer": 18.0, "hop": 10.0, "pace": 1.08, "grip": 0.7, "width": 1.0,
		"lean": -0.035, "turn": 0.012, "coins": 3000, "goal": 3500, "perk": "+1 on every coin", "minus": "Skids",
		"upgrades": ["hop", "grip", "pace"]},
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

# glance: the driver turns to look over a shoulder at whoever is behind.
static func animate(body: Node3D, name: String, side_speed: float, time: float, height: float, rising: float, glance := false) -> void:
	var stats: Dictionary = ALL[name]
	var head := body.find_child("head", true, false) as Node3D
	if head:
		head.rotation.y = lerpf(head.rotation.y, 2.5 if glance else 0.0, 0.18)
	var roll: float = -side_speed * stats["lean"]
	var pitch := 0.0
	var bob := 0.0
	var squash := 1.0
	match name:
		"Auto":
			# the three-wheeler shakes with its two-stroke engine
			roll += 0.018 * sin(time * 23.0)
			bob = 0.014 * sin(time * 31.0)
			pitch = rising * 0.012
		"E-rickshaw":
			# light and tall: slow, soft sway
			roll += 0.035 * sin(time * 4.0)
			bob = 0.02 * sin(time * 8.0)
			pitch = rising * 0.008
		"Car":
			# suspension: squash when landed, nose up on take-off
			bob = 0.008 * sin(time * 19.0)
			squash = 1.0 + 0.012 * sin(time * 11.0)
			pitch = rising * 0.016
		"Bike":
			# wheelie off the ground, big lean into a turn
			pitch = maxf(rising, 0.0) * 0.06
			bob = 0.006 * sin(time * 37.0)
	body.rotation = Vector3(pitch if height > 0.0 else 0.0, lerpf(body.rotation.y, -side_speed * stats["turn"], 0.3), lerpf(body.rotation.z, roll, 0.35))
	body.scale.y = lerpf(body.scale.y, squash if height > 0.0 or name == "Car" else 1.0, 0.2)
	body.position.y = height + (bob if height == 0.0 else 0.0)

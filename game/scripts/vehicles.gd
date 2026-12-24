# The vehicles a player can pick, and how each one moves.
extends RefCounted

# coins or goal (metres in one run) unlocks it for free; product is the Play Store item.
const ALL := {
	"Auto": {"scene": preload("res://models/rickshaw.glb"), "steer": 14.0, "hop": 9.5, "lean": 0.012, "turn": 0.02,
		"coins": 0, "goal": 0, "product": "", "perk": "Near miss pays double"},
	"E-rickshaw": {"scene": preload("res://models/erickshaw.glb"), "steer": 12.0, "hop": 9.2, "lean": 0.02, "turn": 0.015,
		"coins": 300, "goal": 800, "product": "vehicle_erickshaw", "perk": "Boosters last longer"},
	"Car": {"scene": preload("res://models/car.glb"), "steer": 15.0, "hop": 9.4, "lean": 0.006, "turn": 0.025,
		"coins": 1500, "goal": 2000, "product": "vehicle_car", "perk": "Starts with a shield"},
	"Bike": {"scene": preload("res://models/bike.glb"), "steer": 18.0, "hop": 10.0, "lean": -0.035, "turn": 0.012,
		"coins": 3000, "goal": 3500, "product": "vehicle_bike", "perk": "+1 on every coin"},
}

# Turns every wheel node by the distance covered; the radius is the height of its axle.
static func roll_wheels(body: Node3D, distance: float) -> void:
	for wheel: Node3D in body.find_children("wheel*", "Node3D", true, false):
		if wheel.position.y > 0.0:
			# forward is -Z, so the top of a wheel moves that way
			wheel.rotation.x = fposmod(wheel.rotation.x - distance / wheel.position.y, TAU)

static func animate(body: Node3D, name: String, side_speed: float, time: float, height: float, rising: float) -> void:
	var stats: Dictionary = ALL[name]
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

# Everything that comes down the road: obstacles, coins, boosters and signals.
extends Node3D

const Rules := preload("res://scripts/rules.gd")
const Look := preload("res://scripts/look.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const SCENES := {
	"pothole": preload("res://models/pothole.glb"), "dog": preload("res://models/dog.glb"),
	"cone": preload("res://models/cone.glb"), "barricade": preload("res://models/barricade.glb"),
	"bouncer": preload("res://models/bouncer.glb"), "cow": preload("res://models/cow.glb"),
	"taxi": preload("res://models/taxi.glb"), "police": preload("res://models/police.glb"),
	"vip": preload("res://models/vip.glb"), "truck": preload("res://models/truck.glb"),
	"coin": preload("res://models/coin.glb"), "magnet": preload("res://models/magnet.glb"),
	"shield": preload("res://models/shield.glb"), "nitro": preload("res://models/nitro.glb"),
	"double": preload("res://models/double.glb"), "autohop": preload("res://models/autohop.glb"),
	"signal": preload("res://models/signal.glb"), "car": preload("res://models/car.glb"),
	"rickshaw": preload("res://models/rickshaw.glb"), "erickshaw": preload("res://models/erickshaw.glb"),
	"bike": preload("res://models/bike.glb"), "carrier": preload("res://models/carrier.glb"),
}
const KERB_X := 4.7
const SPAWN_AHEAD := 80.0
const FIRST_ROW := 30.0

signal obstacle_hit(node: Node3D)
signal coin_taken
signal boost_taken(kind: String)
signal sound_wanted(sound: String)
signal signal_passed

var rng := RandomNumberGenerator.new()
var obstacles: Array[Node3D] = []
var items: Array[Node3D] = []
var signals_ahead: Array[Node3D] = []
var next_row := FIRST_ROW
var rows := 0
var clock := 0.0
var closed_lane := 0

static func lane_x(index: int) -> float:
	return (index - 1) * Rules.LANE_WIDTH

func _ready() -> void:
	rng.randomize()
	for scene: PackedScene in SCENES.values():
		Look.apply(scene)

func clear() -> void:
	for node in obstacles + items + signals_ahead:
		node.queue_free()
	obstacles.clear()
	items.clear()
	signals_ahead.clear()
	next_row = FIRST_ROW
	rows = 0

func _place(kind: String, at: Vector3, list: Array[Node3D]) -> Node3D:
	var node: Node3D = SCENES[kind].instantiate()
	node.position = at
	node.set_meta("kind", kind)
	node.set_meta("x", at.x)
	node.set_meta("y", at.y)
	add_child(node)
	list.append(node)
	return node

func _remove(node: Node3D, list: Array[Node3D]) -> void:
	list.erase(node)
	node.queue_free()

func start_event(event: String) -> void:
	if event == "diversion":
		closed_lane = 0 if rng.randf() < 0.5 else 2
	elif event == "signal":
		var gantry := _place("signal", Vector3(0, 0, -70), signals_ahead)
		var lamp := OmniLight3D.new()
		lamp.light_color = Color.RED
		lamp.light_energy = 4.0
		lamp.position.y = 3.9
		gantry.add_child(lamp)

func spawn_row(z: float, event: String) -> void:
	rows += 1
	var row := Rules.make_row(rng, event)
	if event == "diversion":
		# the closed lane is coned off; one of the other two stays open
		row.erase(closed_lane)
		if row.size() > 1:
			row.erase(row.keys()[0])
		row[closed_lane] = "cone"
	# a copy, because a lane change edits the row
	var spawned := row.duplicate()
	for lane: int in spawned:
		var node := _place(spawned[lane], Vector3(lane_x(lane), 0, z), obstacles)
		if spawned[lane] in Rules.TRAFFIC:
			# some are already driving, some pull out from the kerb, some change lane
			if event == "" and lane != 1 and rng.randf() < 0.35:
				_plan_pull_out(node)
			elif spawned[lane] != "truck" and rng.randf() < 0.3:
				_plan_lane_change(node, lane, row)
		if event == "animals":
			# walks across the road as it approaches
			node.set_meta("walk", 1.0 if node.position.x <= 0.0 else -1.0)
	_place_coins(z, event, row, spawned)

# Coins show the way: a line down a free lane, an arc over something low, a row on a carrier's deck.
func _place_coins(z: float, event: String, row: Dictionary, spawned: Dictionary) -> void:
	var free: Array = range(Rules.LANES).filter(func(i: int) -> bool: return not row.has(i))
	for lane: int in spawned:
		if spawned[lane] == "carrier":
			for i in 5:
				_coin(lane, 0.8 + Rules.DECK_HEIGHT, z - 3.2 + i * 1.3)
			return
	if event != "coins":
		for lane: int in spawned:
			if Rules.OBSTACLES[spawned[lane]]["top"] < 1.0 and row.get(lane) == spawned[lane] and rng.randf() < 0.45:
				for i in 5:
					_coin(lane, 0.8 + 1.4 * sin(PI * i / 4.0), z + (i - 2) * 1.2)
				return
	if event == "coins" or rng.randf() < 0.6:
		for lane: int in (free if event == "coins" else [free[rng.randi_range(0, free.size() - 1)]]):
			for i in 6:
				_coin(lane, 0.8, z + (i - 2.5) * 1.35)
	elif rows % 7 == 3:
		var kind: String = Rules.BOOSTS.keys()[rng.randi_range(0, Rules.BOOSTS.size() - 1)]
		_place(kind, Vector3(lane_x(free[0]), 1.0, z), items)

func _coin(lane: int, y: float, z: float) -> void:
	_place("coin", Vector3(lane_x(lane), y, z), items)

# What the vehicle at this place stands on: the road, or a carrier it has driven or jumped onto.
func floor_at(vehicle_x: float, height: float) -> float:
	for node in obstacles:
		if node.get_meta("kind") != "carrier" or node.has_meta("flee") or absf(node.position.x - vehicle_x) >= 1.3:
			continue
		var half: float = Rules.OBSTACLES["carrier"]["half"]
		var along := node.position.z + half
		if along >= 0.0 and along <= half * 2.0 and height >= Rules.deck_height(along) - Rules.DECK_REACH:
			return Rules.deck_height(along)
	return 0.0

# Starts beside the road and drives into its lane, indicating. The lane was already counted as taken.
func _plan_pull_out(node: Node3D) -> void:
	var into: float = node.position.x
	node.position.x = signf(into) * KERB_X
	_indicate(node, into)

# Smart traffic: a vehicle may move to an empty lane, indicating first. Lane count taken stays the same.
func _plan_lane_change(node: Node3D, lane: int, row: Dictionary) -> void:
	var options := [lane - 1, lane + 1].filter(func(i: int) -> bool: return i >= 0 and i < Rules.LANES and not row.has(i))
	if options.is_empty():
		return
	var target: int = options[rng.randi_range(0, options.size() - 1)]
	row.erase(lane)
	row[target] = node.get_meta("kind")
	_indicate(node, lane_x(target))

func _indicate(node: Node3D, to: float) -> void:
	node.set_meta("to", to)
	var arrow := Label3D.new()
	arrow.text = "◀" if to < node.position.x else "▶"
	arrow.font_size = 160
	arrow.modulate = Color("ffb000")
	arrow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	arrow.position.y = 2.6
	arrow.name = "Arrow"
	node.add_child(arrow)

# True when a jumpable obstacle in this lane is about to arrive.
func hop_due(vehicle_x: float, speed: float) -> bool:
	for node in obstacles:
		var time_away: float = (-node.position.z - Rules.OBSTACLES[node.get_meta("kind")]["half"]) / speed
		if time_away > 0.0 and time_away < 0.16 and absf(node.position.x - vehicle_x) < 1.2 and Rules.OBSTACLES[node.get_meta("kind")]["top"] < 1.0:
			return true
	return false

func advance(delta: float, speed: float, vehicle: Vector3, magnet: bool, width := 1.3) -> void:
	clock += delta
	var step := speed * delta
	_move_signals(step)
	_move_items(step, delta, vehicle, magnet)
	for node in obstacles.duplicate():
		var before: float = node.position.z
		var kind: String = node.get_meta("kind")
		node.position.z += step
		_animate(node, kind, delta, before)
		if kind in Rules.TRAFFIC:
			Vehicles.roll_wheels(node, step * 0.5)
		var reach: float = Rules.OBSTACLES[kind]["half"] + 0.8
		# swept check, so a slow frame cannot skip past an obstacle
		# a carrier is only a wall to a vehicle that is not up on it
		var on_top: bool = kind == "carrier" and vehicle.y >= Rules.deck_height(before + Rules.OBSTACLES[kind]["half"]) - Rules.DECK_REACH
		if not on_top and before < reach and node.position.z > -reach and absf(node.position.x - vehicle.x) < width and Rules.hits(kind, vehicle.y, node.position.y):
			obstacle_hit.emit(node)
			if not is_inside_tree() or obstacles.is_empty():
				return
		if node.position.z > 12.0:
			_remove(node, obstacles)

func _animate(node: Node3D, kind: String, delta: float, before: float) -> void:
	var z := node.position.z
	if node.has_meta("flee"):
		node.position.x += node.get_meta("flee") * 9.0 * delta
		node.position.y = absf(sin(clock * 14.0)) * 0.25
		return
	if node.has_meta("walk"):
		node.position.x += node.get_meta("walk") * 0.8 * delta
		node.position.y = absf(sin(clock * 9.0)) * 0.08
		node.rotation.y = 0.0 if node.get_meta("walk") > 0.0 else PI
	if kind == "bouncer":
		node.position.y = absf(sin(clock * 3.5 + node.get_meta("x"))) * 2.6
		node.rotation.x += delta * 6.0
	elif node.has_node("Arrow"):
		var arrow: Label3D = node.get_node("Arrow")
		arrow.visible = fmod(clock, 0.3) < 0.18 and z < -12.0
		if z > -34.0:
			var from := node.position.x
			node.position.x = move_toward(from, node.get_meta("to"), 5.0 * delta)
			node.rotation.y = -(node.position.x - from) / maxf(delta, 0.001) * 0.03
	elif kind in ["police", "vip"]:
		node.position.y = 0.03 * absf(sin(clock * 12.0))
	if kind in ["police", "vip"] and before < -45.0 and z >= -45.0:
		sound_wanted.emit("siren")
	elif kind == "truck" and before < -22.0 and z >= -22.0:
		sound_wanted.emit("horn")
	elif kind == "dog" and before < -25.0 and z >= -25.0:
		sound_wanted.emit("bark")
	elif kind == "cow" and before < -30.0 and z >= -30.0:
		sound_wanted.emit("moo")

func _move_items(step: float, delta: float, vehicle: Vector3, magnet: bool) -> void:
	for node in items.duplicate():
		node.position.z += step
		node.rotate_y(4.0 * delta)
		var kind: String = node.get_meta("kind")
		if magnet and kind == "coin" and node.position.z > -14.0 and node.position.z < 2.0:
			node.position = node.position.move_toward(vehicle + Vector3(0, 0.8, 0), 30.0 * delta)
		var taken := absf(node.position.z) < 1.0 and absf(node.position.x - vehicle.x) < 1.1 and absf(node.position.y - vehicle.y - 0.8) < 1.2
		if taken:
			if kind == "coin":
				coin_taken.emit()
			else:
				boost_taken.emit(kind)
		if taken or node.position.z > 10.0:
			_remove(node, items)

func _move_signals(step: float) -> void:
	for node in signals_ahead.duplicate():
		var before: float = node.position.z
		node.position.z += step
		if before < 0.0 and node.position.z >= 0.0:
			signal_passed.emit()
		if node.position.z > 12.0:
			_remove(node, signals_ahead)

extends Node3D

const Rules := preload("res://scripts/rules.gd")
const Ads := preload("res://scripts/ads.gd")
const Audio := preload("res://scripts/audio.gd")
const World := preload("res://scripts/world.gd")
const Hud := preload("res://scripts/hud.gd")
const Pbr := preload("res://scripts/pbr.gd")
const Scores := preload("res://scripts/scores.gd")
const SAVE_PATH := "user://save.cfg"
const SPAWN_AHEAD := 80.0
const FIRST_ROW := 30.0
const CAR := preload("res://models/rickshaw.glb")
const COIN := preload("res://models/coin.glb")
const OBSTACLES := {
	"barricade": preload("res://models/barricade.glb"),
	"truck": preload("res://models/truck.glb"),
	"pothole": preload("res://models/pothole.glb"),
	"cow": preload("res://models/cow.glb"),
}

enum State { HOME, RUNNING, PAUSED, CRASHED, AD }

var state := State.HOME
var rng := RandomNumberGenerator.new()
var ads := Ads.new()
var audio := Audio.new()
var world := World.new()
var hud := Hud.new()
var car: Node3D
var obstacles: Array[Node3D] = []
var coins: Array[Node3D] = []
var lane := 1
var height := 0.0
var jump_velocity := 0.0
var distance := 0.0
var next_row := FIRST_ROW
var run_coins := 0
var total_coins := 0
var board: Array = []
var last_rank := -1
var best := 0
var finished_runs := 0
var revived := false
var _touch_start := Vector2.ZERO
var _swiped := false

func _ready() -> void:
	rng.randomize()
	_load()
	for node in [world, ads, audio, hud]:
		add_child(node)
	audio.set_muted(audio.muted)
	for scene in [CAR, COIN] + OBSTACLES.values():
		Pbr.apply(scene)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 5.6, 8.4)
	camera.rotation_degrees = Vector3(-23, 0, 0)
	# keep the three lanes in view on tall and wide phones alike
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 42
	add_child(camera)
	car = CAR.instantiate()
	add_child(car)
	hud.play_pressed.connect(play)
	hud.revive_pressed.connect(ask_revive)
	hud.home_pressed.connect(go_home)
	hud.pause_pressed.connect(pause)
	hud.resume_pressed.connect(resume)
	hud.sound_pressed.connect(toggle_sound)
	hud.board_pressed.connect(show_board)
	hud.tapped.connect(audio.play.bind("click"))
	ads.banner_changed.connect(hud.set_banner_loaded)
	hud.set_sound(not audio.muted)
	go_home()

func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		best = cfg.get_value("player", "best", 0)
		total_coins = cfg.get_value("player", "coins", 0)
		board = cfg.get_value("player", "board", [])
		audio.set_muted(cfg.get_value("player", "muted", false))

func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "best", best)
	cfg.set_value("player", "coins", total_coins)
	cfg.set_value("player", "muted", audio.muted)
	cfg.set_value("player", "board", board)
	if cfg.save(SAVE_PATH) != OK:
		push_warning("could not save progress")

func _reset() -> void:
	for node in obstacles + coins:
		node.queue_free()
	obstacles.clear()
	coins.clear()
	lane = 1
	height = 0.0
	jump_velocity = 0.0
	distance = 0.0
	next_row = FIRST_ROW
	run_coins = 0
	revived = false
	last_rank = -1
	car.position = Vector3.ZERO
	car.rotation = Vector3.ZERO

func go_home() -> void:
	_reset()
	state = State.HOME
	audio.stop("engine")
	audio.stop("music")
	hud.show_home(best, total_coins)
	ads.show_banner()

func show_board() -> void:
	if state == State.HOME or state == State.CRASHED:
		hud.show_board(board, last_rank)

func play() -> void:
	if state == State.AD:
		return
	if state == State.CRASHED and Rules.interstitial_due(finished_runs):
		state = State.AD
		ads.show_interstitial(_start_run)
	else:
		_start_run()

func _start_run() -> void:
	_reset()
	_run()
	audio.play("engine")
	audio.play("music")

func _run() -> void:
	state = State.RUNNING
	hud.set_score(int(distance), run_coins)
	hud.show_run()
	ads.hide_banner()

func pause() -> void:
	if state == State.RUNNING:
		state = State.PAUSED
		audio.stop("engine")
		audio.stop("music")
		hud.show_pause()

func resume() -> void:
	if state == State.PAUSED:
		_run()
		audio.play("engine")
		audio.play("music")

func toggle_sound() -> void:
	audio.set_muted(not audio.muted)
	hud.set_sound(not audio.muted)
	_save()

func move(step: int) -> void:
	if state != State.RUNNING:
		return
	var target := clampi(lane + step, 0, Rules.LANES - 1)
	if target != lane:
		lane = target
		audio.play("swerve")

func jump() -> void:
	if state == State.RUNNING and height == 0.0:
		jump_velocity = 9.5
		audio.play("jump")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		pause()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Android back: pause a run, leave a menu, quit from home
		if state == State.RUNNING:
			pause()
		elif state == State.HOME:
			get_tree().quit()
		elif state != State.AD:
			go_home()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		move(-1)
	elif event.is_action_pressed("ui_right"):
		move(1)
	elif event.is_action_pressed("ui_up"):
		jump()
	elif event.is_action_pressed("ui_cancel"):
		pause()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_touch_start = event.position
			_swiped = false
		elif not _swiped and event.position.distance_to(_touch_start) < 30:
			jump()
	elif event is InputEventScreenDrag and not _swiped:
		# act as soon as the finger has moved far enough, not on release
		var swipe: Vector2 = event.position - _touch_start
		if swipe.length() >= 45:
			_swiped = true
			if absf(swipe.x) > absf(swipe.y):
				move(int(signf(swipe.x)))
			elif swipe.y < 0:
				jump()

func _process(delta: float) -> void:
	if state == State.HOME:
		world.scroll(4.0 * delta)
		return
	if state != State.RUNNING:
		return
	var speed := Rules.speed_at(distance)
	var step := speed * delta
	distance += step
	world.scroll(step)
	audio.engine_pitch(speed)
	_drive(delta)
	if distance + SPAWN_AHEAD >= next_row:
		spawn_row(distance - next_row)
		next_row += Rules.row_gap(speed)
	_move_coins(step, delta)
	_move_obstacles(step)
	hud.set_score(int(distance), run_coins)

func _drive(delta: float) -> void:
	var before := car.position.x
	car.position.x = move_toward(before, lane_x(lane), 14.0 * delta)
	jump_velocity -= 27.0 * delta
	var airborne := height > 0.0
	height = maxf(height + jump_velocity * delta, 0.0)
	if airborne and height == 0.0:
		audio.play("land")
	if height == 0.0:
		jump_velocity = 0.0
	car.position.y = height + (0.015 * sin(distance * 3.0) if height == 0.0 else 0.0)
	var lean := (car.position.x - before) / maxf(delta, 0.001)
	car.rotation.z = lerpf(car.rotation.z, -lean * 0.012, 0.3)
	car.rotation.y = lerpf(car.rotation.y, -lean * 0.02, 0.3)

func lane_x(index: int) -> float:
	return (index - 1) * Rules.LANE_WIDTH

func _place(scene: PackedScene, x: float, y: float, z: float, list: Array[Node3D]) -> Node3D:
	var node: Node3D = scene.instantiate()
	node.position = Vector3(x, y, z)
	add_child(node)
	list.append(node)
	return node

func spawn_row(z: float) -> void:
	var row := Rules.make_row(rng)
	for index in row:
		_place(OBSTACLES[row[index]], lane_x(index), 0, z, obstacles).set_meta("kind", row[index])
	var free: Array = range(Rules.LANES).filter(func(i: int) -> bool: return not row.has(i))
	if rng.randf() < 0.5:
		var coin_lane: int = free[rng.randi_range(0, free.size() - 1)]
		for i in 3:
			_place(COIN, lane_x(coin_lane), 0.8, z + (i - 1) * 1.6, coins)

func _move_coins(step: float, delta: float) -> void:
	for node in coins.duplicate():
		node.position.z += step
		node.rotate_y(4.0 * delta)
		var taken := absf(node.position.z) < 1.0 and absf(node.position.x - car.position.x) < 1.0 and height < 1.3
		if taken:
			run_coins += 1
			total_coins += 1
			audio.play("coin")
		if taken or node.position.z > 10.0:
			coins.erase(node)
			node.queue_free()

func _move_obstacles(step: float) -> void:
	for node in obstacles.duplicate():
		var before: float = node.position.z
		node.position.z += step
		var kind: String = node.get_meta("kind")
		var reach: float = Rules.HALF_LENGTH[kind] + 0.8
		# swept check, so a slow frame cannot skip past an obstacle
		if before < reach and node.position.z > -reach and absf(node.position.x - car.position.x) < 1.3 and Rules.hits(kind, height):
			crash(kind)
			return
		if kind == "truck" and before < -20.0 and node.position.z >= -20.0 and absf(node.position.x - car.position.x) < 1.0:
			audio.play("horn")
		if node.position.z > 12.0:
			obstacles.erase(node)
			node.queue_free()

func crash(kind := "truck") -> void:
	if state != State.RUNNING:
		return
	state = State.CRASHED
	finished_runs += 1
	var record := int(distance) > best
	best = maxi(best, int(distance))
	# a revived run replaces its earlier entry
	if revived and last_rank >= 0:
		board.remove_at(last_rank)
	last_rank = Scores.add(board, int(distance), run_coins, Time.get_date_string_from_system())
	_save()
	audio.stop("engine")
	audio.stop("music")
	audio.play("splash" if kind == "pothole" else "crash")
	if record:
		audio.play("record")
	_show_crash()

func _show_crash() -> void:
	hud.show_crash(int(distance), best, last_rank, not revived and ads.rewarded_ready())
	ads.show_banner()

func ask_revive() -> void:
	if state != State.CRASHED or revived:
		return
	state = State.AD
	AudioServer.set_bus_mute(0, true)
	ads.show_rewarded(_after_ad)

func _after_ad(earned: bool) -> void:
	AudioServer.set_bus_mute(0, audio.muted)
	if not earned:
		state = State.CRASHED
		_show_crash()
		return
	revived = true
	for node in obstacles.duplicate():
		if node.position.z > -30.0:
			obstacles.erase(node)
			node.queue_free()
	_run()
	audio.play("engine")
	audio.play("music")

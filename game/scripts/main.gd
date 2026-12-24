# Runs the game: states, input, the player's vehicle, scoring and events.
extends Node3D

const Rules := preload("res://scripts/rules.gd")
const Ads := preload("res://scripts/ads.gd")
const Audio := preload("res://scripts/audio.gd")
const World := preload("res://scripts/world.gd")
const Hud := preload("res://scripts/hud.gd")
const Track := preload("res://scripts/track.gd")
const Boosts := preload("res://scripts/boosts.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const Look := preload("res://scripts/look.gd")
const Scores := preload("res://scripts/scores.gd")
const I18n := preload("res://scripts/i18n.gd")
const Shop := preload("res://scripts/shop.gd")
const HOME_Z := -4.0
const BONUS_EVERY := 500.0
const BONUS_COINS := 50
const UNTIL_HIT := 1e9
const SAVE_PATH := "user://save.cfg"
const EVENT_NAMES := {"monsoon": "Monsoon!", "coins": "Coin festival!", "police": "Police checkpoint", "vip": "VIP convoy",
	"animals": "Animals crossing", "signal": "Red light! Swipe down", "diversion": "Road work: lane closed"}
const EVENT_SECONDS := 11.0
const BRAKE_SECONDS := 2.0

enum State { HOME, RUNNING, PAUSED, CRASHED, AD }

var state := State.HOME
var ads := Ads.new()
var audio := Audio.new()
var world := World.new()
var hud := Hud.new()
var track := Track.new()
var boosts := Boosts.new()
var car: Node3D
# the vehicle on screen; on the home screen it may be a locked one being looked at
var vehicle := "Auto"
var chosen := "Auto"
var owned: Array = ["Auto"]
var shop := Shop.new()
var no_ads := false
var gold := false
var shields := 0
var use_shield := true
# tokens of coin packs already paid out, so one purchase never pays twice
var granted: Array = []
# which menu is open: home, shop, settings, legal or board
var page := "home"
# half way through each zone, so it does not fight with the zone announcement
var next_bonus := BONUS_EVERY / 2
var lane := 1
var height := 0.0
var jump_velocity := 0.0
var distance := 0.0
var clock := 0.0
var run_coins := 0
var total_coins := 0
var streak := 0
var streak_left := 0.0
var best := 0
var board: Array = []
var last_rank := -1
var finished_runs := 0
var _ad_shown_at := 0
var revived := false
var event := ""
var event_left := 0.0
var next_event := 160.0
var brake_left := 0.0
var safe_left := 0.0
var stopped_for_signal := false
var _lane_changed_at := -10.0
var _touch_start := Vector2.ZERO
var _swiped := false

func _ready() -> void:
	I18n.install()
	_load()
	ads.disabled = no_ads
	for node in [world, track, ads, audio, shop, hud]:
		add_child(node)
	audio.set_muted(audio.muted)
	for name: String in Vehicles.ALL:
		Look.apply(Vehicles.ALL[name]["scene"])
	var camera := Camera3D.new()
	camera.position = Vector3(0, 4.7, 7.2)
	camera.rotation_degrees = Vector3(-21.5, 0, 0)
	# keep the three lanes in view on tall and wide phones alike
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 42
	add_child(camera)
	_set_vehicle(vehicle)
	hud.play_pressed.connect(play)
	hud.revive_pressed.connect(ask_revive)
	hud.home_pressed.connect(go_home)
	hud.pause_pressed.connect(pause)
	hud.resume_pressed.connect(resume)
	hud.sound_pressed.connect(toggle_sound)
	hud.page_pressed.connect(open_page)
	hud.back_pressed.connect(back)
	hud.unlock_pressed.connect(unlock_with_coins)
	hud.buy_pressed.connect(func() -> void: shop.buy(Vehicles.ALL[vehicle]["product"]))
	hud.product_pressed.connect(shop.buy)
	hud.shield_pressed.connect(buy_shield)
	hud.shield_toggled.connect(toggle_shield)
	hud.restore_pressed.connect(shop.restore)
	hud.coin_revive_pressed.connect(revive_with_coins)
	shop.bought.connect(_on_bought)
	shop.prices_changed.connect(_refresh)
	hud.vehicle_pressed.connect(next_vehicle)
	hud.language_pressed.connect(next_language)
	hud.privacy_pressed.connect(ads.show_privacy_choices)
	hud.tapped.connect(audio.play.bind("click"))
	ads.banner_changed.connect(hud.set_banner_loaded)
	track.obstacle_hit.connect(_on_hit)
	track.coin_taken.connect(_on_coin)
	track.boost_taken.connect(_on_boost)
	track.sound_wanted.connect(audio.play)
	track.signal_passed.connect(_on_signal)
	hud.set_sound(not audio.muted)
	go_home()

func _load() -> void:
	var cfg := ConfigFile.new()
	var locale := OS.get_locale_language()
	# a damaged or missing save falls back to the one before it
	var loaded := cfg.load(SAVE_PATH) == OK
	if not loaded:
		cfg = ConfigFile.new()
		loaded = cfg.load(SAVE_PATH + ".bak") == OK
	if loaded:
		best = cfg.get_value("player", "best", 0)
		total_coins = cfg.get_value("player", "coins", 0)
		board = cfg.get_value("player", "board", [])
		audio.muted = cfg.get_value("player", "muted", false)
		vehicle = cfg.get_value("player", "vehicle", vehicle)
		owned = cfg.get_value("player", "owned", owned)
		no_ads = cfg.get_value("player", "no_ads", no_ads)
		gold = cfg.get_value("player", "gold", gold)
		shields = cfg.get_value("player", "shields", shields)
		use_shield = cfg.get_value("player", "use_shield", use_shield)
		granted = cfg.get_value("player", "granted", granted)
		locale = cfg.get_value("player", "locale", locale)
	if not Vehicles.ALL.has(vehicle) or vehicle not in owned:
		vehicle = "Auto"
	chosen = vehicle
	TranslationServer.set_locale(locale if locale in I18n.LOCALES else "en")

func _save() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "best", best)
	cfg.set_value("player", "coins", total_coins)
	cfg.set_value("player", "board", board)
	cfg.set_value("player", "muted", audio.muted)
	cfg.set_value("player", "vehicle", chosen)
	cfg.set_value("player", "owned", owned)
	cfg.set_value("player", "locale", TranslationServer.get_locale().left(2))
	cfg.set_value("player", "no_ads", no_ads)
	cfg.set_value("player", "gold", gold)
	cfg.set_value("player", "shields", shields)
	cfg.set_value("player", "use_shield", use_shield)
	cfg.set_value("player", "granted", granted)
	# written beside the save and swapped in, so a kill mid-write loses nothing
	var files := DirAccess.open("user://")
	if cfg.save(SAVE_PATH + ".tmp") != OK or not files:
		push_warning("could not save progress")
		return false
	var check := ConfigFile.new()
	if check.load(SAVE_PATH) == OK:
		files.rename(SAVE_PATH, SAVE_PATH + ".bak")
	return files.rename(SAVE_PATH + ".tmp", SAVE_PATH) == OK

func _set_vehicle(name: String) -> void:
	vehicle = name
	if car:
		car.queue_free()
	car = Vehicles.ALL[name]["scene"].instantiate()
	add_child(car)
	if gold:
		_paint_gold()
	if state == State.HOME:
		car.position.z = HOME_Z

func _paint_gold() -> void:
	for part: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var paint := part.mesh.surface_get_material(i) as ShaderMaterial
			# only body paint has a clear coat
			if paint and paint.get_shader_parameter("clearcoat"):
				var shine: ShaderMaterial = paint.duplicate()
				shine.set_shader_parameter("baked", false)
				shine.set_shader_parameter("albedo", Color("e8b21e"))
				shine.set_shader_parameter("metallic", 0.85)
				shine.set_shader_parameter("roughness", 0.28)
				part.set_surface_override_material(i, shine)

func next_vehicle(step: int) -> void:
	if state != State.HOME:
		return
	var names: Array = Vehicles.ALL.keys()
	_set_vehicle(names[posmod(names.find(vehicle) + step, names.size())])
	if vehicle in owned:
		chosen = vehicle
		_save()
	_refresh()

func unlock(name: String) -> void:
	if name in owned:
		return
	owned.append(name)
	if name == vehicle:
		chosen = name
	_save()

func unlock_with_coins() -> void:
	var price: int = Vehicles.ALL[vehicle]["coins"]
	if state != State.HOME or vehicle in owned or total_coins < price:
		return
	total_coins -= price
	unlock(vehicle)
	audio.play("record")
	_refresh()

func buy_shield() -> void:
	if total_coins < Rules.SHIELD_PRICE:
		return
	total_coins -= Rules.SHIELD_PRICE
	shields += 1
	_save()
	audio.play("power")
	_refresh()

func toggle_shield() -> void:
	use_shield = not use_shield
	_save()
	_refresh()

func _on_bought(product_id: String, token: String, acknowledged: bool) -> void:
	if Rules.PACKS.has(product_id):
		if token not in granted:
			var pack: Dictionary = Rules.PACKS[product_id]
			total_coins += pack["coins"]
			shields += pack["shields"]
			no_ads = no_ads or pack["no_ads"]
			gold = gold or pack["gold"]
			granted = (granted + [token]).slice(-50)
	elif product_id == Rules.REMOVE_ADS:
		no_ads = true
	else:
		for name: String in Vehicles.ALL:
			if Vehicles.ALL[name]["product"] == product_id:
				unlock(name)
	if no_ads:
		ads.disable()
	# finish only what is safely on disk; anything else comes back on the next start
	if _save():
		shop.finish(product_id, token, acknowledged)
	if gold:
		_paint_gold()
	_refresh()

func open_page(name: String) -> void:
	if state == State.HOME or (state == State.CRASHED and name == "board"):
		page = name
		if name == "shop":
			shop.reconnect()
		_refresh()

# Back from a menu page to where it was opened from.
func back() -> void:
	var from := "settings" if page == "legal" else "home"
	page = from
	if state == State.CRASHED:
		_show_crash()
	else:
		_refresh()

# Redraws whichever menu is open.
func _refresh() -> void:
	if state == State.PAUSED:
		hud.show_pause()
	if state == State.CRASHED and page == "home":
		_show_crash()
	if state != State.HOME and not (state == State.CRASHED and page == "board"):
		return
	hud.no_ads = no_ads
	match page:
		"board":
			hud.show_board(board, last_rank)
		"shop":
			hud.show_shop(total_coins, shields, shop.prices, no_ads)
		"settings":
			hud.show_settings(TranslationServer.get_locale().left(2), ads.privacy_choice_offered())
		"legal":
			hud.show_legal()
		_:
			var stats: Dictionary = Vehicles.ALL[vehicle]
			hud.show_home(best, total_coins, {"name": vehicle, "owned": vehicle in owned, "perk": stats["perk"],
				"coins": stats["coins"], "goal": stats["goal"], "money": shop.prices.get(stats["product"], ""),
				"shields": shields if vehicle != "Car" else 0, "use_shield": use_shield})

func next_language() -> void:
	TranslationServer.set_locale(I18n.next(TranslationServer.get_locale().left(2)))
	_save()
	_refresh()

func _reset() -> void:
	track.clear()
	boosts.clear()
	world.reset()
	audio.stop("rain")
	lane = 1
	height = 0.0
	jump_velocity = 0.0
	distance = 0.0
	run_coins = 0
	streak = 0
	revived = false
	last_rank = -1
	event = ""
	next_event = 160.0
	brake_left = 0.0
	safe_left = 0.0
	stopped_for_signal = false
	next_bonus = BONUS_EVERY / 2
	car.position = Vector3.ZERO
	car.rotation = Vector3.ZERO

func go_home() -> void:
	if state == State.PAUSED:
		_record_run()
	_reset()
	state = State.HOME
	audio.stop("engine")
	audio.stop("music")
	car.position.z = HOME_Z
	page = "home"
	_refresh()
	ads.show_banner()

func play() -> void:
	if state == State.AD or vehicle not in owned:
		return
	# also due when the player went Home first
	if not no_ads and Rules.interstitial_due(finished_runs) and _ad_shown_at != finished_runs:
		_ad_shown_at = finished_runs
		state = State.AD
		AudioServer.set_bus_mute(0, true)
		ads.show_interstitial(_after_interstitial)
	else:
		_start_run()

func _after_interstitial() -> void:
	AudioServer.set_bus_mute(0, audio.muted)
	_start_run()

func _start_run() -> void:
	_reset()
	if vehicle == "Car":
		boosts.start("shield", UNTIL_HIT)
	elif use_shield and shields > 0:
		shields -= 1
		boosts.start("shield", UNTIL_HIT)
		_save()
	_run()
	_start_sounds()

func _start_sounds() -> void:
	audio.play("engine")
	audio.play("music")
	if event == "monsoon":
		audio.play("rain")

func _stop_sounds() -> void:
	for sound in ["engine", "music", "rain"]:
		audio.stop(sound)

func _run() -> void:
	state = State.RUNNING
	hud.set_score(int(distance), run_coins, Rules.multiplier(streak))
	hud.show_run()
	ads.hide_banner()

func pause() -> void:
	if state == State.RUNNING:
		state = State.PAUSED
		_save()
		_stop_sounds()
		hud.show_pause()

func resume() -> void:
	if state == State.PAUSED:
		_run()
		_start_sounds()

func toggle_sound() -> void:
	audio.set_muted(not audio.muted)
	hud.set_sound(not audio.muted)
	_save()
	_refresh()

func move(step: int) -> void:
	if state != State.RUNNING:
		return
	var target := clampi(lane + step, 0, Rules.LANES - 1)
	if target != lane:
		_close_shave()
		lane = target
		_lane_changed_at = clock
		audio.play("swerve")

# Swerving away from a blocker at the last moment earns coins.
func _close_shave() -> void:
	for node in track.obstacles:
		var z: float = node.position.z
		if z > -5.0 and z < -1.0 and absf(node.position.x - car.position.x) < 1.0 and clock - _lane_changed_at > 0.3:
			_add_coins(4 if vehicle == "Auto" else 2)
			hud.toast("Close shave!")
			return

func jump() -> void:
	if state == State.RUNNING and height == 0.0:
		jump_velocity = Vehicles.ALL[vehicle]["hop"]
		audio.play("jump")

func brake() -> void:
	if state == State.RUNNING and brake_left <= 0.0:
		brake_left = BRAKE_SECONDS
		audio.play("brake")
		# any brake after the light shows up counts, however early
		stopped_for_signal = track.signals_ahead.any(func(n: Node3D) -> bool: return n.position.z < 0.0)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		pause()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Android back: pause a run, leave a menu, quit from home
		if state == State.RUNNING:
			pause()
		elif state == State.PAUSED:
			resume()
		elif page != "home":
			back()
		elif state == State.HOME:
			get_tree().quit()
		elif state != State.AD:
			go_home()

func _unhandled_input(input: InputEvent) -> void:
	if input.is_action_pressed("ui_left"):
		move(-1)
	elif input.is_action_pressed("ui_right"):
		move(1)
	elif input.is_action_pressed("ui_up"):
		jump()
	elif input.is_action_pressed("ui_down"):
		brake()
	elif input.is_action_pressed("ui_cancel"):
		pause()
	elif (input is InputEventScreenTouch or input is InputEventScreenDrag) and input.index != 0:
		return
	elif input is InputEventScreenTouch:
		if input.pressed:
			_touch_start = input.position
			_swiped = false
		elif not _swiped and input.position.distance_to(_touch_start) < 30:
			jump()
	elif input is InputEventScreenDrag and not _swiped:
		# act as soon as the finger has moved far enough, not on release
		var swipe: Vector2 = input.position - _touch_start
		if swipe.length() >= 45:
			_swiped = true
			if absf(swipe.x) > absf(swipe.y):
				move(int(signf(swipe.x)))
			elif swipe.y < 0:
				jump()
			else:
				brake()

func _process(delta: float) -> void:
	clock += delta
	if state == State.HOME:
		world.scroll(4.0 * delta)
		Vehicles.animate(car, vehicle, 0.0, clock, 0.0, 0.0)
		return
	if state != State.RUNNING:
		return
	var boosting := boosts.has("nitro")
	boosts.tick(delta)
	if boosting and not boosts.has("nitro"):
		safe_left = 1.0
	safe_left -= delta
	brake_left -= delta
	streak_left -= delta
	if streak_left <= 0.0:
		streak = 0
	var speed := Rules.speed_at(distance)
	if brake_left > 0.0:
		speed *= 0.3
	if boosts.has("nitro"):
		speed *= 1.6
	distance += speed * delta
	world.scroll(speed * delta)
	audio.engine_pitch(speed)
	_check_rewards()
	_update_zone()
	_update_event(delta)
	if (boosts.has("autohop") or boosts.has("nitro")) and track.hop_due(car.position.x, speed):
		jump()
	_drive(delta)
	if distance + Track.SPAWN_AHEAD >= track.next_row:
		track.spawn_row(distance - track.next_row, event)
		track.next_row += Rules.row_gap(Rules.speed_at(distance))
	track.advance(delta, speed, car.position, boosts.has("magnet"))
	Vehicles.roll_wheels(car, speed * delta)
	hud.set_score(int(distance), run_coins, Rules.multiplier(streak))
	hud.set_boosts(boosts.left)

func _drive(delta: float) -> void:
	var stats: Dictionary = Vehicles.ALL[vehicle]
	var before := car.position.x
	car.position.x = move_toward(before, Track.lane_x(lane), stats["steer"] * delta)
	jump_velocity -= 27.0 * delta
	var airborne := height > 0.0
	height = maxf(height + jump_velocity * delta, 0.0)
	if airborne and height == 0.0:
		audio.play("land")
	if height == 0.0:
		jump_velocity = 0.0
	Vehicles.animate(car, vehicle, (car.position.x - before) / maxf(delta, 0.001), clock, height, jump_velocity)

# Bonus coins along the way, and vehicles earned by distance.
func _check_rewards() -> void:
	if distance >= next_bonus:
		next_bonus += BONUS_EVERY
		_add_coins(BONUS_COINS)
		hud.toast("Bonus +50 coins!")
		audio.play("bell")
	for name: String in Vehicles.ALL:
		if name not in owned and distance >= Vehicles.ALL[name]["goal"]:
			unlock(name)
			hud.toast(tr("%s unlocked!") % tr(name))
			audio.play("record")

func _update_zone() -> void:
	var zone := Rules.zone_at(distance)
	if zone != world.zone:
		world.set_zone(zone)
		hud.toast(Rules.ZONES[zone])
		audio.play("bell")

func _update_event(delta: float) -> void:
	if event:
		event_left -= delta
		if event_left <= 0.0:
			if event == "monsoon":
				world.set_rain(false)
				audio.stop("rain")
			event = ""
			next_event = distance + track.rng.randf_range(120.0, 220.0)
	elif distance >= next_event:
		start_event(Rules.EVENTS[track.rng.randi_range(0, Rules.EVENTS.size() - 1)])

func start_event(name: String) -> void:
	event = name
	event_left = EVENT_SECONDS
	track.start_event(name)
	hud.toast(EVENT_NAMES[name])
	audio.play("bell")
	if name == "monsoon":
		world.set_rain(true)
		audio.play("rain")

func _add_coins(amount: int) -> void:
	run_coins = maxi(run_coins + amount, 0)
	total_coins = maxi(total_coins + amount, 0)

func _on_coin() -> void:
	streak += 1
	streak_left = Rules.COMBO_WINDOW
	var multiplier := Rules.multiplier(streak)
	_add_coins((multiplier + (1 if vehicle == "Bike" else 0)) * (2 if boosts.has("double") else 1))
	audio.coin(multiplier)

func _on_boost(kind: String) -> void:
	boosts.start(kind, 1.5 if vehicle == "E-rickshaw" else 1.0)
	audio.play("power")
	hud.toast({"magnet": "Magnet", "shield": "Shield", "nitro": "Nitro", "double": "Double coins", "autohop": "Auto hop"}[kind])

func _on_signal() -> void:
	var obeyed := stopped_for_signal
	stopped_for_signal = false
	_add_coins(10 if obeyed else -20)
	hud.toast("Good stop! +10 coins" if obeyed else "Challan! -20 coins")
	audio.play("coin" if obeyed else "siren")

func _on_hit(node: Node3D) -> void:
	if state != State.RUNNING or node.has_meta("flee"):
		return
	# nitro and the shield knock the obstacle off the road instead of ending the run
	if boosts.has("nitro") or safe_left > 0.0 or boosts.has("shield"):
		if boosts.has("shield") and not boosts.has("nitro") and safe_left <= 0.0:
			boosts.use("shield")
			safe_left = 1.0
			audio.play("shield")
		node.set_meta("flee", 1.0 if node.position.x >= car.position.x else -1.0)
		return
	crash(node.get_meta("kind"))

func crash(kind := "truck") -> void:
	if state != State.RUNNING:
		return
	state = State.CRASHED
	var record := _record_run()
	_stop_sounds()
	audio.play("splash" if kind == "pothole" else "crash")
	if record:
		audio.play("record")
	_show_crash()

# Puts the run on the board and saves. True when it beats the best.
func _record_run() -> bool:
	if not revived:
		finished_runs += 1
	var record := int(distance) > best
	best = maxi(best, int(distance))
	# a revived run replaces its earlier entry
	if revived and last_rank >= 0:
		board.remove_at(last_rank)
	last_rank = Scores.add(board, int(distance), run_coins, Time.get_date_string_from_system())
	_save()
	return record

func _show_crash() -> void:
	page = "home"
	hud.no_ads = no_ads
	hud.show_crash(int(distance), best, last_rank, {
		"ad": not revived and not no_ads and ads.rewarded_ready(),
		"free": not revived and no_ads,
		"coins": not revived and total_coins >= Rules.CONTINUE_PRICE})
	ads.show_banner()

func ask_revive() -> void:
	if state != State.CRASHED or revived:
		return
	if no_ads:
		_continue_run()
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
	_continue_run()

func revive_with_coins() -> void:
	if state != State.CRASHED or revived or total_coins < Rules.CONTINUE_PRICE:
		return
	total_coins -= Rules.CONTINUE_PRICE
	_save()
	_continue_run()

func _continue_run() -> void:
	revived = true
	track.clear_near(30.0)
	safe_left = 1.5
	_run()
	_start_sounds()

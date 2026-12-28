# Screenshots: xvfb-run -a godot --path game -s tests/shot.gd -- <out_dir>
extends SceneTree

var game: Node
var dir: String

func shot(name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(dir.path_join(name + ".png"))

# Plays itself so that a screenshot can be taken far down the road.
func drive(frames: int) -> void:
	for i in frames:
		game.safe_left = 1.0
		await process_frame

func _initialize() -> void:
	dir = OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 8:
		await process_frame
	# measure and show the full-quality picture, however slow this machine is
	game.get_node("Quality").set_process(false)
	await shot("home")
	game.xp = 500
	game.open_page("upgrade")
	for i in 5:
		await process_frame
	await shot("upgrade")
	game.back()
	game.track.rng.seed = 5
	game.owned = ["Auto", "E-rickshaw", "Car", "Bike"]
	game.play()
	for i in 12:
		await process_frame
	await shot("coach")
	game.next_event = 1e9
	await drive(110)
	await shot("mumbai")
	game.world.reset(1)
	game.stage = 2
	game.day_clock = game.Rules.STAGE_SECONDS
	await drive(150)
	game.start_event("diversion")
	await drive(60)
	await shot("delhi")
	game.track.clear()
	game.track.next_row = game.distance + 30.0
	game.start_event("crossing")
	await drive(20)
	await shot("crossing-far")
	while game.track.signals_ahead.any(func(n: Node3D) -> bool: return n.position.z < -14.0):
		await drive(1)
	await shot("crossing")
	game.track.clear()
	game.track.next_row = game.distance + 30.0
	game.world.reset(2)
	game.stage = 3
	game.day_clock = 2 * game.Rules.STAGE_SECONDS
	await drive(150)
	game.start_event("monsoon")
	await drive(50)
	await shot("basti")
	game.safe_left = 0.0
	game.crash()
	await shot("crash")
	for name in ["e-rickshaw", "car", "bike"]:
		game.go_home()
		game.next_vehicle(1)
		for i in 5:
			await process_frame
		await shot(name)
	game.go_home()
	game.next_vehicle(1)
	game.play()
	game.next_event = 1e9
	game.track.clear()
	game.track.next_row = 1e9
	# up the ramp
	var carrier: Node3D = game.track._place("carrier", Vector3(0, 0, -16), game.track.obstacles)
	for i in 5:
		game.track._coin(1, 2.4, -16.0 - 3.2 + i * 1.3)
	while carrier.position.z < -2.0:
		await process_frame
	await shot("ramp")
	while carrier.position.z < 0.5:
		await process_frame
	await shot("deck")
	for moment: Array in [["dusk", 95.0], ["night", 150.0], ["dawn", 195.0]]:
		game.day_clock = moment[1]
		for i in 3:
			await process_frame
		await shot(moment[0])
	game.day_clock = 0.0
	game.pause()
	for i in 5:
		await process_frame
	await shot("pause")
	game.world.open_tunnel(game.distance - game.world.TUNNEL_AHEAD + 25.0)
	game.resume()
	for i in 3:
		await process_frame
	await shot("tunnel")
	game.track.clear()
	game.track.next_row = game.distance + 12.0
	game.start_event("portal")
	for i in 40:
		await process_frame
	await shot("portal")
	game.start_event("bonus")
	for i in 40:
		await process_frame
	await shot("bonus")
	game.resume()
	game.go_home()
	game.next_vehicle(3)
	game.play()
	game.next_event = 1e9
	game.track.next_row = 1e9
	for i in 70:
		await process_frame
	game.move(1)
	game.move(1)
	for i in 14:
		await process_frame
	await shot("chase")
	game.move(1)
	for i in 30:
		await process_frame
	await shot("busted")
	game.go_home()
	game.next_language()
	await shot("hindi")
	game.next_language()
	game.owned.erase("Bike")
	game.total_coins = 100
	game.next_vehicle(-1)
	for i in 5:
		await process_frame
	await shot("locked")
	for name in ["settings", "legal", "board", "help"]:
		game.open_page(name)
		for i in 5:
			await process_frame
		await shot(name)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.cfg"))
	quit()

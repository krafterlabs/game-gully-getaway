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
	await shot("home")
	game.track.rng.seed = 5
	game.owned = ["Auto", "E-rickshaw", "Car", "Bike"]
	game.play()
	game.next_event = 1e9
	await drive(110)
	await shot("mumbai")
	game.distance = 505.0
	await drive(150)
	game.start_event("animals")
	await drive(60)
	await shot("delhi")
	game.distance = 1005.0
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
	game.next_language()
	await shot("hindi")
	game.next_language()
	game.owned.erase("Bike")
	game.total_coins = 100
	game.shop.prices["vehicle_bike"] = "₹99.00"
	game._refresh_home()
	for i in 5:
		await process_frame
	await shot("locked")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.cfg"))
	quit()

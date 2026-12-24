# Screenshots: xvfb-run -a godot --path game -s tests/shot.gd -- <out_dir>
extends SceneTree

var game: Node
var dir: String

func shot(name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(dir.path_join(name + ".png"))

func _initialize() -> void:
	dir = OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 10:
		await process_frame
	await shot("home")
	game.rng.seed = 5
	game.play()
	# play itself: steer to an open lane so the run lasts
	for i in 420:
		var blocked := {}
		for node in game.obstacles:
			if node.position.z < 2.0 and node.position.z > -10.0:
				blocked[roundi(node.position.x / 2.2) + 1] = true
		if blocked.has(game.lane):
			for lane in [1, 0, 2]:
				if not blocked.has(lane):
					game.move(lane - game.lane)
					break
		await process_frame
	await shot("play")
	game.crash()
	await shot("crash")
	for distance in [412, 268, 133]:
		load("res://scripts/scores.gd").add(game.board, distance, distance / 30, "2026-12-24")
	game.show_board()
	await shot("board")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.SAVE_PATH))
	quit()

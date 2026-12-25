# Screenshots of the main screens at whatever size the window is: godot -s tests/sizes.gd --resolution WxH -- out_dir
extends SceneTree

func _init() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	for page in ["home", "settings", "help", "board"]:
		if page == "board":
			game.scores.add(1238, 368, "2026-12-24", "Auto", 3)
		if page != "home":
			game.open_page(page)
		for i in 8:
			await process_frame
		root.get_texture().get_image().save_png(out + "/" + page + ".png")
	quit()

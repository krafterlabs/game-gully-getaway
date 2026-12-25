# Frame cost of a run, to compare two versions on one machine. Not the frame rate of a phone.
# xvfb-run -a godot --path game --disable-vsync -s tests/bench.gd
extends SceneTree

func _initialize() -> void:
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	Engine.max_fps = 0
	for i in 12:
		await process_frame
	# measure and show the full-quality picture, however slow this machine is
	game.get_node("Quality").set_process(false)
	game.track.rng.seed = 5
	game.play()
	game.next_event = 1e9
	for i in 30:
		game.safe_left = 1.0
		await process_frame
	var from := Time.get_ticks_usec()
	for i in 40:
		game.safe_left = 1.0
		await process_frame
	print("frame %.0f ms, %d draw calls, %d triangles" % [(Time.get_ticks_usec() - from) / 40000.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()

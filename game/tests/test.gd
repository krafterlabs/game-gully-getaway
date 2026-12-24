# Run: godot --headless --path game -s tests/test.gd
extends SceneTree

const Rules := preload("res://scripts/rules.gd")
var failures := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)

func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for i in 10000:
		check(Rules.make_row(rng).size() < Rules.LANES, "a row blocked every lane")
	check(Rules.speed_at(1e9) == Rules.MAX_SPEED, "speed is capped")
	check(Rules.hits("pothole", 0.0) and not Rules.hits("pothole", 1.0), "pothole can be hopped")
	check(Rules.hits("barricade", 1.5) and Rules.hits("truck", 1.5), "blockers cannot be hopped")
	check(Rules.hits("cow", 1.5), "cows cannot be hopped")
	var Scores: GDScript = load("res://scripts/scores.gd")
	var board := []
	check(Scores.add(board, 50, 1, "d") == 0 and Scores.add(board, 80, 0, "d") == 0 and Scores.add(board, 60, 0, "d") == 1, "board ranks runs")
	for i in 20:
		Scores.add(board, 100 + i, 0, "d")
	check(board.size() == Scores.KEEP and Scores.add(board, 1, 0, "d") == -1, "board keeps ten")
	check(not Rules.interstitial_due(0) and not Rules.interstitial_due(2) and Rules.interstitial_due(3), "ad frequency")
	var script: GDScript = load("res://scripts/main.gd")
	check(script != null and script.can_instantiate(), "main.gd compiles")
	if failures:
		quit(1)
		return
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	check(game.state == game.State.HOME, "starts at home")
	game.play()
	game.move(-5)
	check(game.lane == 0, "lane is clamped")
	game.pause()
	check(game.state == game.State.PAUSED, "pauses")
	game.resume()
	game.distance = 100.0
	game.crash()
	check(game.state == game.State.CRASHED and game.hud.is_open(), "crash shows the menu")
	game.ask_revive()
	check(game.state == game.State.RUNNING, "debug revive resumes")
	game.crash()
	var rows: int = game.board.size()
	game.ask_revive()
	check(game.state == game.State.CRASHED, "only one revive per run")
	check(game.board.size() == rows, "a revived run is listed once")
	game.play()
	check(game.state == game.State.RUNNING and game.distance == 0.0, "play again resets")
	game.go_home()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.SAVE_PATH))
	print("failures: ", failures)
	quit(1 if failures else 0)

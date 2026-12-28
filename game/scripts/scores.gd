# The local scoreboards: highest score first, one for everyone and one per vehicle.
# The game only calls add and top, so a server can stand behind them later.
extends RefCounted

const Progression := preload("res://scripts/progression.gd")

const KEEP := 10
const ALL := ""

# vehicle name (or ALL) -> runs
var boards := {}

func top(vehicle := ALL) -> Array:
	return boards.get(vehicle, [])

# Boards from a save. Runs from before there was a score get one, and the order follows it.
func load_boards(saved: Dictionary) -> void:
	boards = saved
	for board: Array in boards.values():
		for run: Dictionary in board:
			if not run.has("score"):
				run["score"] = Progression.score(run["distance"], run.get("coins", 0))
		board.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["score"] > b["score"])

# levels: the vehicle's perk levels, which with the stages driven set the score multiplier; skipped ones do not count.
# Returns the 0-based rank on the overall board, or -1 when the run does not make it.
func add(distance: int, coins: int, date: String, vehicle: String, stage: int, levels := 0, skipped := 0) -> int:
	var score := Progression.score(distance, coins, Progression.tenths(levels, stage - skipped))
	var run := {"score": score, "distance": distance, "coins": coins, "date": date, "vehicle": vehicle, "stage": stage}
	_insert(vehicle, run)
	return _insert(ALL, run)

func _insert(key: String, run: Dictionary) -> int:
	if run["distance"] <= 0:
		return -1
	var board: Array = boards.get(key, []).duplicate()
	var rank := 0
	while rank < board.size() and board[rank]["score"] >= run["score"]:
		rank += 1
	if rank >= KEEP:
		return -1
	board.insert(rank, run)
	if board.size() > KEEP:
		board.resize(KEEP)
	boards[key] = board
	return rank

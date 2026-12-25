# The local scoreboards: best runs first, one for everyone and one per vehicle.
# The game only calls add and top, so a server can stand behind them later.
extends RefCounted

const KEEP := 10
const ALL := ""

# vehicle name (or ALL) -> runs
var boards := {}

func top(vehicle := ALL) -> Array:
	return boards.get(vehicle, [])

# Returns the 0-based rank on the overall board, or -1 when the run does not make it.
func add(distance: int, coins: int, date: String, vehicle: String, stage: int) -> int:
	var run := {"distance": distance, "coins": coins, "date": date, "vehicle": vehicle, "stage": stage}
	_insert(vehicle, run)
	return _insert(ALL, run)

func _insert(key: String, run: Dictionary) -> int:
	if run["distance"] <= 0:
		return -1
	var board: Array = boards.get(key, []).duplicate()
	var rank := 0
	while rank < board.size() and board[rank]["distance"] >= run["distance"]:
		rank += 1
	if rank >= KEEP:
		return -1
	board.insert(rank, run)
	if board.size() > KEEP:
		board.resize(KEEP)
	boards[key] = board
	return rank

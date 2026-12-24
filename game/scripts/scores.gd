# The local scoreboard: best runs first.
extends RefCounted

const KEEP := 10

# Returns the 0-based rank of the new run, or -1 when it does not make the board.
static func add(board: Array, distance: int, coins: int, date: String) -> int:
	if distance <= 0:
		return -1
	var rank := 0
	while rank < board.size() and board[rank]["distance"] >= distance:
		rank += 1
	if rank >= KEEP:
		return -1
	board.insert(rank, {"distance": distance, "coins": coins, "date": date})
	if board.size() > KEEP:
		board.resize(KEEP)
	return rank

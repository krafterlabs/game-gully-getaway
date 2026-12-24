# Three goals that every vehicle can finish. Each pays out and then asks for more. No scene code.
extends RefCounted

# kind -> [words, first target, step per tier]
const ALL := {
	"metres": ["Drive %d m", 600, 400],
	"coins": ["Collect %d coins", 30, 20],
	"shaves": ["%d close shaves", 2, 1],
}
const REWARD := 50

static func target(kind: String, tier: int) -> int:
	return ALL[kind][1] + ALL[kind][2] * tier

# Which goals this run has just reached. tiers and done are updated; done is per run.
static func check(progress: Dictionary, tiers: Dictionary, done: Dictionary) -> Array:
	var reached := []
	for kind: String in ALL:
		if not done.has(kind) and progress.get(kind, 0) >= target(kind, tiers.get(kind, 0)):
			done[kind] = true
			tiers[kind] = tiers.get(kind, 0) + 1
			reached.append(kind)
	return reached

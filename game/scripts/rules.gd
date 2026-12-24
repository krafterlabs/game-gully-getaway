# Game rules with no scene code, so they can be tested headless.
extends RefCounted

const LANES := 3
const LANE_WIDTH := 2.2
const START_SPEED := 12.0
const MAX_SPEED := 30.0
const BLOCKERS: Array[String] = ["barricade", "truck", "cow"]
# half length along the road, per obstacle
const HALF_LENGTH := {"pothole": 0.7, "barricade": 0.6, "truck": 2.1, "cow": 0.5}
const INTERSTITIAL_EVERY := 3

static func speed_at(distance: float) -> float:
	return minf(START_SPEED + distance * 0.02, MAX_SPEED)

# One row: lane -> obstacle kind. At least one lane is always left empty.
static func make_row(rng: RandomNumberGenerator) -> Dictionary:
	var free := rng.randi_range(0, LANES - 1)
	var row := {}
	for lane in LANES:
		if lane != free and rng.randf() < 0.65:
			var roll := rng.randf()
			row[lane] = "pothole" if roll < 0.55 else BLOCKERS[rng.randi_range(0, BLOCKERS.size() - 1)]
	return row

# Time between rows stays roughly constant as speed rises.
static func row_gap(speed: float) -> float:
	return speed * 0.9

static func hits(kind: String, height: float) -> bool:
	return height < (0.35 if kind == "pothole" else 1.7)

static func interstitial_due(finished_runs: int) -> bool:
	return finished_runs > 0 and finished_runs % INTERSTITIAL_EVERY == 0

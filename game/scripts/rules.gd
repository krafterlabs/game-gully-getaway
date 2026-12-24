# Game rules with no scene code, so they can be tested headless.
extends RefCounted

const LANES := 3
const LANE_WIDTH := 2.2
const START_SPEED := 12.0
const MAX_SPEED := 30.0
const INTERSTITIAL_EVERY := 3
const ZONE_LENGTH := 500.0
const ZONES: Array[String] = ["Mumbai", "Delhi", "Basti"]
const EVENTS: Array[String] = ["monsoon", "coins", "police", "vip", "animals", "signal", "diversion"]
const BOOSTS := {"magnet": 8.0, "shield": 15.0, "nitro": 5.0, "double": 10.0, "autohop": 9.0}
const COMBO_WINDOW := 2.0
const SHIELD_PRICE := 150
const CONTINUE_PRICE := 200
const REMOVE_ADS := "remove_ads"
# Play product id -> what it gives. Money prices are set in Play Console.
const PACKS := {
	"coins_1": {"coins": 1000, "shields": 0, "no_ads": false, "gold": false},
	"coins_2": {"coins": 5500, "shields": 3, "no_ads": false, "gold": false},
	"coins_3": {"coins": 16000, "shields": 10, "no_ads": false, "gold": false},
	"coins_4": {"coins": 75000, "shields": 50, "no_ads": true, "gold": false},
	"coins_5": {"coins": 450000, "shields": 200, "no_ads": true, "gold": true},
}

# half: half length along the road. top: hop higher than this to clear it.
const OBSTACLES := {
	"pothole": {"half": 0.7, "top": 0.35},
	"dog": {"half": 0.4, "top": 0.7},
	"cone": {"half": 0.3, "top": 0.8},
	"barricade": {"half": 0.6, "top": 9.0},
	"bouncer": {"half": 0.6, "top": 9.0},
	"cow": {"half": 0.5, "top": 9.0},
	"taxi": {"half": 1.3, "top": 9.0},
	"police": {"half": 1.3, "top": 9.0},
	"vip": {"half": 1.3, "top": 9.0},
	"truck": {"half": 2.1, "top": 9.0},
	"car": {"half": 1.35, "top": 9.0},
	"rickshaw": {"half": 1.2, "top": 9.0},
	"erickshaw": {"half": 1.2, "top": 9.0},
	"bike": {"half": 1.0, "top": 9.0},
}
# anything with wheels that can drive, change lane or pull out from the kerb
const TRAFFIC: Array[String] = ["taxi", "car", "rickshaw", "erickshaw", "bike", "truck"]
# what two lanes of a blockade are made of
const BLOCKADES := [["barricade", "barricade"], ["truck", "cone"], ["barricade", "cone"], ["car", "cone"], ["cow", "cow"]]
const BLOCKADE_CHANCE := 0.12
const COMMON: Array[String] = ["pothole", "pothole", "pothole", "barricade", "truck", "cow", "taxi", "car", "rickshaw", "erickshaw", "bike", "dog", "bouncer"]

static func speed_at(distance: float) -> float:
	return minf(START_SPEED + distance * 0.015, MAX_SPEED)

static func zone_at(distance: float) -> int:
	return int(distance / ZONE_LENGTH) % ZONES.size()

# One row: lane -> obstacle kind. At least one lane is always left empty.
static func make_row(rng: RandomNumberGenerator, event := "") -> Dictionary:
	if event == "coins":
		return {}
	if event == "animals":
		return {rng.randi_range(0, LANES - 1): "dog" if rng.randf() < 0.6 else "cow"}
	var free := rng.randi_range(0, LANES - 1)
	var row := {}
	if event == "" and rng.randf() < BLOCKADE_CHANCE:
		var pair: Array = BLOCKADES[rng.randi_range(0, BLOCKADES.size() - 1)].duplicate()
		for lane in LANES:
			if lane != free:
				row[lane] = pair.pop_back()
		return row
	for lane in LANES:
		if lane == free or rng.randf() >= 0.65:
			continue
		var kind: String = COMMON[rng.randi_range(0, COMMON.size() - 1)]
		if event == "monsoon" and rng.randf() < 0.7:
			kind = "pothole"
		elif event == "police":
			kind = "police" if rng.randf() < 0.5 else "cone"
		elif event == "vip":
			kind = "vip"
		row[lane] = kind
	return row

# Time between rows stays roughly constant as speed rises.
static func row_gap(speed: float) -> float:
	return speed * 0.95

# Is a vehicle of this hop height touching the obstacle? lift is the obstacle's own bounce.
static func hits(kind: String, height: float, lift := 0.0) -> bool:
	if lift > 1.7:
		return false
	return height < OBSTACLES[kind]["top"]

static func multiplier(streak: int) -> int:
	return mini(1 + streak / 5, 5)

static func interstitial_due(finished_runs: int) -> bool:
	return finished_runs > 0 and finished_runs % INTERSTITIAL_EVERY == 0

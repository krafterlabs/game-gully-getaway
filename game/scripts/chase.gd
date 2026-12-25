# The police on your tail. No scene code, so it can be tested headless.
# A stumble brings them close; a second one while they are close gets you caught.
extends RefCounted

const INTRO := 2.5
const CLOSE_FOR := 8.0
const STUMBLE_FOR := 1.4
# a double flick of the thumb is one mistake, not two
const FORGIVE := 0.6
const SLOWDOWN := 0.55
# slowed, you see the police behind; this alone never gets you caught
const SEEN_FOR := 3.0

var intro_left := 0.0
var close_left := 0.0
var stumble_left := 0.0
var seen_left := 0.0

func start() -> void:
	intro_left = INTRO
	close_left = 0.0
	stumble_left = 0.0
	seen_left = 0.0

func tick(delta: float) -> void:
	intro_left = maxf(intro_left - delta, 0.0)
	close_left = maxf(close_left - delta, 0.0)
	stumble_left = maxf(stumble_left - delta, 0.0)
	seen_left = maxf(seen_left - delta, 0.0)

# A knock that costs speed but does not call the police.
func slow() -> void:
	stumble_left = STUMBLE_FOR
	seen_left = SEEN_FOR

# True when this mistake gets the player caught.
func stumble() -> bool:
	if stumble_left > STUMBLE_FOR - FORGIVE:
		return false
	var caught := close_left > 0.0
	close_left = CLOSE_FOR
	stumble_left = STUMBLE_FOR
	return caught

func in_sight() -> bool:
	return close_left > 0.0 or intro_left > 0.0 or seen_left > 0.0

func pace() -> float:
	return SLOWDOWN if stumble_left > 0.0 else 1.0

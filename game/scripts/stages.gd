# What each stage of a run brings. Twelve stages make one long run, then it starts over. No scene code.
# A stage is 70 s and a day 210 s, so the three hours below repeat: day, dusk, night.
extends RefCounted

const Rules := preload("res://scripts/rules.gd")
# coins only at the start of a stage, to catch a breath
const CALM_SECONDS := 6.0
# how far into its stage the event begins
const EVENT_AT := 20.0
# stage -> district, traffic added to it, and its new element: the event no earlier stage had
const TABLE: Array[Array] = [
	["Neel Bay", [], ""],
	["Qila Bazaar", ["taxi", "taxi"], "festival"],
	["Basti", ["bike", "bike"], "police"],
	["Neel Bay", ["car", "car"], "signal"],
	["Qila Bazaar", ["rickshaw", "erickshaw"], "monsoon"],
	["Basti", ["erickshaw", "erickshaw"], "checkpoint"],
	["Neel Bay", ["car", "taxi"], "vip"],
	["Qila Bazaar", ["truck", "truck"], "diversion"],
	["Basti", ["rickshaw", "bike"], "portal"],
	["Neel Bay", ["bike", "taxi"], "coins"],
	["Qila Bazaar", ["truck", "car"], "crossing"],
	["Basti", ["rickshaw", "rickshaw"], "fog"],
]

static func district(stage: int) -> String:
	return TABLE[(stage - 1) % TABLE.size()][0]

static func mix(stage: int) -> Array:
	return TABLE[(stage - 1) % TABLE.size()][1]

static func event(stage: int) -> String:
	return TABLE[(stage - 1) % TABLE.size()][2]

static func is_calm(seconds: float) -> bool:
	return seconds >= Rules.STAGE_SECONDS and fposmod(seconds, Rules.STAGE_SECONDS) < CALM_SECONDS

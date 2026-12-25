# What each stage of a run brings. Twelve stages make one long run, then it starts over. No scene code.
# A stage is 70 s and a day 210 s, so the three hours below repeat: day, dusk, night.
extends RefCounted

const Rules := preload("res://scripts/rules.gd")
# coins only at the start of a stage, to catch a breath
const CALM_SECONDS := 6.0
# how far into its stage the event begins
const EVENT_AT := 20.0
const TABLE: Array[String] = [
	"", "festival", "police",
	"signal", "monsoon", "checkpoint",
	"vip", "diversion", "portal",
	"coins", "crossing", "police",
]

static func event(stage: int) -> String:
	return TABLE[(stage - 1) % TABLE.size()]

static func is_calm(seconds: float) -> bool:
	return seconds >= Rules.STAGE_SECONDS and fposmod(seconds, Rules.STAGE_SECONDS) < CALM_SECONDS

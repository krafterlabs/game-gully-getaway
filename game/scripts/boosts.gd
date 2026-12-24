# Which boosters are running, and for how long.
extends RefCounted

const Rules := preload("res://scripts/rules.gd")

var left := {}

func start(kind: String) -> void:
	left[kind] = Rules.BOOSTS[kind]

func has(kind: String) -> bool:
	return left.has(kind)

func use(kind: String) -> void:
	left.erase(kind)

func tick(delta: float) -> void:
	for kind in left.keys():
		left[kind] -= delta
		if left[kind] <= 0.0:
			left.erase(kind)

func clear() -> void:
	left.clear()

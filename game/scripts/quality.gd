# Lowers the picture one step at a time when the phone cannot hold the frame rate.
extends Node

const World := preload("res://scripts/world.gd")
const LOW_FPS := 55.0
# seconds below that before a step
const PATIENCE := 4.0
# loading and the shader warm-up are slow on every phone
const SETTLE := 6.0
# the steps: no bloom, then a smaller 3D picture, then no shadows
const LOW_SCALE := 0.6
const LAST := 3

var level := 0
var _world: World
var _age := 0.0
var _slow := 0.0

func _init(world: World = null) -> void:
	_world = world
	name = "Quality"

# True when it is time to step down.
func tick(fps: float, delta: float) -> bool:
	_age += delta
	_slow = _slow + delta if _age > SETTLE and fps < LOW_FPS else 0.0
	if _slow < PATIENCE or level == LAST:
		return false
	level += 1
	_slow = 0.0
	return true

# shortcut: never steps back up, so it cannot flicker; reset it from settings if players ask
func _process(delta: float) -> void:
	# one long stall, like coming back to the app, is not a slow phone
	if tick(Engine.get_frames_per_second(), minf(delta, 0.25)):
		if level == 1:
			_world.set_glow(false)
		elif level == 2:
			get_viewport().scaling_3d_scale = LOW_SCALE
		else:
			_world.set_shadows(false)

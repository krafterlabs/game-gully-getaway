# All on-screen UI, styled after Indian highway signs and truck art. Reports taps as signals.
extends CanvasLayer

signal play_pressed
signal revive_pressed
signal home_pressed
signal resume_pressed
signal pause_pressed
signal sound_pressed
signal board_pressed
signal tapped

const DISPLAY := preload("res://fonts/display.tres")
const BODY := preload("res://fonts/body.tres")
const HOUSE_AD := preload("res://art/house_ad.png")
const SIGN_GREEN := Color("0b6e4f")
const MILE_YELLOW := Color("ffc400")
const TRUCK_RED := Color("c8222c")
const PAINT_WHITE := Color("fff8e7")
const TAR := Color("23242a")

var _root: Control
var _milestone: Control
var _score: Label
var _coins: Label
var _pause: Button
var _screen: VBoxContainer
var _ad_slot: TextureRect
var _sound_on := true

func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_run_hud()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.offset_bottom = -150
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)
	_screen = VBoxContainer.new()
	_screen.add_theme_constant_override("separation", 20)
	center.add_child(_screen)
	_ad_slot = TextureRect.new()
	_ad_slot.texture = HOUSE_AD
	_ad_slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ad_slot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ad_slot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_ad_slot.offset_top = -140
	_ad_slot.offset_bottom = -30
	_root.add_child(_ad_slot)
	_apply_safe_area()

# The score is a highway milestone: yellow cap, white stone.
func _build_run_hud() -> void:
	_milestone = VBoxContainer.new()
	_milestone.position = Vector2(28, 32)
	_milestone.add_theme_constant_override("separation", 0)
	_root.add_child(_milestone)
	var cap := _plate(MILE_YELLOW, TAR, 4, 60, 0, _milestone)
	_label(cap, "गड्ढा रश", 24, TAR)
	var stone := _plate(PAINT_WHITE, TAR, 4, 0, 12, _milestone)
	stone.custom_minimum_size = Vector2(220, 0)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", -14)
	stone.add_child(rows)
	_score = _label(rows, "0 m", 52, TAR)
	_coins = _label(rows, "0 coins", 28, TRUCK_RED)
	_pause = _button("II", func() -> void: pause_pressed.emit(), _root, false, Vector2(96, 90))
	_pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_pause.position += Vector2(-28, 32)

# Keeps the score clear of notches and camera holes.
func _apply_safe_area() -> void:
	if not OS.has_feature("mobile"):
		return
	var window := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	_root.offset_top = safe.position.y * get_viewport().get_visible_rect().size.y / window.y

func _plate(fill: Color, edge: Color, width: int, top_radius: int, bottom_radius: int, parent: Node) -> PanelContainer:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(width)
	style.corner_radius_top_left = top_radius
	style.corner_radius_top_right = top_radius
	style.corner_radius_bottom_left = bottom_radius
	style.corner_radius_bottom_right = bottom_radius
	style.set_content_margin_all(14)
	style.shadow_color = Color(0, 0, 0, 0.3)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 6)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel

func _label(parent: Node, text: String, size: int, color: Color, font: Font = DISPLAY) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label

# Primary buttons are yellow number plates; the rest are white with the same red rim.
func _button(text: String, action: Callable, parent: Node, primary := true, size := Vector2(500, 108)) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = size
	button.add_theme_font_override("font", DISPLAY)
	button.add_theme_font_size_override("font_size", 46 if primary else 34)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, TAR)
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = MILE_YELLOW if primary else PAINT_WHITE
		if state == "pressed":
			style.bg_color = style.bg_color.darkened(0.15)
		style.border_color = TRUCK_RED
		style.set_border_width_all(6)
		style.border_width_bottom = 6 if state == "pressed" else 12
		style.set_corner_radius_all(18)
		if state == "focus":
			style.draw_center = false
			style.border_color = Color.WHITE
		button.add_theme_stylebox_override(state, style)
	button.pressed.connect(func() -> void:
		tapped.emit()
		action.call())
	parent.add_child(button)
	return button

func _clear() -> void:
	for child in _screen.get_children():
		_screen.remove_child(child)
		child.queue_free()
	_screen.show()

func _sign_board(title: String, subtitle: String) -> VBoxContainer:
	var outer := _plate(SIGN_GREEN, PAINT_WHITE, 6, 24, 24, _screen)
	outer.custom_minimum_size = Vector2(580, 0)
	var rows := VBoxContainer.new()
	outer.add_child(rows)
	_label(rows, title, 76, PAINT_WHITE).add_theme_constant_override("line_spacing", -44)
	if subtitle:
		_label(rows, subtitle, 34, MILE_YELLOW, BODY)
	return rows

func _row(buttons: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_screen.add_child(row)
	for entry in buttons:
		_button(entry[0], entry[1], row, false, Vector2(240, 90))

func _sound_entry() -> Array:
	return ["Sound on" if _sound_on else "Sound off", func() -> void: sound_pressed.emit()]

var _last_screen := Callable()

func show_home(best: int, coins: int) -> void:
	_last_screen = show_home.bind(best, coins)
	_clear()
	var rows := _sign_board("Gaddha Rush", "गड्ढा रश")
	_label(rows, "Best %d m\n%d coins saved" % [best, coins], 34, PAINT_WHITE, BODY)
	_button("Play", func() -> void: play_pressed.emit(), _screen)
	_row([["Top runs", func() -> void: board_pressed.emit()], _sound_entry()])
	var hint := _plate(TAR, TRUCK_RED, 4, 14, 14, _screen)
	_label(hint, "Swipe to steer. Swipe up to hop potholes.", 26, PAINT_WHITE, BODY)
	_finish_menu()

func show_crash(distance: int, best: int, rank: int, can_revive: bool) -> void:
	_last_screen = Callable()
	_clear()
	var verdict := "New best run!" if rank == 0 else ("Number %d on your board" % (rank + 1) if rank > 0 else "Best %d m" % best)
	var rows := _sign_board("Dhadaam!", verdict)
	_label(rows, "%d m" % distance, 110, PAINT_WHITE)
	if can_revive:
		_button("Watch ad, keep going", func() -> void: revive_pressed.emit(), _screen)
	_button("Play again", func() -> void: play_pressed.emit(), _screen, not can_revive)
	_row([["Home", func() -> void: home_pressed.emit()], ["Top runs", func() -> void: board_pressed.emit()]])
	_finish_menu()

func show_pause() -> void:
	_last_screen = show_pause
	_clear()
	_sign_board("Paused", "")
	_button("Keep driving", func() -> void: resume_pressed.emit(), _screen)
	_row([["Home", func() -> void: home_pressed.emit()], _sound_entry()])
	_finish_menu()

func show_board(board: Array, highlight: int) -> void:
	_clear()
	var rows := _sign_board("Top runs", "")
	if board.is_empty():
		_label(rows, "No runs yet. Drive one!", 34, PAINT_WHITE, BODY)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", -6)
	rows.add_child(grid)
	for i in board.size():
		var color := MILE_YELLOW if i == highlight else PAINT_WHITE
		for text in ["%d" % (i + 1), "%d m" % board[i]["distance"], "%d coins" % board[i]["coins"], board[i]["date"]]:
			_label(grid, text, 32, color, BODY).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_button("Back", func() -> void: home_pressed.emit(), _screen)
	_finish_menu()

func _finish_menu() -> void:
	_set_playing(false)
	_ad_slot.show()

func show_run() -> void:
	_screen.hide()
	_ad_slot.hide()
	_set_playing(true)

func is_open() -> bool:
	return _screen.visible

func _set_playing(playing: bool) -> void:
	_pause.visible = playing
	_milestone.visible = playing

func set_score(distance: int, coins: int) -> void:
	_score.text = "%d m" % distance
	_coins.text = "%d coins" % coins

# Redraws the current menu so its sound button shows the new state.
func set_sound(on: bool) -> void:
	_sound_on = on
	if _last_screen.is_valid() and _screen.visible:
		_last_screen.call()

func set_banner_loaded(loaded: bool) -> void:
	_ad_slot.self_modulate.a = 0.0 if loaded else 1.0

# All on-screen UI, styled after Indian highway signs and truck art. Reports taps as signals.
extends CanvasLayer

signal play_pressed
signal revive_pressed
signal home_pressed
signal resume_pressed
signal pause_pressed
signal sound_pressed
signal tapped
signal unlock_pressed
signal buy_pressed
signal vehicle_pressed(step: int)
signal language_pressed
signal privacy_pressed
signal page_pressed(page: String)
signal back_pressed
signal product_pressed(product_id: String)
signal shield_pressed
signal shield_toggled
signal restore_pressed
signal coin_revive_pressed

const I18n := preload("res://scripts/i18n.gd")
const Rules := preload("res://scripts/rules.gd")

const DISPLAY := preload("res://fonts/display.tres")
const BODY := preload("res://fonts/body.tres")
const HOUSE_AD := preload("res://art/house_ad.png")
const SIGN_GREEN := Color("0b6e4f")
const MILE_YELLOW := Color("ffc400")
const TRUCK_RED := Color("c8222c")
const PAINT_WHITE := Color("fff8e7")
const TAR := Color("23242a")
# one column: every menu control is this wide or an equal share of it
const COLUMN := 540.0

var _root: Control
var _milestone: Control
var _score: Label
var _coins: Label
var _pause: Button
var _screen: VBoxContainer
var _ad_slot: TextureRect
var _sound_on := true
var no_ads := false
var _boosts: Label
var _toast: Label
var _toast_left := 0.0

func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_run_hud()
	_build_overlay()
	_screen = VBoxContainer.new()
	_screen.anchor_left = 0.5
	_screen.anchor_right = 0.5
	_screen.anchor_bottom = 1.0
	_screen.offset_left = -COLUMN / 2
	_screen.offset_right = COLUMN / 2
	_screen.offset_top = 40
	_screen.offset_bottom = -165
	_screen.alignment = BoxContainer.ALIGNMENT_CENTER
	_screen.add_theme_constant_override("separation", 18)
	_root.add_child(_screen)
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
	_pause = _button("II", func() -> void: pause_pressed.emit(), _root, false)
	_pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_pause.position += Vector2(-28, 32)

func _build_overlay() -> void:
	_toast = _label(_root, "", 52, PAINT_WHITE)
	_toast.add_theme_color_override("font_outline_color", TAR)
	_toast.add_theme_constant_override("outline_size", 16)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_toast.offset_top = 390
	_boosts = _label(_root, "", 30, MILE_YELLOW)
	_boosts.add_theme_color_override("font_outline_color", TAR)
	_boosts.add_theme_constant_override("outline_size", 10)
	_boosts.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_boosts.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_boosts.position += Vector2(-30, 140)

func _process(delta: float) -> void:
	_toast_left -= delta
	_toast.modulate.a = clampf(_toast_left * 3.0, 0.0, 1.0)

# A short announcement over the road, popping in.
func toast(text: String) -> void:
	_toast.text = tr(text)
	_toast_left = 2.2
	_toast.pivot_offset = _toast.size / 2
	_toast.scale = Vector2.ONE * 0.6
	create_tween().tween_property(_toast, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func set_boosts(left: Dictionary) -> void:
	var names := {"magnet": "Magnet", "shield": "Shield", "nitro": "Nitro", "double": "Double coins", "autohop": "Auto hop"}
	_boosts.text = "\n".join(left.keys().map(func(kind: String) -> String: return tr(names[kind]) if left[kind] > 999.0 else "%s %d" % [tr(names[kind]), ceili(left[kind])]))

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
func _button(text: String, action: Callable, parent: Node, primary := true) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(96, 108 if primary else 92)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.clip_text = true
	button.add_theme_font_override("font", DISPLAY)
	button.add_theme_font_size_override("font_size", 46 if primary else 34)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, TAR)
	button.add_theme_color_override("font_disabled_color", Color(TAR, 0.45))
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = MILE_YELLOW if primary else PAINT_WHITE
		if state == "pressed":
			style.bg_color = style.bg_color.darkened(0.15)
		if state == "disabled":
			style.bg_color = style.bg_color.lerp(Color("9a9a9a"), 0.6)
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
	button.resized.connect(_fit.bind(button), CONNECT_DEFERRED)
	parent.add_child(button)
	return button

func _fit(button: Button) -> void:
	var font := button.get_theme_font("font")
	if not button.has_meta("size"):
		button.set_meta("size", button.get_theme_font_size("font_size"))
	var font_size: int = button.get_meta("size")
	var room := button.size.x - 28
	while font_size > 14 and Array(tr(button.text).split("\n")).any(
			func(line: String) -> bool: return font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room):
		font_size -= 2
	button.add_theme_font_size_override("font_size", font_size)

func _clear() -> void:
	for child in _screen.get_children():
		_screen.remove_child(child)
		child.queue_free()
	_screen.show()
	_screen.offset_bottom = -165
	_screen.add_theme_constant_override("separation", 18)

func _sign_board(title: String, subtitle: String) -> VBoxContainer:
	var outer := _plate(SIGN_GREEN, PAINT_WHITE, 6, 24, 24, _screen)
	var rows := VBoxContainer.new()
	outer.add_child(rows)
	_label(rows, title, 76, PAINT_WHITE).add_theme_constant_override("line_spacing", -44)
	if subtitle:
		_label(rows, subtitle, 34, MILE_YELLOW, BODY)
	return rows

# Buttons side by side, sharing the column equally.
func _row(buttons: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_screen.add_child(row)
	for entry in buttons:
		_button(entry[0], entry[1], row, false).add_theme_font_size_override("font_size", 32)

# button text and action for the sound switch
func _sound_entry() -> Array:
	return ["Sound on" if _sound_on else "Sound off", func() -> void: sound_pressed.emit()]

# vehicle: name, owned, perk, coins, goal, money (Play price text, "" if not on sale)
func show_home(best: int, coins: int, vehicle: Dictionary) -> void:
	_clear()
	var rows := _sign_board("Gaddha Rush", "गड्ढा रश")
	_label(rows, tr("Best %d m") % best + "  •  " + tr("%d coins") % coins, 30, PAINT_WHITE, BODY)
	_note(rows, "Swipe to steer, up to hop, down to brake.", 24)
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(space)
	var picker := HBoxContainer.new()
	picker.add_theme_constant_override("separation", 18)
	_screen.add_child(picker)
	_button("<", func() -> void: vehicle_pressed.emit(-1), picker, false).size_flags_horizontal = Control.SIZE_FILL
	var card := _plate(TAR, MILE_YELLOW, 4, 18, 18, picker)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var about := VBoxContainer.new()
	about.add_theme_constant_override("separation", -4)
	card.add_child(about)
	_label(about, vehicle["name"], 38, PAINT_WHITE)
	_note(about, vehicle["perk"] if vehicle["owned"] else tr("or drive %d m in one run") % vehicle["goal"], 24)
	_button(">", func() -> void: vehicle_pressed.emit(1), picker, false).size_flags_horizontal = Control.SIZE_FILL
	if vehicle["owned"]:
		_button("Play", func() -> void: play_pressed.emit(), _screen)
	else:
		var ways := [[tr("Unlock: %d coins") % vehicle["coins"], func() -> void: unlock_pressed.emit()]]
		if vehicle["money"]:
			ways.append([tr("Buy %s") % vehicle["money"], func() -> void: buy_pressed.emit()])
		var unlock_button: Button = null
		for way: Array in ways:
			var button := _button(way[0], way[1], _screen)
			button.add_theme_font_size_override("font_size", 36)
			unlock_button = unlock_button if unlock_button else button
		unlock_button.disabled = coins < vehicle["coins"]
	if vehicle["owned"] and vehicle["shields"] > 0:
		_button(tr("Shield start: %s (%d)") % [tr("on") if vehicle["use_shield"] else tr("off"), vehicle["shields"]],
			func() -> void: shield_toggled.emit(), _screen, false)
	_row([["Shop", _page("shop")], ["Top runs", _page("board")], ["Settings", _page("settings")]])
	_finish_menu()

func _page(name: String) -> Callable:
	return func() -> void: page_pressed.emit(name)

func _back() -> void:
	_button("Back", func() -> void: back_pressed.emit(), _screen, false)

func show_shop(coins: int, shields: int, prices: Dictionary, ads_removed: bool) -> void:
	_clear()
	var rows := _sign_board("Shop", tr("%d coins") % coins)
	for id: String in Rules.PACKS:
		var pack: Dictionary = Rules.PACKS[id]
		var parts := []
		if pack["shields"]:
			parts.append(tr("%d shields") % pack["shields"])
		if pack["no_ads"]:
			parts.append(tr("No ads"))
		if pack["gold"]:
			parts.append(tr("Gold paint"))
		_product(tr("%d coins") % pack["coins"], " + ".join(parts), id, prices)
	if not ads_removed:
		_product(tr("Remove ads"), "", Rules.REMOVE_ADS, prices)
	var shield := _button(tr("1 shield for %d coins (you have %d)") % [Rules.SHIELD_PRICE, shields], func() -> void: shield_pressed.emit(), _screen, false)
	shield.disabled = coins < Rules.SHIELD_PRICE
	_row([["Restore", func() -> void: restore_pressed.emit()], ["Back", func() -> void: back_pressed.emit()]])
	var note := _plate(TAR, MILE_YELLOW, 3, 14, 14, _screen)
	_note(note, "Coins, shields and everything in a coin pack are lost if you uninstall. Vehicles and Remove ads bought on their own come back.", 22)
	_finish_menu()
	_ad_slot.hide()
	_screen.offset_bottom = -20
	_screen.add_theme_constant_override("separation", 12)

# A thing sold for money; the price is whatever Play reports.
func _product(title: String, extras: String, id: String, prices: Dictionary) -> void:
	# the price is on the first line, where a long list of extras cannot push it out
	var text: String = title + "   " + prices.get(id, "—") + ("\n+ " + extras if extras else "")
	var button := _button(text, func() -> void: product_pressed.emit(id), _screen)
	button.custom_minimum_size.y = 82
	button.add_theme_font_size_override("font_size", 24)
	button.add_theme_constant_override("line_spacing", -12)
	button.disabled = not prices.has(id)

func show_settings(locale: String, offer_privacy: bool) -> void:
	_clear()
	_sign_board("Settings", "")
	var sound := _sound_entry()
	_button(sound[0], sound[1], _screen, false)
	_button(I18n.NAMES.get(locale, "English"), func() -> void: language_pressed.emit(), _screen, false)
	_button("Terms and privacy", _page("legal"), _screen, false)
	if offer_privacy:
		_button("Ad privacy", func() -> void: privacy_pressed.emit(), _screen, false)
	_back()
	_finish_menu()

func show_legal() -> void:
	_clear()
	var panel := _plate(PAINT_WHITE, SIGN_GREEN, 6, 18, 18, _screen)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 820)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var text := _label(scroll, FileAccess.get_file_as_string("res://legal.txt"), 24, TAR, BODY)
	text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.mouse_filter = Control.MOUSE_FILTER_PASS
	_back()
	_finish_menu()

# Small wrapping text in the body font.
func _note(parent: Node, text: String, size: int) -> void:
	var label := _label(parent, text, size, MILE_YELLOW, BODY)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

# revive: which ways to continue are on offer: ad, free, coins
func show_crash(distance: int, best: int, rank: int, revive: Dictionary) -> void:
	_clear()
	var verdict := tr("New best run!") if rank == 0 else (tr("Number %d on your board") % (rank + 1) if rank > 0 else tr("Best %d m") % best)
	var rows := _sign_board("Dhadaam!", verdict)
	_label(rows, tr("%d m") % distance, 110, PAINT_WHITE)
	if revive["ad"]:
		_button("Watch ad, keep going", func() -> void: revive_pressed.emit(), _screen)
	if revive["free"]:
		_button("Keep going", func() -> void: revive_pressed.emit(), _screen)
	if revive["coins"]:
		_button(tr("Keep going: %d coins") % Rules.CONTINUE_PRICE, func() -> void: coin_revive_pressed.emit(), _screen, false)
	_button("Play again", func() -> void: play_pressed.emit(), _screen, not (revive["ad"] or revive["free"]))
	_row([["Home", func() -> void: home_pressed.emit()], ["Top runs", _page("board")]])
	_finish_menu()
	_screen.modulate.a = 0.0
	create_tween().tween_property(_screen, "modulate:a", 1.0, 0.22)

func show_pause() -> void:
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
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", -6)
	rows.add_child(grid)
	for i in board.size():
		var color := MILE_YELLOW if i == highlight else PAINT_WHITE
		for text in ["%d" % (i + 1), tr("%d m") % board[i]["distance"], tr("%d coins") % board[i]["coins"], board[i]["date"]]:
			_label(grid, text, 25, color, BODY).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_back()
	_finish_menu()

func _finish_menu() -> void:
	_set_playing(false)
	_ad_slot.visible = not no_ads

func show_run() -> void:
	_screen.hide()
	_ad_slot.hide()
	_set_playing(true)

func is_open() -> bool:
	return _screen.visible

func _set_playing(playing: bool) -> void:
	_pause.visible = playing
	_milestone.visible = playing
	_boosts.visible = playing
	_toast.visible = playing

func set_score(distance: int, coins: int, multiplier: int) -> void:
	_score.text = tr("%d m") % distance
	_coins.text = tr("%d coins") % coins + ("  x%d" % multiplier if multiplier > 1 else "")

func set_sound(on: bool) -> void:
	_sound_on = on

func set_banner_loaded(loaded: bool) -> void:
	_ad_slot.self_modulate.a = 0.0 if loaded else 1.0

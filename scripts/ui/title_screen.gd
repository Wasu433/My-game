extends Control
## Title screen with an RPG Maker-style menu.
## Up / Down moves the cursor, Z / Enter picks. "Options" is grayed out until it exists.
## "Continue" opens the load list, and is grayed out while there are no save files.

const FIRST_SCENE := "res://scenes/bedroom/bedroom.tscn"

## Menu items in order. "enabled": false = grayed out and does nothing when picked.
## "continue" is only enabled when a save exists (see _is_enabled).
const MENU := [
	{"id": "new_game", "text": "New game", "enabled": true},
	{"id": "continue", "text": "Continue", "enabled": true},
	{"id": "options", "text": "Options", "enabled": false},
	{"id": "exit", "text": "Exit", "enabled": true},
]

const TEXT_COLOR := Color("#efe6f5")
const DISABLED_COLOR := Color("#5f5668")
const CURSOR_BORDER := Color(0.85, 0.8, 0.9)

var _rows: Array[PanelContainer] = []
var _cursor := 0
var _started := false
var _cursor_style: StyleBoxFlat
var _empty_style: StyleBoxEmpty


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Game.theme
	Game.frame.visible = false

	var bg := ColorRect.new()
	bg.color = Color("#120e16")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	box.add_child(Game.make_label("THE LAST CANVAS", 56, Color("#efe6f5")))
	box.add_child(Game.make_label("Demo · Arc 1", 20, Color("#8f8299")))
	box.add_child(Control.new())
	var menu_center := CenterContainer.new()
	menu_center.add_child(_build_menu())
	box.add_child(menu_center)

	var controls := Game.make_label("ลูกศร / WASD = เดิน    Shift = วิ่ง    Z / Enter / Space = ตรวจสอบ, คุย", 16, Color("#6f6478"))
	controls.anchor_left = 0.0
	controls.anchor_right = 1.0
	controls.anchor_top = 1.0
	controls.anchor_bottom = 1.0
	controls.offset_top = -48
	controls.offset_bottom = -16
	add_child(controls)

	if SaveGame.has_any():
		_cursor = 1  # Start on "Continue" when there's something to continue
	_update_cursor()
	Game.fade_in(0.8)


## The window: a dark panel with a thin light border, one row per menu item.
func _build_menu() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.04, 0.07, 0.92)
	style.border_color = CURSOR_BORDER
	style.set_border_width_all(2)
	style.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", style)

	_cursor_style = StyleBoxFlat.new()
	_cursor_style.bg_color = Color(1, 1, 1, 0.08)
	_cursor_style.border_color = CURSOR_BORDER
	_cursor_style.set_border_width_all(2)
	_cursor_style.set_content_margin_all(4)
	_cursor_style.content_margin_left = 10
	_cursor_style.content_margin_right = 10
	_empty_style = StyleBoxEmpty.new()
	_empty_style.set_content_margin_all(4)
	_empty_style.content_margin_left = 10
	_empty_style.content_margin_right = 10

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 2)
	panel.add_child(list)
	for item: Dictionary in MENU:
		var row := PanelContainer.new()
		var label := Game.make_label(item.text, 26, TEXT_COLOR if _is_enabled(item) else DISABLED_COLOR)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.custom_minimum_size.x = 170
		row.add_child(label)
		list.add_child(row)
		_rows.append(row)
	return panel


func _update_cursor() -> void:
	for i in _rows.size():
		_rows[i].add_theme_stylebox_override("panel", _cursor_style if i == _cursor else _empty_style)


func _process(_delta: float) -> void:
	# The cursor box pulses softly, like RPG Maker's.
	_cursor_style.border_color.a = 0.55 + 0.45 * absf(sin(Time.get_ticks_msec() / 450.0))


func _unhandled_input(event: InputEvent) -> void:
	if _started or Game.busy:
		return
	if event.is_action_pressed("move_up", true):
		_cursor = wrapi(_cursor - 1, 0, MENU.size())
		_update_cursor()
	elif event.is_action_pressed("move_down", true):
		_cursor = wrapi(_cursor + 1, 0, MENU.size())
		_update_cursor()
	elif event.is_action_pressed("interact"):
		_pick(MENU[_cursor])


func _is_enabled(item: Dictionary) -> bool:
	if item.id == "continue":
		return SaveGame.has_any()
	return item.enabled


func _pick(item: Dictionary) -> void:
	if not _is_enabled(item):
		return
	match item.id:
		"new_game":
			_started = true
			Game.flags.clear()
			Game.play_time = 0.0
			Game.change_scene(FIRST_SCENE, 1.0)
		"continue":
			var slot: int = await Game.pick_save_slot(false)
			if slot >= 0 and Game.load_game(slot):
				_started = true
		"exit":
			_started = true
			await Game.fade_out(0.5)
			get_tree().quit()

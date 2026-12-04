class_name PauseMenu
extends CanvasLayer
## Pause menu, opened with Esc in a level (Game.open_pause_menu). The level stays visible
## at the top, then a command window (Items / Settings / Back to title), then a big window
## showing the picked page. It opens on the items she has picked up.
##
## Left / Right picks a command, Z / Enter opens it, Esc / X closes the menu.
## Items: Up / Down picks an item and shows what it is (data/items/items.json), Esc / X goes back.
## Settings: Up / Down picks a row, Left / Right changes it, Esc / X goes back to the commands.

## true = go back to the title screen, false = keep playing.
signal closed(to_title: bool)


const COMMANDS := [
	{"id": "items", "text": "ไอเทม"},
	{"id": "settings", "text": "ตั้งค่า"},
	{"id": "title", "text": "กลับหน้าเมนู"},
]
const SETTINGS := [
	{"id": "volume", "text": "ระดับเสียง"},
	{"id": "fullscreen", "text": "เต็มจอ"},
]

const TEXT_COLOR := Color("#efe6f5")
const HINT_COLOR := Color("#8f8299")
const SELECTED_FILL := Color("#a5978a")  # Command under the cursor
const IDLE_FILL := Color(0, 0, 0, 0.35)

enum Focus { COMMANDS, SETTINGS, ITEMS }

var _focus := Focus.COMMANDS
var _command := 0
var _setting := 0
var _item := 0
var _item_rows: Array[PanelContainer] = []
var _item_info: Label
var _buttons: Array[PanelContainer] = []
var _setting_rows: Array[PanelContainer] = []
var _setting_values: Array[Label] = []
var _page: VBoxContainer
var _hint: Label
var _selected_style: StyleBoxFlat
var _idle_style: StyleBoxFlat
var _row_cursor: StyleBoxFlat
var _row_empty: StyleBoxEmpty
var _accept_input := false
var _done := false


func _ready() -> void:
	layer = 101
	process_mode = Node.PROCESS_MODE_ALWAYS

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = Game.theme
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.3)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	_build_styles()

	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 24
	column.offset_right = -24
	column.offset_top = 56  # Leaves a strip of the level showing above
	column.offset_bottom = -24
	column.add_theme_constant_override("separation", 10)
	root.add_child(column)

	# Command window
	var commands := Game.make_window()
	column.add_child(commands)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 14)
	commands.add_child(buttons)
	for item: Dictionary in COMMANDS:
		var button := PanelContainer.new()
		button.custom_minimum_size = Vector2(220, 64)
		var label := Game.make_label(item.text, 30, TEXT_COLOR)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
		label.add_theme_constant_override("outline_size", 6)
		button.add_child(label)
		buttons.add_child(button)
		_buttons.append(button)

	# Main window: the current page (items or settings)
	var main := Game.make_window()
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(main)
	var right := VBoxContainer.new()
	main.add_child(right)
	_page = VBoxContainer.new()
	_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page.add_theme_constant_override("separation", 8)
	right.add_child(_page)
	_hint = Game.make_label("", 15, HINT_COLOR)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(_hint)

	_show_items()
	_update_commands()
	_update_hint()

	# Ignore the Esc press that opened the menu.
	await get_tree().process_frame
	_accept_input = true


func _build_styles() -> void:
	_selected_style = StyleBoxFlat.new()
	_selected_style.bg_color = SELECTED_FILL
	_selected_style.set_content_margin_all(6)
	_idle_style = StyleBoxFlat.new()
	_idle_style.bg_color = IDLE_FILL
	_idle_style.set_content_margin_all(6)

	_row_cursor = StyleBoxFlat.new()
	_row_cursor.bg_color = Color(1, 1, 1, 0.08)
	_row_cursor.border_color = Game.WINDOW_BORDER
	_row_cursor.set_border_width_all(2)
	_row_cursor.set_content_margin_all(6)
	_row_cursor.content_margin_left = 14
	_row_cursor.content_margin_right = 14
	_row_empty = StyleBoxEmpty.new()
	_row_empty.set_content_margin_all(6)
	_row_empty.content_margin_left = 14
	_row_empty.content_margin_right = 14


func _process(_delta: float) -> void:
	# The settings cursor pulses softly, like the other menus.
	_row_cursor.border_color.a = 0.55 + 0.45 * absf(sin(Time.get_ticks_msec() / 450.0))


# --- Pages (the right side of the main window) ---

func _clear_page() -> void:
	for child in _page.get_children():
		child.queue_free()
	_setting_rows.clear()
	_setting_values.clear()
	_item_rows.clear()
	_item_info = null


func _page_title(text: String) -> void:
	var title := Game.make_label(text, 26, TEXT_COLOR)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_page.add_child(title)
	var line := ColorRect.new()
	line.color = Color(Game.WINDOW_BORDER, 0.3)
	line.custom_minimum_size.y = 1
	_page.add_child(line)


## Items she carries. They live in Game.flags["items"] (a list of names), so they're saved with the game.
func _show_items() -> void:
	_clear_page()
	_page_title("ไอเทม")
	var items: Array = Game.flags.get("items", [])
	if items.is_empty():
		var none := Game.make_label("ยังไม่มีไอเทม", 22, HINT_COLOR)
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_page.add_child(none)
		return
	for item: Variant in items:
		var row := PanelContainer.new()
		var label := Game.make_label(str(item), 22, TEXT_COLOR)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(label)
		_page.add_child(row)
		_item_rows.append(row)
	# What the item under the cursor is.
	var line := ColorRect.new()
	line.color = Color(Game.WINDOW_BORDER, 0.3)
	line.custom_minimum_size.y = 1
	_page.add_child(line)
	_item_info = Game.make_label("", 20, TEXT_COLOR)
	_item_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_item_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_page.add_child(_item_info)
	_update_items()


func _update_items() -> void:
	var items: Array = Game.flags.get("items", [])
	for i in _item_rows.size():
		var active := _focus == Focus.ITEMS and i == _item
		_item_rows[i].add_theme_stylebox_override("panel", _row_cursor if active else _row_empty)
	if _item_info == null:
		return
	if _focus == Focus.ITEMS and _item < items.size():
		var info := Game.item_description(str(items[_item]))
		_item_info.text = info if info != "" else "ไม่มีคำอธิบาย"
		_item_info.add_theme_color_override("font_color", TEXT_COLOR)
	else:
		_item_info.text = "กด Z เพื่อดูรายละเอียดของแต่ละชิ้น"
		_item_info.add_theme_color_override("font_color", HINT_COLOR)


func _show_settings() -> void:
	_clear_page()
	_page_title("ตั้งค่า")
	for item: Dictionary in SETTINGS:
		var row := PanelContainer.new()
		var cols := HBoxContainer.new()
		row.add_child(cols)
		var name_label := Game.make_label(item.text, 24, TEXT_COLOR)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(name_label)
		var value := Game.make_label("", 24, TEXT_COLOR)
		value.custom_minimum_size.x = 160
		cols.add_child(value)
		_page.add_child(row)
		_setting_rows.append(row)
		_setting_values.append(value)
	_update_settings()


func _update_settings() -> void:
	for i in _setting_rows.size():
		var active := _focus == Focus.SETTINGS and i == _setting
		_setting_rows[i].add_theme_stylebox_override("panel", _row_cursor if active else _row_empty)
		var text := ""
		match SETTINGS[i].id:
			"volume":
				text = "%d%%" % Game.volume
			"fullscreen":
				text = "เปิด" if Game.fullscreen else "ปิด"
		_setting_values[i].text = ("◀  %s  ▶" % text) if active else text


func _change_setting(step: int) -> void:
	match SETTINGS[_setting].id:
		"volume":
			Game.volume = clampi(Game.volume + step * 10, 0, 100)
		"fullscreen":
			Game.fullscreen = not Game.fullscreen
	Game.apply_settings()
	Game.save_settings()
	_update_settings()


# --- Cursor and input ---

func _update_commands() -> void:
	for i in _buttons.size():
		var selected := _focus == Focus.COMMANDS and i == _command
		var style := _selected_style if i == _command else _idle_style
		_buttons[i].add_theme_stylebox_override("panel", style)
		_buttons[i].modulate.a = 1.0 if selected or _focus == Focus.COMMANDS else 0.6


func _update_hint() -> void:
	if _focus == Focus.ITEMS:
		_hint.text = "↑ / ↓ = เลือก     Esc / X = กลับ"
	elif _focus == Focus.SETTINGS:
		_hint.text = "↑ / ↓ = เลือก     ← / → = ปรับ     Esc / X = กลับ"
	else:
		_hint.text = "← / → = เลือก     Z / Enter = ตกลง     Esc / X = ปิดเมนู"


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()  # The paused level doesn't get keys.
	if not _accept_input or _done:
		return
	if _focus == Focus.SETTINGS:
		_settings_input(event)
		return
	if _focus == Focus.ITEMS:
		_items_input(event)
		return
	if event.is_action_pressed("move_left", true):
		_command = wrapi(_command - 1, 0, COMMANDS.size())
		_update_commands()
	elif event.is_action_pressed("move_right", true):
		_command = wrapi(_command + 1, 0, COMMANDS.size())
		_update_commands()
	elif event.is_action_pressed("interact") and not event.is_echo():
		_pick(COMMANDS[_command].id)
	elif event.is_action_pressed("cancel") and not event.is_echo():
		_close(false)


func _items_input(event: InputEvent) -> void:
	if event.is_action_pressed("move_up", true):
		_item = wrapi(_item - 1, 0, _item_rows.size())
		_update_items()
	elif event.is_action_pressed("move_down", true):
		_item = wrapi(_item + 1, 0, _item_rows.size())
		_update_items()
	elif event.is_action_pressed("cancel") and not event.is_echo():
		_focus = Focus.COMMANDS
		_update_items()
		_update_commands()
		_update_hint()


func _settings_input(event: InputEvent) -> void:
	if event.is_action_pressed("move_up", true):
		_setting = wrapi(_setting - 1, 0, SETTINGS.size())
		_update_settings()
	elif event.is_action_pressed("move_down", true):
		_setting = wrapi(_setting + 1, 0, SETTINGS.size())
		_update_settings()
	elif event.is_action_pressed("move_left", true):
		_change_setting(-1)
	elif event.is_action_pressed("move_right", true) or (event.is_action_pressed("interact") and not event.is_echo()):
		_change_setting(1)
	elif event.is_action_pressed("cancel") and not event.is_echo():
		_focus = Focus.COMMANDS
		_update_settings()
		_update_commands()
		_update_hint()


func _pick(id: String) -> void:
	match id:
		"items":
			_show_items()
			if not _item_rows.is_empty():
				_focus = Focus.ITEMS
				_item = 0
				_update_items()
				_update_commands()
				_update_hint()
		"settings":
			_show_settings()
			_focus = Focus.SETTINGS
			_setting = 0
			_update_settings()
			_update_commands()
			_update_hint()
		"title":
			_accept_input = false  # The question below takes the keys
			var ask := "กลับไปหน้าเมนูหลักไหม?\nสิ่งที่ยังไม่ได้บันทึกจะหายไป"
			var answer: int = await Game.choose(ask, ["กลับหน้าเมนู", "ไม่"], 1)
			if answer == 0:
				_close(true)
			else:
				_accept_input = true


func _close(to_title: bool) -> void:
	_done = true
	closed.emit(to_title)

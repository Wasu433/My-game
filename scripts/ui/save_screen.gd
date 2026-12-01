class_name SaveScreen
extends CanvasLayer
## Full-screen save / load file list, RPG Maker style: a header window with the question,
## then a window listing all SaveGame.MAX_SLOTS files as tall rows. A used row shows the
## character she plays as, where she saved, when, and the play time.
## Don't make one directly: use `await Game.pick_save_slot(saving)`.
##
## Up / Down moves the cursor (the list scrolls), Z / Enter picks, X / Esc cancels.

## The picked slot, or -1 when cancelled.
signal closed(slot: int)

const TEXT_COLOR := Color("#efe6f5")
const DISABLED_COLOR := Color("#6f6478")
const HINT_COLOR := Color("#8f8299")
const BORDER := Color(0.85, 0.8, 0.9)
const HIGHLIGHT := Color("#ecd2a8")      # Fill of the row under the cursor
const HIGHLIGHT_TEXT := Color("#3a2f3f")  # Text on that fill
const ROW_HEIGHT := 118.0
const ROW_GAP := 6.0
const MARGIN := 24.0


## One file in the list. Drawn in code so the layout matches the reference exactly.
class SlotRow extends Control:
	var title := ""
	var data: Dictionary = {}
	var selected := false
	var sprite: Texture2D

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var path := str(data.get("sprite", ""))
		if path != "" and ResourceLoader.exists(path):
			sprite = load(path) as Texture2D

	func _process(_delta: float) -> void:
		if selected:
			queue_redraw()  # For the pulsing highlight

	func _draw() -> void:
		var font: Font = Game.theme.default_font
		var used := not data.is_empty()
		if selected:
			var pulse := 0.82 + 0.18 * absf(sin(Time.get_ticks_msec() / 450.0))
			draw_rect(Rect2(Vector2.ZERO, size), Color(HIGHLIGHT, pulse))
		else:
			draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.04))
		var text := HIGHLIGHT_TEXT if selected else TEXT_COLOR
		var dim := HIGHLIGHT_TEXT.lightened(0.3) if selected else HINT_COLOR
		var name_color := text if used else (dim if selected else DISABLED_COLOR)

		_text(font, title, Vector2(18, 12), 24, name_color)
		if not used:
			return

		# The character she plays as, standing on a little shadow
		if sprite:
			var h := size.y - 18.0
			var w := sprite.get_width() * h / sprite.get_height()
			var feet := Vector2(250, size.y - 8)
			draw_set_transform(feet + Vector2(0, -2), 0.0, Vector2(1.6, 0.45))
			draw_circle(Vector2.ZERO, 14.0, Color(0, 0, 0, 0.3))
			draw_set_transform(Vector2.ZERO)
			draw_texture_rect(sprite, Rect2(feet.x - w / 2.0, feet.y - h, w, h), false)

		_text(font, str(data.get("place", "")), Vector2(330, 14), 24, text)
		var when := str(data.get("saved_at", "")).replace("T", "  ").left(17)
		_text(font, when, Vector2(330, 50), 17, dim)
		var time := Game.format_time(float(data.get("play_time", 0.0)))
		draw_string(font, Vector2(0, size.y - 14), time, HORIZONTAL_ALIGNMENT_RIGHT,
			size.x - 20, 24, text)

	## Draws text with its top-left corner at `at`.
	func _text(font: Font, s: String, at: Vector2, font_size: int, color: Color) -> void:
		draw_string(font, at + Vector2(0, font.get_ascent(font_size)), s,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


var saving := true
var cursor := 0

var _rows: Array[SlotRow] = []
var _scroll: ScrollContainer
var _more_up: Label
var _more_down: Label
var _accept_input := false
var _done := false


func _ready() -> void:
	layer = 101  # Above the dialogue box and the side borders
	process_mode = Node.PROCESS_MODE_ALWAYS

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = Game.theme
	add_child(root)

	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.025, 0.05, 0.94)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)

	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = MARGIN
	column.offset_right = -MARGIN
	column.offset_top = MARGIN
	column.offset_bottom = -MARGIN
	column.add_theme_constant_override("separation", 10)
	root.add_child(column)

	# Header window: the question, with the keys on the right
	var header := Game.make_window()
	column.add_child(header)
	var head_row := HBoxContainer.new()
	header.add_child(head_row)
	var question := Game.make_label("จะบันทึกลงไฟล์ไหน?" if saving else "จะโหลดไฟล์ไหน?", 24, TEXT_COLOR)
	question.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	question.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_child(question)
	var keys := Game.make_label("Z = เลือก    X = ยกเลิก", 16, HINT_COLOR)
	keys.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head_row.add_child(keys)

	# List window: one tall row per file
	var list_window := Game.make_window()
	list_window.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(list_window)
	var list_box := VBoxContainer.new()
	list_box.add_theme_constant_override("separation", 0)
	list_window.add_child(list_box)

	_more_up = Game.make_label("▲", 14, TEXT_COLOR)
	list_box.add_child(_more_up)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.resized.connect(_update_scroll)
	list_box.add_child(_scroll)
	_more_down = Game.make_label("▼", 14, TEXT_COLOR)
	list_box.add_child(_more_down)

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", int(ROW_GAP))
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(list)

	var first_empty := -1
	for slot in SaveGame.MAX_SLOTS:
		var row := SlotRow.new()
		row.title = "File %d" % (slot + 1)
		row.data = SaveGame.read(slot)
		row.custom_minimum_size.y = ROW_HEIGHT
		list.add_child(row)
		_rows.append(row)
		if row.data.is_empty() and first_empty < 0:
			first_empty = slot
	# Saving starts on the first empty file, loading on the newest save.
	cursor = first_empty if saving and first_empty >= 0 else maxi(SaveGame.newest_slot(), 0)
	_update_cursor()

	# Ignore the key press that opened this screen.
	await get_tree().process_frame
	_accept_input = true


func _update_cursor() -> void:
	for i in _rows.size():
		_rows[i].selected = i == cursor
		_rows[i].queue_redraw()
	_update_scroll()


## Scrolls so the cursor row is on screen, and shows ▲ / ▼ when there are more files.
func _update_scroll() -> void:
	var view := _scroll.size.y
	if view <= 0.0:
		return  # Not laid out yet; called again when it is
	var step := ROW_HEIGHT + ROW_GAP
	var top := cursor * step
	var scroll := float(_scroll.scroll_vertical)
	if top < scroll:
		scroll = top
	elif top + ROW_HEIGHT > scroll + view:
		scroll = top + ROW_HEIGHT - view
	_scroll.scroll_vertical = int(scroll)
	var total := _rows.size() * step - ROW_GAP
	_more_up.modulate.a = 1.0 if scroll > 0.5 else 0.0
	_more_down.modulate.a = 1.0 if scroll + view < total - 0.5 else 0.0


func _process(_delta: float) -> void:
	var blink := 0.5 + 0.5 * absf(sin(Time.get_ticks_msec() / 350.0))
	_more_up.self_modulate.a = blink
	_more_down.self_modulate.a = blink


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()  # Nothing under the screen reacts to keys.
	if not _accept_input or _done:
		return
	if event.is_action_pressed("move_up", true):
		cursor = wrapi(cursor - 1, 0, _rows.size())
		_update_cursor()
	elif event.is_action_pressed("move_down", true):
		cursor = wrapi(cursor + 1, 0, _rows.size())
		_update_cursor()
	elif event.is_action_pressed("interact") and not event.is_echo():
		# Loading: empty files can't be picked.
		if saving or not _rows[cursor].data.is_empty():
			_done = true
			closed.emit(cursor)
	elif event.is_action_pressed("cancel") and not event.is_echo():
		_done = true
		closed.emit(-1)

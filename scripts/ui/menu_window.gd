class_name MenuWindow
extends CanvasLayer
## A pop-up list window in the same style as the title menu, over a dimmed screen.
## Used for yes / no questions and the save / load slot list.
## Don't make one directly: use `await Game.menu(...)` or `await Game.choose(...)`.
##
## Up / Down moves the cursor, Z / Enter picks, X / Esc cancels.
## When there are more rows than `max_visible`, the list scrolls.

## The picked row index, or `cancel_index` when cancelled.
signal closed(index: int)

const TEXT_COLOR := Color("#efe6f5")
const DISABLED_COLOR := Color("#5f5668")
const HINT_COLOR := Color("#8f8299")
const BORDER := Color(0.85, 0.8, 0.9)
const ROW_HEIGHT := 38.0
const ROW_GAP := 2.0

## Text above the list (a question or a heading). Empty = none.
var title := ""
## Each row is {"text": String or Array of column Strings, "enabled": bool}.
## Disabled rows are grayed out and can't be picked.
var rows: Array = []
var cursor := 0
## What X / Esc returns. -1 = "cancelled".
var cancel_index := -1
var max_visible := 8
var min_width := 300.0

var _rows: Array[PanelContainer] = []
var _scroll: ScrollContainer
var _more_up: Label
var _more_down: Label
var _cursor_style: StyleBoxFlat
var _empty_style: StyleBoxEmpty
var _accept_input := false
var _done := false


func _ready() -> void:
	layer = 101  # Above the dialogue box
	process_mode = Node.PROCESS_MODE_ALWAYS

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = Game.theme
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.04, 0.07, 0.95)
	style.border_color = BORDER
	style.set_border_width_all(2)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	if title != "":
		var head := Game.make_label(title, 24, TEXT_COLOR)
		head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		head.custom_minimum_size.x = min_width
		box.add_child(head)

	_cursor_style = StyleBoxFlat.new()
	_cursor_style.bg_color = Color(1, 1, 1, 0.08)
	_cursor_style.border_color = BORDER
	_cursor_style.set_border_width_all(2)
	_cursor_style.set_content_margin_all(4)
	_cursor_style.content_margin_left = 12
	_cursor_style.content_margin_right = 12
	_empty_style = StyleBoxEmpty.new()
	_empty_style.set_content_margin_all(4)
	_empty_style.content_margin_left = 12
	_empty_style.content_margin_right = 12

	_more_up = Game.make_label("▲", 12, HINT_COLOR)
	box.add_child(_more_up)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	var shown := mini(rows.size(), max_visible)
	_scroll.custom_minimum_size = Vector2(min_width, shown * (ROW_HEIGHT + ROW_GAP) - ROW_GAP)
	box.add_child(_scroll)

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", int(ROW_GAP))
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(list)
	for row: Dictionary in rows:
		var item := _build_row(row)
		list.add_child(item)
		_rows.append(item)

	_more_down = Game.make_label("▼", 12, HINT_COLOR)
	box.add_child(_more_down)
	box.add_child(Game.make_label("Z / Enter = เลือก     X / Esc = ยกเลิก", 15, HINT_COLOR))

	# The scroll arrows only take up space when the list can scroll.
	_more_up.visible = rows.size() > max_visible
	_more_down.visible = _more_up.visible
	cursor = clampi(cursor, 0, maxi(rows.size() - 1, 0))
	_update_cursor()
	# Ignore the key press that opened this window.
	await get_tree().process_frame
	_accept_input = true


func _build_row(row: Dictionary) -> PanelContainer:
	var item := PanelContainer.new()
	item.custom_minimum_size.y = ROW_HEIGHT
	var color := TEXT_COLOR if row.get("enabled", true) else DISABLED_COLOR
	var text: Variant = row.get("text", "")
	if text is Array:
		# Columns: the first has a fixed width, the middle stretches, the last is right-aligned.
		var cols := HBoxContainer.new()
		cols.add_theme_constant_override("separation", 16)
		for i in text.size():
			var label := Game.make_label(str(text[i]), 22, color)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			if i == 0:
				label.custom_minimum_size.x = 90
			elif i == text.size() - 1 and i > 1:
				label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				label.add_theme_color_override("font_color", color.darkened(0.25))
				label.add_theme_font_size_override("font_size", 18)
			else:
				label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cols.add_child(label)
		item.add_child(cols)
	else:
		var label := Game.make_label(str(text), 22, color)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.add_child(label)
	return item


func _process(_delta: float) -> void:
	# The cursor box pulses softly, like the title menu.
	_cursor_style.border_color.a = 0.55 + 0.45 * absf(sin(Time.get_ticks_msec() / 450.0))


func _update_cursor() -> void:
	for i in _rows.size():
		_rows[i].add_theme_stylebox_override("panel", _cursor_style if i == cursor else _empty_style)
	# Scroll so the cursor row is on screen.
	var step := ROW_HEIGHT + ROW_GAP
	var view := _scroll.custom_minimum_size.y
	var top := cursor * step
	var scroll := float(_scroll.scroll_vertical)
	if top < scroll:
		scroll = top
	elif top + ROW_HEIGHT > scroll + view:
		scroll = top + ROW_HEIGHT - view
	_scroll.scroll_vertical = int(scroll)
	var hidden := rows.size() > max_visible
	_more_up.modulate.a = 1.0 if hidden and scroll > 0.0 else 0.0
	_more_down.modulate.a = 1.0 if hidden and scroll + view < rows.size() * step - ROW_GAP - 1.0 else 0.0


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()  # Nothing under the window reacts to keys.
	if not _accept_input or _done or rows.is_empty():
		return
	if event.is_action_pressed("move_up", true):
		cursor = wrapi(cursor - 1, 0, rows.size())
		_update_cursor()
	elif event.is_action_pressed("move_down", true):
		cursor = wrapi(cursor + 1, 0, rows.size())
		_update_cursor()
	elif event.is_action_pressed("interact") and not event.is_echo():
		if rows[cursor].get("enabled", true):
			_close(cursor)
	elif event.is_action_pressed("cancel") and not event.is_echo():
		_close(cancel_index)


func _close(index: int) -> void:
	_done = true
	closed.emit(index)

class_name DialogueBox
extends CanvasLayer
## RPG Maker style text box with a typewriter effect, plus a short "toast" line at the top.
## Lines written as "Name: text" show the name; lines without a name are narration.

signal _advanced

const CHAR_DELAY := 0.03
const PORTRAIT_DIR := "res://assets/characters/portraits/"
const PORTRAIT_SIZE := Vector2(120, 120)

## Speaker name (as written in the dialogue JSON) -> portrait.
## "file": put assets/characters/portraits/<file>.png (or .jpg / .webp) and it replaces the placeholder.
## "hair" / "dress": colors for the placeholder drawn while there is no PNG yet.
## Speakers not listed here (and narration) show no portrait.
const PORTRAITS := {
	"ตัวเอก": {"file": "heroine", "hair": Color("#2a1f1d"), "dress": Color("#7a5c8f")},
	"สาวผมทอง": {"file": "maria", "hair": Color("#c9a26a"), "dress": Color("#6d9bd8")},  # Luna before she says her name
	"ลูน่า": {"file": "maria", "hair": Color("#c9a26a"), "dress": Color("#6d9bd8")},  # Luna (called "maria" in the code)
	"โรส": {"file": "rose", "hair": Color("#6a1f24"), "dress": Color("#b8323f")},
}


## Shows a portrait PNG, or a simple drawn bust when there is no PNG.
class PortraitView extends Control:
	var texture: Texture2D
	var hair := Color.BLACK
	var dress := Color.GRAY
	var skin := Color("#f1d2b6")

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.06))
		if texture:
			draw_texture_rect(texture, Rect2(Vector2.ZERO, size), false)
		else:
			var s := size / 120.0
			draw_set_transform(Vector2.ZERO, 0.0, s)
			draw_rect(Rect2(32, 34, 56, 66), hair)  # Hair behind
			draw_colored_polygon(PackedVector2Array([
				Vector2(16, 120), Vector2(104, 120), Vector2(92, 94), Vector2(28, 94)]), dress)
			draw_rect(Rect2(54, 76, 12, 20), skin.darkened(0.08))  # Neck
			draw_circle(Vector2(60, 50), 29, hair)
			draw_circle(Vector2(60, 56), 24, skin)
			draw_rect(Rect2(34, 28, 52, 15), hair)  # Bangs
			draw_rect(Rect2(48, 58, 5, 7), Color(0.12, 0.1, 0.12))
			draw_rect(Rect2(67, 58, 5, 7), Color(0.12, 0.1, 0.12))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.85, 0.8, 0.9, 0.6), false, 2.0)

var ui_theme: Theme

var _panel: PanelContainer
var _portrait: PortraitView
var _name_label: Label
var _text: Label
var _arrow: Label
var _toast: Label
var _toast_tween: Tween
var _typing := false
var _waiting := false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = ui_theme
	add_child(root)

	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.04, 0.07, 0.92)
	style.border_color = Color(0.85, 0.8, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(18)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.anchor_left = 0.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	# Keep the box inside the side borders
	_panel.offset_left = ScreenFrame.WIDTH + 24
	_panel.offset_right = -ScreenFrame.WIDTH - 24
	_panel.offset_top = -190
	_panel.offset_bottom = -28
	_panel.visible = false
	root.add_child(_panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_panel.add_child(row)

	_portrait = PortraitView.new()
	_portrait.custom_minimum_size = PORTRAIT_SIZE
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_portrait)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(box)

	_name_label = Label.new()
	_name_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.55))
	box.add_child(_name_label)

	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_text)

	_arrow = Label.new()
	_arrow.text = "▼"
	_arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_arrow.add_theme_font_size_override("font_size", 14)
	box.add_child(_arrow)

	_toast = Label.new()
	_toast.anchor_left = 0.0
	_toast.anchor_right = 1.0
	_toast.offset_top = 24
	_toast.offset_bottom = 70
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_color_override("font_color", Color(1.0, 0.8, 0.8))
	_toast.add_theme_color_override("font_outline_color", Color.BLACK)
	_toast.add_theme_constant_override("outline_size", 8)
	_toast.modulate.a = 0.0
	root.add_child(_toast)


func _process(_delta: float) -> void:
	if _arrow.visible:
		_arrow.modulate.a = 0.4 + 0.6 * absf(sin(Time.get_ticks_msec() / 250.0))


func show_lines(lines: Array) -> void:
	_panel.visible = true
	for raw in lines:
		var line := str(raw)
		var speaker := ""
		var body := line
		var sep := line.find(": ")
		if sep > 0 and sep <= 24:
			speaker = line.substr(0, sep)
			body = line.substr(sep + 2)

		_name_label.text = speaker
		_name_label.visible = speaker != ""
		_set_portrait(speaker)
		_text.text = body
		var text_color := Color.WHITE if speaker != "" else Color(0.72, 0.72, 0.8)
		_text.add_theme_color_override("font_color", text_color)
		_text.visible_characters = 0
		_arrow.visible = false

		_typing = true
		var total := _text.get_total_character_count()
		while _typing and _text.visible_characters < total:
			_text.visible_characters += 1
			await get_tree().create_timer(CHAR_DELAY).timeout
		_typing = false
		_text.visible_characters = -1
		_arrow.visible = true

		_waiting = true
		await _advanced
		_waiting = false
	_panel.visible = false


func _set_portrait(speaker: String) -> void:
	if not PORTRAITS.has(speaker):
		_portrait.visible = false
		return
	var info: Dictionary = PORTRAITS[speaker]
	_portrait.texture = null
	for ext in [".png", ".jpg", ".jpeg", ".webp"]:
		var path: String = PORTRAIT_DIR + str(info["file"]) + ext
		if ResourceLoader.exists(path):
			_portrait.texture = load(path) as Texture2D
			break
	_portrait.hair = info["hair"]
	_portrait.dress = info["dress"]
	_portrait.visible = true
	_portrait.queue_redraw()


func toast(message: String, duration := 2.5) -> void:
	_toast.text = message
	if _toast_tween:
		_toast_tween.kill()
	_toast.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(duration)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.6)


func _unhandled_input(event: InputEvent) -> void:
	if not _panel.visible:
		return
	if event.is_action_pressed("interact") and not event.is_echo():
		get_viewport().set_input_as_handled()
		if _typing:
			_typing = false  # Show the whole line at once.
		elif _waiting:
			_advanced.emit()

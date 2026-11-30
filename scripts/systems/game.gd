extends Node
## Global game state. Autoloaded as "Game".
## Handles input setup, dialogue lines, screen fades, scene changes and the UI theme.

## Dialogue lives in one .json file per location (bedroom.json, flower_field.json, ...).
const DIALOGUE_DIR := "res://data/dialogue"

var flags: Dictionary = {}
var theme: Theme
var dialogue: DialogueBox
## Decorative side borders. Title and end screens hide them; levels show them.
var frame: ScreenFrame

var busy: bool:
	get:
		return _locks > 0

var _lines: Dictionary = {}
var _locks: int = 0
var _fade: ColorRect
var _cg_layer: CanvasLayer
var _cg: TextureRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().title = "THE LAST CANVAS · Demo"
	_setup_input()
	_load_lines()
	_build_theme()

	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	layer.add_child(_fade)

	# Full-screen CG pictures: below the fade (so fades cover them), below the dialogue box.
	_cg_layer = CanvasLayer.new()
	_cg_layer.layer = 89
	_cg_layer.visible = false
	add_child(_cg_layer)
	var cg_bg := ColorRect.new()
	cg_bg.color = Color.BLACK
	cg_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cg_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cg_layer.add_child(cg_bg)
	_cg = TextureRect.new()
	_cg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cg_layer.add_child(_cg)

	# Side borders: above the fade (they stay during black screens), below the dialogue box.
	var frame_layer := CanvasLayer.new()
	frame_layer.layer = 95
	add_child(frame_layer)
	frame = ScreenFrame.new()
	frame_layer.add_child(frame)

	dialogue = DialogueBox.new()
	dialogue.ui_theme = theme
	add_child(dialogue)


# --- Locking: while locked, the player can't move or interact. ---

func lock() -> void:
	_locks += 1


func unlock() -> void:
	_locks = maxi(_locks - 1, 0)


# --- Dialogue ---

func get_lines(key: String) -> Array:
	if not _lines.has(key):
		push_warning("Missing dialogue key: " + key)
		return ["(ไม่มีบทพูด: %s)" % key]
	return _lines[key]


## Shows every line under `key` (from any file in data/dialogue/) and waits until the player reads them all.
func say(key: String) -> void:
	await say_lines(get_lines(key))


func say_lines(lines: Array) -> void:
	lock()
	await dialogue.show_lines(lines)
	# Short pause so the key press that closed the box doesn't also trigger an interaction.
	await get_tree().create_timer(0.15).timeout
	unlock()


## Shows each line under `key` by itself in the middle of the screen, over the black fade.
## Each line fades in, waits for Z / Enter, then fades out.
func say_center(key: String) -> void:
	lock()
	var layer := CanvasLayer.new()
	layer.layer = 91  # Just above the fade
	add_child(layer)
	var label := make_label("", 26, Color("#efe6f5"))
	label.theme = theme
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layer.add_child(label)

	for line: Variant in get_lines(key):
		label.text = str(line)
		label.modulate.a = 0.0
		var show := create_tween()
		show.tween_property(label, "modulate:a", 1.0, 0.8)
		await show.finished
		while not Input.is_action_just_pressed("interact"):
			await get_tree().process_frame
		var hide := create_tween()
		hide.tween_property(label, "modulate:a", 0.0, 0.6)
		await hide.finished
		await get_tree().create_timer(0.3).timeout

	layer.queue_free()
	unlock()


## Fades to black, shows a full-screen CG picture, shows the lines under `key` over it,
## then fades back to the level.
func say_with_cg(cg_path: String, key: String) -> void:
	lock()
	await fade_out(0.5)
	show_cg(cg_path)
	await fade_in(0.5)
	await say(key)
	await fade_out(0.5)
	hide_cg()
	await fade_in(0.5)
	unlock()


## Shows a full-screen picture (under the dialogue box) right away. Use hide_cg() to remove it.
func show_cg(path: String) -> void:
	if ResourceLoader.exists(path):
		_cg.texture = load(path)
	else:
		push_warning("Missing CG: " + path)
		_cg.texture = null
	_cg_layer.visible = true


func hide_cg() -> void:
	_cg_layer.visible = false
	_cg.texture = null


func toast(message: String, duration := 2.5) -> void:
	dialogue.toast(message, duration)


# --- Sound effects ---

## Plays a sound once. If the file doesn't exist yet, plays a short placeholder click instead.
func play_sfx(path: String) -> void:
	var sfx := AudioStreamPlayer.new()
	sfx.stream = load(path) if ResourceLoader.exists(path) else _placeholder_click()
	add_child(sfx)
	sfx.finished.connect(sfx.queue_free)
	sfx.play()


## A double "clack" generated in code, used until real sound files exist.
func _placeholder_click() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.3)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	for i in count:
		var t := float(i) / rate
		var s := 0.0
		for start: float in [0.0, 0.12]:
			var dt := t - start
			if dt >= 0.0:
				s += exp(-dt * 60.0) * (rng.randf_range(-0.6, 0.6) + 0.5 * sin(TAU * 1800.0 * dt))
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 20000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav


# --- Fades and scene changes ---

func fade_out(duration := 0.6, color := Color.BLACK) -> void:
	_fade.color = color
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 1.0, duration)
	await tw.finished


func fade_in(duration := 0.6) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 0.0, duration)
	await tw.finished


func set_black(color := Color.BLACK) -> void:
	_fade.color = color
	_fade.modulate.a = 1.0


## Fades out, then switches scene. The new scene is responsible for calling fade_in().
func change_scene(path: String, duration := 0.6, color := Color.BLACK) -> void:
	lock()
	await fade_out(duration, color)
	_locks = 0
	get_tree().change_scene_to_file(path)


# --- UI helpers ---

func make_label(text: String, size: int, color := Color.WHITE) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


# --- Setup ---

func _setup_input() -> void:
	_add_action("move_up", [KEY_UP, KEY_W])
	_add_action("move_down", [KEY_DOWN, KEY_S])
	_add_action("move_left", [KEY_LEFT, KEY_A])
	_add_action("move_right", [KEY_RIGHT, KEY_D])
	_add_action("run", [KEY_SHIFT])
	_add_action("interact", [KEY_Z, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE])


func _add_action(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(action, ev)


## Loads every .json file in DIALOGUE_DIR (one file per location) into one list of keys.
## Keys starting with "_" (like "_readme") are notes, not dialogue.
func _load_lines() -> void:
	for file_name: String in DirAccess.get_files_at(DIALOGUE_DIR):
		if not file_name.ends_with(".json"):
			continue
		var path := DIALOGUE_DIR.path_join(file_name)
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not data is Dictionary:
			push_error("Dialogue JSON is invalid: " + path)
			continue
		for key: String in data:
			if key.begins_with("_"):
				continue
			if _lines.has(key):
				push_warning("Dialogue key \"%s\" is in more than one file (%s wins)" % [key, file_name])
			_lines[key] = data[key]


func _build_theme() -> void:
	theme = Theme.new()
	var font := SystemFont.new()
	# Windows ships Leelawadee UI and Tahoma, which both have Thai glyphs.
	font.font_names = PackedStringArray(["Leelawadee UI", "Tahoma", "Noto Sans Thai", "Sans-Serif"])
	theme.default_font = font
	theme.default_font_size = 22

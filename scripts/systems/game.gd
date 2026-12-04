extends Node
## Global game state. Autoloaded as "Game".
## Handles input setup, dialogue lines, screen fades, scene changes, pop-up menus,
## the pause menu, saving / loading, settings and the UI theme.

## Dialogue lives in one .json file per location (bedroom.json, flower_field.json, ...).
const DIALOGUE_DIR := "res://data/dialogue"
const TITLE_SCENE := "res://scenes/ui/title.tscn"
const GAME_OVER_SCENE := "res://scenes/ui/game_over.tscn"
const ITEMS_PATH := "res://data/items/items.json"
const SETTINGS_PATH := "user://settings.cfg"
const WINDOW_BORDER := Color(0.85, 0.8, 0.9)

var flags: Dictionary = {}
## Seconds played in this run. Counts while a level is on screen (the side borders are
## showing), not on the title or end screens. Saved with the game.
var play_time := 0.0
var theme: Theme
var dialogue: DialogueBox
## Decorative side borders. Title and end screens hide them; levels show them.
var frame: ScreenFrame

var busy: bool:
	get:
		return _locks > 0

var _lines: Dictionary = {}
var _items: Dictionary = {}  # Item descriptions, loaded the first time one is asked for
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
	load_settings()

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


func _process(delta: float) -> void:
	if frame.visible:
		play_time += delta


# --- Locking: while locked, the player can't move or interact. ---

func lock() -> void:
	_locks += 1


func unlock() -> void:
	_locks = maxi(_locks - 1, 0)


# --- Dialogue ---

func has_lines(key: String) -> bool:
	return _lines.has(key)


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
	get_tree().paused = false  # In case it was called from the pause menu
	get_tree().change_scene_to_file(path)


## Items she carries: names in flags["items"] (shown in the pause menu, saved with the game).
func has_item(item: String) -> bool:
	return item in flags.get("items", [])


## What the item is, from data/items/items.json (shown in the pause menu's item page).
func item_description(item: String) -> String:
	if _items.is_empty():
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(ITEMS_PATH))
		_items = data if data is Dictionary else {"_": []}
	var lines: Variant = _items.get(item, [])
	if lines is Array:
		return "\n".join(PackedStringArray(lines))
	return str(lines)


func give_item(item: String) -> void:
	var items: Array = flags.get("items", [])
	if not item in items:
		items.append(item)
	flags["items"] = items
	toast("ได้รับ: " + item, 2.5)


## She died. Shows the game over screen; "ลองอีกครั้ง" there goes back to `retry_scene`
## (with Game.flags as they are now, so set any entry flag before calling this).
func game_over(retry_scene: String, color := Color.BLACK) -> void:
	flags["retry_scene"] = retry_scene
	change_scene(GAME_OVER_SCENE, 1.0, color)


# --- Menus ---

## Shows a pop-up list (see MenuWindow) and waits for a pick.
## `rows`: [{"text": String or Array of columns, "enabled": bool}, ...].
## Returns the picked index, or `cancel_index` if the player pressed X / Esc.
func menu(title: String, rows: Array, cursor := 0, cancel_index := -1, width := 300.0) -> int:
	lock()
	var win := MenuWindow.new()
	win.title = title
	win.rows = rows
	win.cursor = cursor
	win.cancel_index = cancel_index
	win.min_width = width
	add_child(win)
	var index: int = await win.closed
	win.queue_free()
	# Short pause so the key press that closed the window doesn't also trigger an interaction.
	await get_tree().create_timer(0.15).timeout
	unlock()
	return index


## Asks a question with a few answers. Returns the answer's index.
## X / Esc picks `cancel_index` (-1 = can't tell it apart from a cancel).
func choose(question: String, options: Array, cancel_index := -1) -> int:
	var rows := []
	for option: Variant in options:
		rows.append({"text": str(option), "enabled": true})
	return await menu(question, rows, 0, cancel_index)


# --- Saving and loading ---

## Opens the full-screen file list (SaveScreen) and lets the player pick one of the
## SaveGame.MAX_SLOTS files. Returns the slot, or -1 if cancelled.
## Saving: every file can be picked (a used one gets overwritten). Loading: only used files.
func pick_save_slot(saving: bool) -> int:
	lock()
	var screen := SaveScreen.new()
	screen.saving = saving
	add_child(screen)
	var slot: int = await screen.closed
	screen.queue_free()
	await get_tree().create_timer(0.15).timeout
	unlock()
	return slot


## Seconds as "HH:MM:SS".
func format_time(seconds: float) -> String:
	var s := int(seconds)
	return "%02d:%02d:%02d" % [s / 3600, s / 60 % 60, s % 60]


## Asks "save?" and, if yes, lets the player pick a slot and saves there.
## Loading that slot later starts `scene`; `place` is the name shown in the slot list.
## Cancelling the slot list goes back to the question.
func offer_save(scene: String, place: String, question := "บันทึกเกมก่อนไปต่อไหม?") -> void:
	while await choose(question, ["บันทึก", "ไม่บันทึก"], 1) == 0:
		while true:
			var slot: int = await pick_save_slot(true)
			if slot < 0:
				break  # Back to the question
			if SaveGame.exists(slot):
				var ask := "มีข้อมูลใน File %02d แล้ว เขียนทับไหม?" % (slot + 1)
				if await choose(ask, ["เขียนทับ", "ไม่"], 1) != 0:
					continue  # Pick another slot
			if SaveGame.write(slot, scene, place):
				toast("บันทึกลง File %02d แล้ว" % (slot + 1))
			else:
				toast("บันทึกไม่สำเร็จ")
			return


## Loads a save: restores the flags and goes to its scene. Returns false if the save can't be used.
func load_game(slot: int) -> bool:
	var data := SaveGame.read(slot)
	var scene := str(data.get("scene", ""))
	if data.is_empty() or not ResourceLoader.exists(scene):
		toast("โหลด File %02d ไม่ได้" % (slot + 1))
		return false
	flags = data["flags"]
	play_time = float(data.get("play_time", 0.0))
	change_scene(scene, 1.0)
	return true


# --- Pause menu (Esc) ---

## Opens the pause menu (see PauseMenu) when Esc is pressed in a level and nothing else
## is going on. The level is paused while it's open.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu") and not event.is_echo() and frame.visible and not busy:
		get_viewport().set_input_as_handled()
		open_pause_menu()


func open_pause_menu() -> void:
	lock()
	get_tree().paused = true
	var menu_layer := PauseMenu.new()
	add_child(menu_layer)
	var to_title: bool = await menu_layer.closed
	menu_layer.queue_free()
	if to_title:
		# Stay paused while the screen fades; change_scene unpauses.
		change_scene(TITLE_SCENE, 1.0)
		return
	get_tree().paused = false
	# Short pause so the key press that closed it doesn't also trigger an interaction.
	await get_tree().create_timer(0.15).timeout
	unlock()


# --- Settings (saved to SETTINGS_PATH) ---

## Master volume, 0 - 100.
var volume := 100
var fullscreen := false


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		volume = clampi(int(cfg.get_value("audio", "volume", 100)), 0, 100)
		fullscreen = bool(cfg.get_value("display", "fullscreen", false))
	apply_settings()


func apply_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(volume / 100.0))
	AudioServer.set_bus_mute(0, volume == 0)
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	var current := DisplayServer.window_get_mode()
	var is_full := current == DisplayServer.WINDOW_MODE_FULLSCREEN or current == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if is_full != fullscreen:
		DisplayServer.window_set_mode(mode)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.save(SETTINGS_PATH)


# --- UI helpers ---

## A dark window with a double light border (save screen, pause menu).
func make_window() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.05, 0.09, 0.96)
	style.border_color = WINDOW_BORDER
	style.set_border_width_all(2)
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 6
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	# The inner line of the double border, in the margin just inside the outer one
	panel.draw.connect(func() -> void:
		panel.draw_rect(Rect2(Vector2(5, 5), panel.size - Vector2(10, 10)), Color(WINDOW_BORDER, 0.35), false, 1.0))
	return panel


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
	_add_action("cancel", [KEY_X, KEY_ESCAPE, KEY_BACKSPACE])
	_add_action("menu", [KEY_ESCAPE])  # Opens the pause menu in levels
	_add_action("struggle", [KEY_SPACE])  # Mashed to break free (the tub in the ruined house)
	_add_action("talk_party", [KEY_E])  # Talk to whoever is in her party (Follower), wherever they are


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

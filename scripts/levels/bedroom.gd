@tool
extends Node2D
## Bedroom (Arc 1, part 1). Placeholder art is drawn in _draw().
##
## Flow: intro -> open the window -> inspect all ITEMS -> the door unlocks -> open the door -> flower field.

# ============================================================
#  ROOM LAYOUT: edit the numbers here to resize or rearrange the room.
#  Units are pixels. (0, 0) is the top-left corner of the floor.
#  x grows to the right, y grows downward.
#  Rect2(x, y, width, height)
# ============================================================

const W := 352.0  # Floor width
const H := 224.0  # Floor depth (top to bottom)
const WALL := 64.0  # Height of the back wall
const ITEMS := ["bed", "desk", "phone", "trash", "shelf", "mirror"]
## Wake-up animation spots. If you move the bed, move these with it.
const BED_HEAD := Vector2(28, 56)  # Her head on the pillow (bed top + 16)
const BED_EXIT := Vector2(48, 84)  # Where she stands up beside the bed (bed top + 44)
const WAKE_SPOT := Vector2(80, 94)  # Where she lands after getting out of bed (bed top + 54)
const FIELD_SCENE := "res://scenes/flower_field/flower_field.tscn"
## Sound files. Until these exist, a placeholder click plays instead.
const UNLOCK_SFX := "res://assets/audio/door_unlock.wav"
const OPEN_SFX := "res://assets/audio/door_open.wav"

## Things hanging on (or standing against) the back wall.
## y is negative because the wall sits above the floor. Keep x + width <= W.
const WALL_ITEMS := {
	"mirror": Rect2(8, -58, 32, 58),
	"painting": Rect2(52, -54, 80, 42),
	"frame2": Rect2(144, -48, 28, 32),
	"window": Rect2(184, -54, 76, 44),
	"frame3": Rect2(266, -48, 28, 32),
	"door": Rect2(300, -60, 48, 60),
}
## Furniture on the floor. Each piece is solid, so leave gaps of 16px+ for her to walk through.
const FLOOR_ITEMS := {
	"bed": Rect2(0, 40, 56, 96),
	"phone": Rect2(0, 148, 28, 24),
	"desk": Rect2(128, 174, 96, 50),
	"trash": Rect2(234, 196, 18, 20),
	"shelf": Rect2(324, 40, 28, 110),
	"frame5": Rect2(196, 80, 30, 14),  # Easel (its canvas is drawn 22px above this box)
	"frame6": Rect2(268, 176, 30, 14),  # Easel
}

var _player: Player
var _window_open := false
var _door_tries := 0
var _checked: Dictionary = {}
var _door_unlocked := false
var _door_open := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return  # In the editor, only draw the room (see _draw). Nothing else runs.
	Game.frame.visible = true
	var mood := CanvasModulate.new()
	mood.color = Color(0.82, 0.8, 0.9)
	add_child(mood)

	_add_body(Rect2(-16, -WALL, W + 32, WALL))  # Back wall
	_add_body(Rect2(-16, 0, 16, H))              # Left
	_add_body(Rect2(W, 0, 16, H))                # Right
	_add_body(Rect2(-16, H, W + 32, 16))         # Front

	for id: String in WALL_ITEMS:
		var r: Rect2 = WALL_ITEMS[id]
		_add_interactable(id, Rect2(r.position.x, -12, r.size.x, 14))
	for id: String in FLOOR_ITEMS:
		var r: Rect2 = FLOOR_ITEMS[id]
		_add_body(r)
		_add_interactable(id, r.grow(6))

	_player = Player.new()
	_player.position = BED_HEAD
	_player.pose = Actor.Pose.LIE
	_player.eyes_closed = true
	add_child(_player)
	_player.set_camera_limits(Rect2(-16, -WALL - 8, W + 32, H + WALL + 24))

	_intro()


func _process(_delta: float) -> void:
	queue_redraw()  # Redraws the room (and keeps the editor preview up to date)


func _intro() -> void:
	Game.lock()
	_player.set_physics_process(false)  # She overlaps the bed until she gets up
	Game.set_black()
	await _wait(0.8)
	await Game.say_center("opening")
	await Game.fade_in(1.5)
	await _wake_up()
	await Game.say("intro_room")
	Game.toast("ลูกศร / WASD = เดิน    Shift = วิ่ง    Z / Enter = ตรวจสอบ", 6.0)
	Game.unlock()


## Opening animation: asleep in bed -> opens her eyes -> sits up -> gets out of bed.
func _wake_up() -> void:
	await _wait(1.2)
	# Blink awake
	for t: float in [0.15, 0.5, 0.12]:
		_player.eyes_closed = not _player.eyes_closed
		await _wait(t)
	_player.eyes_closed = false
	await Game.say("intro_dark")

	# Sit up, then look around
	_player.pose = Actor.Pose.SIT
	var sit := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	sit.tween_property(_player, "position", BED_HEAD + Vector2(0, 6), 0.4)
	await sit.finished
	await _wait(0.6)
	for dir: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN]:
		_player.facing = dir
		await _wait(0.5)

	# Swing out of bed and hop down onto the floor
	_player.pose = Actor.Pose.STAND
	_player.facing = Vector2.RIGHT
	_player.position = BED_EXIT
	await _wait(0.25)
	var from := _player.position
	_player.moving = true
	var hop := create_tween()
	hop.tween_method(func(t: float) -> void:
		_player.position = from.lerp(WAKE_SPOT, t) + Vector2(0, -sin(t * PI) * 8.0),
		0.0, 1.0, 0.4)
	await hop.finished
	_player.moving = false
	_player.facing = Vector2.DOWN
	_player.set_physics_process(true)
	await _wait(0.4)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _all_checked() -> bool:
	for id: String in ITEMS:
		if not _checked.has(id):
			return false
	return true


func _on_interacted(id: String) -> void:
	if id == "door":
		_door_tries += 1
		if _door_unlocked:
			await _open_door()
		elif _window_open:
			await Game.say("door_locked")
		elif _door_tries == 1:
			await Game.say("door_1")
		else:
			await Game.say("door_2")
	elif id == "window":
		if _window_open:
			await Game.say("window_again")
		else:
			_window_open = true
			await Game.say("window")
	elif not _window_open:
		await Game.say("not_now")
	elif id == "painting":
		await Game.say("painting_locked")
	elif id.begins_with("frame"):
		await Game.say("frame_empty")
	else:
		var first := not _checked.has(id)
		if id == "phone" and not first:
			await Game.say("phone_again")
		elif id == "mirror" and _all_checked():
			await Game.say("mirror_after")
		else:
			await Game.say(id)
		_checked[id] = true
		if first and _all_checked():
			await Game.say("all_checked")
			await _unlock_door()


## Everything has been checked: the door clicks open somewhere across the room.
func _unlock_door() -> void:
	Game.lock()
	await _wait(0.5)
	Game.play_sfx(UNLOCK_SFX)
	_door_unlocked = true
	await _wait(0.8)
	await Game.say("door_unlocked")
	Game.unlock()


## She opens the unlocked door and steps through into the next scene.
func _open_door() -> void:
	Game.lock()
	Game.play_sfx(OPEN_SFX)
	_door_open = true
	await Game.say("door_open")
	Game.change_scene(FIELD_SCENE, 1.5, Color.WHITE)


# --- Building helpers ---

func _add_body(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.position = rect.get_center()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	add_child(body)


func _add_interactable(id: String, rect: Rect2) -> void:
	var it := Interactable.new(id, rect)
	it.interacted.connect(_on_interacted)
	add_child(it)


# --- Placeholder art ---

func _draw() -> void:
	# Floor
	draw_rect(Rect2(0, 0, W, H), Color("#5a4636"))
	for y in range(0, int(H), 16):
		draw_line(Vector2(0, y), Vector2(W, y), Color("#4b3a2c"), 1.0)
	# Back wall with striped wallpaper
	draw_rect(Rect2(-16, -WALL, W + 32, WALL), Color("#6d5a7a"))
	for x in range(-16, int(W) + 16, 24):
		draw_rect(Rect2(x, -WALL, 12, WALL), Color("#665372"))
	draw_rect(Rect2(-16, -6, W + 32, 6), Color("#3e3046"))
	# Side and front walls
	draw_rect(Rect2(-16, 0, 16, H + 16), Color("#2b2230"))
	draw_rect(Rect2(W, 0, 16, H + 16), Color("#2b2230"))
	draw_rect(Rect2(-16, H, W + 32, 16), Color("#2b2230"))

	for id: String in WALL_ITEMS:
		_draw_item(id, WALL_ITEMS[id])
	for id: String in FLOOR_ITEMS:
		_draw_item(id, FLOOR_ITEMS[id])

	if Engine.is_editor_hint():
		_draw_editor_guides()


## Editor-only guides (never shown in the game): red outline = solid furniture,
## cyan box = her size (12x8 feet) at the wake-up spots, to judge walking gaps.
func _draw_editor_guides() -> void:
	for id: String in FLOOR_ITEMS:
		draw_rect(FLOOR_ITEMS[id], Color(1, 0.3, 0.3, 0.9), false, 1.0)
	for spot: Vector2 in [BED_HEAD, BED_EXIT, WAKE_SPOT]:
		draw_rect(Rect2(spot + Vector2(-6, -8), Vector2(12, 8)), Color(0.3, 1, 1, 0.9), false, 1.0)


func _draw_item(id: String, r: Rect2) -> void:
	match id:
		"mirror":
			draw_rect(r, Color("#7a5a3c"))
			draw_rect(r.grow(-3), Color("#a9bccb"))
			draw_line(r.position + Vector2(8, 8), r.position + Vector2(18, 26), Color(1, 1, 1, 0.5), 2.0)
		"painting":
			_draw_painting(r)
		"window":
			draw_rect(r, Color("#d9d2c4"))
			var glass := r.grow(-4)
			var curtain := Color("#a8506a")
			if _window_open:
				draw_rect(glass, Color.BLACK)
				draw_rect(Rect2(glass.position, Vector2(10, glass.size.y)), curtain)
				draw_rect(Rect2(glass.end.x - 10, glass.position.y, 10, glass.size.y), curtain)
			else:
				draw_rect(glass, curtain)
				var cx := glass.get_center().x
				draw_line(Vector2(cx, glass.position.y), Vector2(cx, glass.end.y), Color("#7d3a4f"), 2.0)
		"door":
			draw_rect(r, Color("#6b4a2e"))
			if _door_open:
				draw_rect(r.grow(-4), Color("#fff8e6"))  # Bright light beyond the doorway
				return
			draw_rect(r.grow(-4), Color("#80593a"))
			draw_circle(Vector2(r.end.x - 10, r.get_center().y + 6), 3.0, Color("#d8b860"))
			if _door_unlocked:
				# Light leaking out from under the door, gently pulsing
				var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 3.0)
				draw_rect(Rect2(r.position.x + 4, r.end.y - 3, r.size.x - 8, 3), Color(1.0, 0.95, 0.75, 0.5 + 0.4 * pulse))
		"frame2", "frame3":
			draw_rect(r, Color("#6e5d4c"))
			draw_rect(r.grow(-3), Color("#1e1a22"))
		"frame5", "frame6":
			# Blank canvas on an easel
			var wood := Color("#7a5a3c")
			var peak := Vector2(r.get_center().x, r.position.y - 22)
			draw_line(Vector2(r.position.x + 4, r.end.y), peak, wood, 2.0)
			draw_line(Vector2(r.end.x - 4, r.end.y), peak, wood, 2.0)
			var canvas := Rect2(r.position.x + 2, r.position.y - 20, r.size.x - 4, 22)
			draw_rect(canvas, Color("#e8e2d6"))
			draw_rect(canvas, Color("#6e5d4c"), false, 1.0)
		"bed":
			draw_rect(r, Color("#5a3d2b"))
			draw_rect(r.grow(-3), Color("#e6dfd2"))
			draw_rect(Rect2(r.position + Vector2(8, 6), Vector2(r.size.x - 16, 16)), Color.WHITE)
			draw_rect(Rect2(r.position.x + 3, r.position.y + 30, r.size.x - 6, r.size.y - 33), Color("#6c5a9c"))
		"phone":
			draw_rect(r, Color("#6b4a2e"))
			draw_rect(Rect2(r.position + Vector2(9, 5), Vector2(10, 14)), Color("#1a1a1f"))
			draw_rect(Rect2(r.position + Vector2(10, 7), Vector2(8, 9)), Color("#9fd3ff"))
		"desk":
			draw_rect(r, Color("#7a5a3c"))
			draw_rect(Rect2(r.position + Vector2(10, 8), Vector2(26, 18)), Color("#f0ebe0"))
			draw_rect(Rect2(r.position + Vector2(16, 12), Vector2(22, 16)), Color("#e4dccb"))
			var cup := Vector2(r.end.x - 16, r.position.y + 16)
			draw_circle(cup, 6.0, Color("#8f9aa6"))
			for i in 3:
				draw_line(cup, cup + Vector2(-4 + i * 4, -12), Color("#c9a27a"), 1.5)
			var paints := [Color("#e05a5a"), Color("#f2c94c"), Color("#5a9be0"), Color("#6cc07a")]
			for i in paints.size():
				draw_circle(r.position + Vector2(52 + i * 7, 34), 2.5, paints[i])
		"trash":
			draw_rect(r, Color("#6f7378"))
			draw_rect(Rect2(r.position, Vector2(r.size.x, 4)), Color("#585c61"))
			draw_circle(r.position + Vector2(6, 1), 4.0, Color("#eeeeee"))
			draw_circle(r.position + Vector2(13, 3), 3.5, Color("#dddddd"))
		"shelf":
			draw_rect(r, Color("#4d3524"))
			var books := [Color("#b04a4a"), Color("#4a6fb0"), Color("#d9b44a"), Color("#5a9a6a"), Color("#8a5ab0")]
			for i in int(r.size.y / 10.0) - 1:
				draw_rect(Rect2(r.position.x + 4, r.position.y + 5 + i * 10, r.size.x - 8, 7), books[i % books.size()])


func _draw_painting(r: Rect2) -> void:
	draw_rect(r, Color("#c9a24a"))
	var c := r.grow(-4)
	var horizon := c.size.y * 0.45
	draw_rect(Rect2(c.position, Vector2(c.size.x, horizon)), Color("#bfe3f5"))
	draw_rect(Rect2(c.position + Vector2(0, horizon), Vector2(c.size.x, c.size.y - horizon)), Color("#8cc97a"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var petals := [Color("#f4a6c0"), Color("#f7e07a"), Color.WHITE]
	for i in 18:
		var p := Vector2(rng.randf_range(c.position.x + 2, c.end.x - 2), rng.randf_range(c.position.y + horizon + 2, c.end.y - 2))
		draw_circle(p, 1.2, petals[i % petals.size()])
	_draw_tiny_girl(c.position + Vector2(c.size.x * 0.35, c.size.y * 0.85), Color("#6d9bd8"), Color("#c9a26a"), false)  # Maria
	_draw_tiny_girl(c.position + Vector2(c.size.x * 0.62, c.size.y * 0.82), Color("#b8323f"), Color("#6a1f24"), false)  # Rose


func _draw_tiny_girl(feet: Vector2, dress: Color, hair: Color, red_eyes: bool) -> void:
	draw_colored_polygon(PackedVector2Array([
		feet + Vector2(-3, 0), feet + Vector2(3, 0),
		feet + Vector2(1.5, -7), feet + Vector2(-1.5, -7),
	]), dress)
	draw_circle(feet + Vector2(0, -9.5), 2.6, hair)
	draw_circle(feet + Vector2(0, -9), 2.0, Color("#f1d2b6"))
	if red_eyes:
		draw_rect(Rect2(feet + Vector2(-1.5, -9.5), Vector2(1, 1)), Color.RED)
		draw_rect(Rect2(feet + Vector2(0.5, -9.5), Vector2(1, 1)), Color.RED)

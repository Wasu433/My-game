@tool
extends Node2D
## Bedroom (Arc 1, part 1). Placeholder art is drawn in _draw().
## The layout follows the bedroom concept art (bed top-left, mirror and window on the
## back wall, paint rack on the right, desk and easels along the bottom, door bottom-right).
##
## Flow: intro -> open the window -> inspect all ITEMS -> the door unlocks -> open the door -> flower field.

# ============================================================
#  ROOM LAYOUT: edit the numbers here to resize or rearrange the room.
#  Units are pixels. (0, 0) is the top-left corner of the floor.
#  x grows to the right, y grows downward.
#  Rect2(x, y, width, height)
# ============================================================

const W := 288.0  # Floor width
const H := 192.0  # Floor depth (top to bottom)
const WALL := 64.0  # Height of the back wall
const ITEMS := ["bed", "desk", "phone", "trash", "shelf", "mirror"]
## Wake-up animation spots. If you move the bed, move these with it.
const BED_HEAD := Vector2(30, 18)  # Her head on the pillow
const BED_EXIT := Vector2(64, 46)  # Where she stands up beside the bed (below the nightstand)
const WAKE_SPOT := Vector2(80, 58)  # Where she lands after getting out of bed
const FIELD_SCENE := "res://scenes/flower_field/flower_field.tscn"
## Full-screen picture shown while she looks out of the window.
const WINDOW_CG := "res://assets/artworks/window/Window.jpg"
## Sound files. Until these exist, a placeholder click plays instead.
const UNLOCK_SFX := "res://assets/audio/door_unlock.wav"
const OPEN_SFX := "res://assets/audio/door_open.wav"
const BREAK_SFX := "res://assets/audio/painting_break.wav"
const WINDOW_SLAM_SFX := "res://assets/audio/window_slam.wav"
## How far the painting drops when it falls off the wall (lands just past the baseboard).
const PAINTING_DROP := 20.0
## After the door unlocks, she must walk this many steps before the painting falls.
const STEPS_BEFORE_FALL := 3
const STEP_SIZE := 16.0  # One step = one 16px floor board
## Once the painting has fallen, walking into this area (the floor in front of the
## painting) slams the window shut.
const SLAM_ZONE := Rect2(200, 0, 64, 48)

## Things hanging on the back wall.
## y is negative because the wall sits above the floor. Keep x + width <= W.
## Every id starting with "frame" uses the "frame_empty" dialogue.
const WALL_ITEMS := {
	"frame_cat": Rect2(4, -54, 17, 24),
	"frame_cloud": Rect2(22, -36, 16, 20),
	"frame_sky": Rect2(38, -56, 18, 17),
	"frame_flower": Rect2(54, -34, 16, 22),
	"frame_doodle": Rect2(70, -55, 18, 27),
	"window": Rect2(152, -57, 62, 47),
	"painting": Rect2(220, -54, 65, 43),
}
## Furniture on the floor. Each piece is solid, so leave gaps of 16px+ for her to walk through.
## For tall things (mirror, easels, paint rack) this is only the footprint. The art reaches higher.
const FLOOR_ITEMS := {
	"bed": Rect2(4, 0, 52, 104),
	"phone": Rect2(56, 0, 30, 30),  # Nightstand with her phone
	"mirror": Rect2(90, 0, 32, 24),  # Standing mirror, leaning on the wall (drawn up to y = -50). Solid right up to the wall.
	"shelf": Rect2(264, 34, 24, 96),  # Paint rack
	"desk": Rect2(106, 148, 78, 44),
	"trash": Rect2(192, 166, 16, 20),
}
## The door: a small recess in the bottom-right corner of the right wall (away from the window).
## The recess itself is the way out. No door is drawn.
## This is the recess's floor. Its top edge is where its back wall stands.
const ALCOVE := Rect2(W, 152, 20, H - 152)
const ALCOVE_WALL := 32.0  # Height of the recess's back wall

const FLOOR_COLOR := Color("#8a6a52")
const FLOOR_LINE := Color("#6c513e")
const WALL_COLOR := Color("#857492")
const WALL_STRIPE := Color("#76668a")
const OUTSIDE := Color("#2e2733")
const WOOD_DARK := Color("#6b4a32")

## Editor only: red outlines for solid furniture and cyan boxes for the wake-up spots.
## Tick this in the Inspector to check walking gaps. It never shows in the game.
@export var show_guides := false

var _player: Player
var _window_open := false
var _door_tries := 0
var _checked: Dictionary = {}
var _door_unlocked := false
var _door_open := false
## The painting falling off the wall when the door unlocks.
var _painting_drop := 0.0
var _painting_tilt := 0.0
var _painting_broken := false
## Distance walked since the door unlocked (counts toward STEPS_BEFORE_FALL).
var _walked_since_unlock := 0.0
## The window slammed shut by itself after the painting fell.
var _window_slammed := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return  # In the editor, only draw the room (see _draw). Nothing else runs.
	Game.frame.visible = true
	var mood := CanvasModulate.new()
	mood.color = Color(0.82, 0.8, 0.9)
	add_child(mood)

	var aw := ALCOVE.size.x
	_add_body(Rect2(-16, -WALL, W + 32, WALL))             # Back wall
	_add_body(Rect2(-16, 0, 16, H))                         # Left
	_add_body(Rect2(W, 0, aw + 16, ALCOVE.position.y))      # Right (and the alcove's back wall)
	_add_body(Rect2(ALCOVE.end.x, ALCOVE.position.y, 16, ALCOVE.size.y))  # Alcove's right side
	_add_body(Rect2(-16, H, W + aw + 32, 16))               # Front

	for id: String in WALL_ITEMS:
		var r: Rect2 = WALL_ITEMS[id]
		_add_interactable(id, Rect2(r.position.x, -12, r.size.x, 14))
	# Covers the whole recess, so it works facing up inside it or facing right from the room
	_add_interactable("door", Rect2(W - 6, ALCOVE.position.y - 12, ALCOVE.size.x + 6, ALCOVE.size.y + 12))
	# Walk-in trigger: covers the recess floor, detects her body (actors layer)
	var walk_in := Area2D.new()
	walk_in.collision_layer = 0
	walk_in.collision_mask = 4
	walk_in.position = ALCOVE.get_center() + Vector2(4, 0)
	var walk_shape := CollisionShape2D.new()
	var walk_box := RectangleShape2D.new()
	walk_box.size = ALCOVE.size - Vector2(8, 0)
	walk_shape.shape = walk_box
	walk_in.add_child(walk_shape)
	walk_in.body_entered.connect(_on_body_entered_door)
	add_child(walk_in)
	for id: String in FLOOR_ITEMS:
		var r: Rect2 = FLOOR_ITEMS[id]
		_add_body(r)
		_add_interactable(id, r.grow(6))

	_player = Player.new()
	_player.position = BED_HEAD
	_player.pose = Actor.Pose.LIE
	_player.eyes_closed = true
	add_child(_player)
	_player.moved.connect(_on_player_moved)
	_player.set_camera_limits(Rect2(-16, -WALL - 8, W + ALCOVE.size.x + 32, H + WALL + 24))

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
		if _window_slammed:
			await Game.say("window_shut")
		elif _window_open:
			await Game.say_with_cg(WINDOW_CG, "window_again")
		else:
			_window_open = true
			await Game.say_with_cg(WINDOW_CG, "window")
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
## The painting falls later, once she has walked a few steps (see _on_player_moved).
func _unlock_door() -> void:
	Game.lock()
	await _wait(0.5)
	Game.play_sfx(UNLOCK_SFX)
	_door_unlocked = true
	await _wait(0.8)
	await Game.say("door_unlocked")
	_walked_since_unlock = 0.0
	Game.unlock()


## Counts her steps after the door unlocks (painting falls), then watches for her
## walking up to the fallen painting (window slams).
func _on_player_moved(dist: float) -> void:
	if Game.busy or not _door_unlocked or _door_open:
		return
	if not _painting_broken:
		_walked_since_unlock += dist
		if _walked_since_unlock >= STEPS_BEFORE_FALL * STEP_SIZE:
			_painting_falls()
	elif not _window_slammed and SLAM_ZONE.has_point(_player.position):
		_window_slams()


## Cutscene: the painting falls off the wall and she jumps.
func _painting_falls() -> void:
	Game.lock()
	_player.moving = false
	await _drop_painting()
	await _startle(WALL_ITEMS["painting"].get_center() + Vector2(0, PAINTING_DROP))
	await Game.say("painting_fall")
	Game.unlock()


## Cutscene: as she goes to look at the fallen painting, the window slams shut behind her.
func _window_slams() -> void:
	Game.lock()
	_player.moving = false
	_window_slammed = true
	Game.play_sfx(WINDOW_SLAM_SFX)
	_shake_camera(4.0, 0.35)
	await _startle(WALL_ITEMS["window"].get_center())
	await Game.say("window_slam")
	Game.unlock()


## Shakes the camera for a loud bang. Strength in pixels.
func _shake_camera(strength: float, duration: float) -> void:
	var cam := _player.camera
	var shake := create_tween()
	var hits := 6
	for i in hits:
		var fade := 1.0 - float(i) / hits
		var off := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * fade
		shake.tween_property(cam, "offset", off, duration / hits)
	shake.tween_property(cam, "offset", Vector2.ZERO, 0.05)


## She jumps with a "!" and turns toward `target`.
func _startle(target: Vector2) -> void:
	_player.facing = Actor.dir_to_facing(target - _player.position)
	_player.exclaim = true
	var start := _player.position
	var hop := create_tween()
	hop.tween_property(_player, "position", start + Vector2(0, -6), 0.08).set_ease(Tween.EASE_OUT)
	hop.tween_property(_player, "position", start, 0.12).set_ease(Tween.EASE_IN)
	await _wait(0.7)
	_player.exclaim = false


## The painting slips off its nail, falls to the floor and shatters.
func _drop_painting() -> void:
	var fall := create_tween().set_parallel()
	fall.tween_property(self, "_painting_drop", PAINTING_DROP, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(self, "_painting_tilt", 0.12, 0.35)
	await fall.finished
	_painting_broken = true
	Game.play_sfx(BREAK_SFX)


## She opens the unlocked door and steps through into the next scene (no dialogue).
func _open_door() -> void:
	if _door_open:
		return
	Game.lock()
	Game.play_sfx(OPEN_SFX)
	_door_open = true
	Game.change_scene(FIELD_SCENE, 1.5, Color.WHITE)




## Once the door is unlocked, walking into the recess goes straight through.
func _on_body_entered_door(body: Node2D) -> void:
	if body == _player and _door_unlocked and not Game.busy:
		_open_door()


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
	_draw_floor()
	_draw_wall()
	_draw_alcove()
	# Side and front walls (dark, seen from above)
	var aw := ALCOVE.size.x
	var alcove_top := ALCOVE.position.y - ALCOVE_WALL  # Top edge of the alcove's back wall
	draw_rect(Rect2(-16, 0, 16, H + 16), OUTSIDE)
	draw_rect(Rect2(W, 0, 16, alcove_top), OUTSIDE)  # Right wall, down to the alcove
	draw_rect(Rect2(W, alcove_top - 8, aw + 16, 8), OUTSIDE)  # Over the alcove
	draw_rect(Rect2(ALCOVE.end.x, alcove_top - 8, 16, ALCOVE_WALL + ALCOVE.size.y + 24), OUTSIDE)  # Alcove's right side
	draw_rect(Rect2(-16, H, W + aw + 32, 16), OUTSIDE)

	for id: String in WALL_ITEMS:
		_draw_item(id, WALL_ITEMS[id])
	_draw_folded_easel(Vector2(200, 146))  # Behind the bin, just decoration
	for id: String in FLOOR_ITEMS:
		_draw_item(id, FLOOR_ITEMS[id])

	if Engine.is_editor_hint() and show_guides:
		_draw_editor_guides()


## Wooden planks: long horizontal boards across the whole room.
## Pink light falls from the window while the curtains are shut.
func _draw_floor() -> void:
	draw_rect(Rect2(0, 0, W, H), FLOOR_COLOR)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var row := 0
	for y in range(0, int(H), 16):
		draw_line(Vector2(0, y), Vector2(W, y), FLOOR_LINE, 1.0)
		var x := fmod(row * 53.0, 96.0)
		while x < W:
			draw_line(Vector2(x, y), Vector2(x, y + 16), FLOOR_LINE, 1.0)
			x += 96.0
		# A few grain marks
		for i in 3:
			var g := Vector2(rng.randf_range(4, W - 20), y + rng.randf_range(4, 12))
			draw_line(g, g + Vector2(rng.randf_range(8, 18), 0), Color(FLOOR_LINE, 0.5), 1.0)
		row += 1
	if not _window_open or _window_slammed:
		var win: Rect2 = WALL_ITEMS["window"]
		draw_colored_polygon(PackedVector2Array([
			Vector2(win.position.x - 4, 0), Vector2(win.end.x + 4, 0),
			Vector2(win.end.x + 30, 70), Vector2(win.position.x - 30, 70),
		]), Color(1.0, 0.78, 0.85, 0.1))


## Lilac striped wallpaper with a cream baseboard.
func _draw_wall() -> void:
	draw_rect(Rect2(-16, -WALL, W + 32, WALL), WALL_COLOR)
	for x in range(-16, int(W) + 16, 16):
		draw_rect(Rect2(x, -WALL, minf(8.0, W + 16 - x), WALL), WALL_STRIPE)
	draw_rect(Rect2(-16, -6, W + 32, 6), Color("#e7d5cc"))
	draw_rect(Rect2(-16, -6, W + 32, 1), Color("#f6ebe4"))
	draw_rect(Rect2(0, 0, W, 2), Color(0, 0, 0, 0.18))  # Shadow under the baseboard


## Editor-only guides (never shown in the game): red outline = solid furniture,
## cyan box = her size (12x8 feet) at the wake-up spots, to judge walking gaps.
func _draw_editor_guides() -> void:
	for id: String in FLOOR_ITEMS:
		draw_rect(FLOOR_ITEMS[id], Color(1, 0.3, 0.3, 0.9), false, 1.0)
	for spot: Vector2 in [BED_HEAD, BED_EXIT, WAKE_SPOT]:
		draw_rect(Rect2(spot + Vector2(-6, -8), Vector2(12, 8)), Color(0.3, 1, 1, 0.9), false, 1.0)


func _draw_item(id: String, r: Rect2) -> void:
	match id:
		"frame_cat", "frame_cloud", "frame_sky", "frame_flower", "frame_doodle":
			_draw_small_frame(id, r)
		"mirror":
			var full := Rect2(r.position.x, -50, r.size.x, r.end.y + 50)
			draw_rect(Rect2(full.position + Vector2(2, 2), full.size), Color(0, 0, 0, 0.2))
			draw_rect(full, WOOD_DARK)
			var glass := full.grow(-3)
			draw_rect(glass, Color("#cdd3e2"))
			draw_rect(Rect2(glass.position, Vector2(glass.size.x, glass.size.y * 0.4)), Color("#dcdcea"))
			var shine := Color(1, 1, 1, 0.6)
			draw_line(glass.position + Vector2(4, 4), glass.position + Vector2(14, 26), shine, 2.0)
			draw_line(glass.position + Vector2(10, 4), glass.position + Vector2(18, 18), shine, 1.0)
			draw_line(glass.position + Vector2(20, 46), glass.position + Vector2(24, 40), shine, 1.0)
		"painting":
			if _painting_drop > 0.0:
				draw_circle(Vector2(r.get_center().x, r.position.y - 3), 1.5, Color("#3a3036"))  # The empty nail
			var center := r.get_center() + Vector2(0, _painting_drop)
			draw_set_transform(center, _painting_tilt)
			var local := Rect2(-r.size / 2.0, r.size)
			_draw_painting(local)
			if _painting_broken:
				_draw_cracks(local)
			draw_set_transform(Vector2.ZERO)
			if _painting_broken:
				_draw_shards(Vector2(center.x, r.end.y + _painting_drop))
		"window":
			draw_rect(r, Color("#f5e4dc"))
			var inner := r.grow(-4)
			var curtain := Color("#f4b3b8")
			var trim := Color("#e07a86")
			if _window_open and not _window_slammed:
				draw_rect(inner, Color.BLACK)
				draw_rect(Rect2(inner.position, Vector2(10, inner.size.y)), curtain)
				draw_rect(Rect2(inner.end.x - 10, inner.position.y, 10, inner.size.y), curtain)
			else:
				draw_rect(inner, trim)
				var half := inner.size.x / 2.0
				draw_rect(Rect2(inner.position + Vector2(2, 2), Vector2(half - 3, inner.size.y - 4)), curtain)
				draw_rect(Rect2(inner.position + Vector2(half + 1, 2), Vector2(half - 3, inner.size.y - 4)), curtain)
		"bed":
			draw_rect(Rect2(r.position + Vector2(2, 3), r.size), Color(0, 0, 0, 0.2))
			draw_rect(r, WOOD_DARK)
			var m := r.grow(-3)
			draw_rect(m, Color("#efe2dc"))  # Sheet
			draw_rect(Rect2(m.position + Vector2(8, 3), Vector2(m.size.x - 16, 13)), Color("#fbf5f0"))  # Pillow
			draw_rect(Rect2(m.position.x, m.position.y + 22, m.size.x, 8), Color("#e6d2cc"))  # Folded sheet
			draw_rect(Rect2(m.position.x, m.position.y + 29, m.size.x, m.size.y - 29), Color("#4d4870"))  # Blanket
			draw_colored_polygon(PackedVector2Array([  # Brown throw blanket
				m.position + Vector2(10, 58), m.position + Vector2(m.size.x, 56),
				m.position + Vector2(m.size.x, 82), m.position + Vector2(16, 88),
				m.position + Vector2(0, 84), m.position + Vector2(0, 70),
			]), Color("#7d6553"))
			for lx: float in [r.position.x + 3, r.end.x - 7]:
				draw_rect(Rect2(lx, r.end.y, 4, 3), Color("#3e2c22"))  # Legs
		"phone":
			draw_rect(Rect2(r.position + Vector2(2, 3), r.size), Color(0, 0, 0, 0.2))
			draw_rect(r, Color("#94684a"))  # Nightstand top
			draw_rect(Rect2(r.position.x, r.end.y - 10, r.size.x, 10), Color("#7a553b"))  # Front
			draw_rect(Rect2(r.position.x + 2, r.end.y - 2, 3, 3), Color("#3e2c22"))
			draw_rect(Rect2(r.end.x - 5, r.end.y - 2, 3, 3), Color("#3e2c22"))
			var dev := Rect2(r.position + Vector2(8, 2), Vector2(14, 17))
			draw_rect(dev, Color("#c9c5cf"))
			draw_rect(Rect2(dev.position + Vector2(2, 2), Vector2(10, 7)), Color("#6f8f86"))  # Screen
			draw_circle(dev.position + Vector2(4, 13), 1.6, Color("#5c5866"))
			draw_circle(dev.position + Vector2(10, 13), 1.2, Color("#c0505a"))
		"shelf":
			# Tall rack full of paint jars
			draw_rect(Rect2(r.position + Vector2(-2, 3), r.size), Color(0, 0, 0, 0.2))
			draw_rect(r, Color("#4a3a36"))
			draw_rect(r.grow(-2), Color("#33282a"))
			var jars := [
				Color("#3c3a4a"), Color("#4a4a58"), Color("#e8e6e2"), Color("#6c6a50"),
				Color("#b8683a"), Color("#e0782a"), Color("#e8b440"), Color("#a8d040"),
				Color("#c04030"), Color("#b040c0"), Color("#7a3ab0"), Color("#4a5058"),
				Color("#2e8a4a"), Color("#3a80d0"), Color("#6a8a4a"), Color("#b0b0b0"),
				Color("#8a2a24"), Color("#3a3434"), Color("#c8c8c8"), Color("#4a4a4a"),
			]
			for i in jars.size():
				var col: int = i % 2
				var rowi: int = floori(i / 2.0)
				var jar := Rect2(r.position.x + 3 + col * 10, r.position.y + 4 + rowi * 9, 8, 7)
				draw_rect(jar, jars[i])
				draw_rect(Rect2(jar.position, Vector2(jar.size.x, 2)), Color("#9a9aa4"))  # Lid
		"desk":
			draw_rect(Rect2(r.position + Vector2(2, 3), r.size), Color(0, 0, 0, 0.2))
			draw_rect(r, Color("#96714f"))
			draw_rect(Rect2(r.position.x, r.end.y - 3, r.size.x, 3), Color("#7a5a3e"))
			draw_rect(r, Color("#6e5038"), false, 1.0)
			# Stack of paper
			draw_rect(Rect2(r.position + Vector2(9, 9), Vector2(22, 15)), Color("#e6ddd2"))
			draw_rect(Rect2(r.position + Vector2(12, 12), Vector2(22, 15)), Color("#f4eee6"))
			# Brush cup
			var cup := r.position + Vector2(62, 12)
			for i in 3:
				draw_line(cup, cup + Vector2(-3 + i * 3, -9), Color("#4a4048"), 1.5)
			draw_circle(cup, 4.5, Color("#6c6680"))
			# Paint tubes
			var paints := [Color("#e05a5a"), Color("#f2b84c"), Color("#7a6ae0"), Color("#6cc07a"), Color("#d8f060"), Color("#f08aa0")]
			for i in paints.size():
				var tube := Rect2(r.position + Vector2(44 + i * 5, 30), Vector2(3, 9))
				draw_rect(tube, Color("#eeeae4"))
				draw_rect(Rect2(tube.position + Vector2(0, 3), Vector2(3, 3)), paints[i])
				if i < 4:
					draw_circle(tube.position + Vector2(1.5, -1), 2.0, paints[i])
		"trash":
			var top := r.position.y + 3
			draw_colored_polygon(PackedVector2Array([
				Vector2(r.position.x, top), Vector2(r.end.x, top),
				Vector2(r.end.x - 2, r.end.y), Vector2(r.position.x + 2, r.end.y),
			]), Color("#6f737c"))
			for i in 4:  # Mesh
				var x := r.position.x + 3 + i * 3.5
				draw_line(Vector2(x, top + 3), Vector2(x, r.end.y - 1), Color("#565a62"), 1.0)
			draw_rect(Rect2(r.position.x, top - 1, r.size.x, 3), Color("#8a8e96"))  # Rim
			draw_circle(Vector2(r.position.x + 6, top), 3.5, Color("#eeeeee"))
			draw_circle(Vector2(r.position.x + 11, top + 1), 3.0, Color("#dcdcdc"))


## The little framed drawings on the wall, each with its own doodle.
func _draw_small_frame(id: String, r: Rect2) -> void:
	var frame_color: Color = {
		"frame_cat": Color("#b9a8d2"), "frame_cloud": Color("#e2a464"),
		"frame_sky": Color("#e7a2d2"), "frame_flower": Color("#8fb6da"),
		"frame_doodle": Color("#a9c98e"),
	}[id]
	draw_line(Vector2(r.get_center().x, r.position.y - 4), r.position + Vector2(2, 0), Color("#3a3036"), 1.0)  # Hanging string
	draw_line(Vector2(r.get_center().x, r.position.y - 4), Vector2(r.end.x - 2, r.position.y), Color("#3a3036"), 1.0)
	draw_rect(r, frame_color)
	var paper := r.grow(-2)
	draw_rect(paper, Color("#f3ebe2"))
	var c := paper.get_center()
	match id:
		"frame_cat":
			var ink := Color("#9a7050")
			draw_arc(c + Vector2(0, 1), 4.0, 0, TAU, 12, ink, 1.0)
			draw_line(c + Vector2(-4, -1), c + Vector2(-3, -5), ink, 1.0)
			draw_line(c + Vector2(4, -1), c + Vector2(3, -5), ink, 1.0)
		"frame_cloud":
			draw_circle(c + Vector2(-2, 1), 2.6, Color("#8ab8f0"))
			draw_circle(c + Vector2(2, 0), 3.0, Color("#d8a0e0"))
		"frame_sky":
			draw_circle(c + Vector2(-2, 1), 2.4, Color("#6aa8e0"))
			draw_circle(c + Vector2(2, 0), 2.8, Color("#6aa8e0"))
		"frame_flower":
			draw_line(c + Vector2(0, 1), c + Vector2(0, 7), Color("#5a9a5a"), 1.0)
			draw_circle(c + Vector2(0, -2), 3.0, Color("#d86aa8"))
			draw_circle(c + Vector2(0, -2), 1.0, Color("#f2d060"))
		"frame_doodle":
			draw_arc(c, 4.0, 0.5, 5.8, 10, Color("#9a7050"), 1.0)
			draw_circle(c, 1.5, Color("#a89070"))


## A folded easel leaning against the wall area (decoration, not solid).
func _draw_folded_easel(at: Vector2) -> void:
	var wood := Color("#9a6a40")
	draw_line(at + Vector2(2, 30), at + Vector2(6, 0), wood, 2.0)
	draw_line(at + Vector2(10, 30), at + Vector2(7, 0), wood, 2.0)
	draw_line(at + Vector2(6, 30), at + Vector2(7, 4), Color("#7a5232"), 1.5)


## The door recess: its floor plus its own striped back wall, matching the main room.
## Once unlocked, a steady line of light shows at the bottom of its wall. Once open, it glows.
func _draw_alcove() -> void:
	draw_rect(ALCOVE, FLOOR_COLOR)
	for y in range(0, int(H), 16):
		if y > ALCOVE.position.y:
			draw_line(Vector2(ALCOVE.position.x, y), Vector2(ALCOVE.end.x, y), FLOOR_LINE, 1.0)
	var face := Rect2(ALCOVE.position.x, ALCOVE.position.y - ALCOVE_WALL, ALCOVE.size.x, ALCOVE_WALL)
	draw_rect(face, WALL_COLOR)
	for x in range(int(face.position.x), int(face.end.x), 16):
		draw_rect(Rect2(x, face.position.y, minf(8.0, face.end.x - x), face.size.y), WALL_STRIPE)
	draw_rect(Rect2(face.position.x, face.end.y - 6, face.size.x, 6), Color("#e7d5cc"))
	draw_rect(Rect2(face.position.x, face.end.y - 6, face.size.x, 1), Color("#f6ebe4"))
	# Shadow where the main room's right wall meets the recess
	draw_rect(Rect2(ALCOVE.position.x, ALCOVE.position.y, 4, ALCOVE.size.y), Color(0, 0, 0, 0.25))
	if _door_open:
		draw_rect(face, Color("#fff8e6"))  # Bright light where the wall was
		draw_rect(ALCOVE, Color(1.0, 0.97, 0.85, 0.35))
	elif _door_unlocked:
		draw_rect(Rect2(face.position.x, face.end.y - 3, face.size.x, 3), Color(1.0, 0.95, 0.75, 0.7))  # Steady light, no flicker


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


## Cracks spreading out from one impact point across the painting (r is the painting's rect).
func _draw_cracks(r: Rect2) -> void:
	var crack := Color("#2a2230")
	var hit := r.position + r.size * Vector2(0.4, 0.75)
	for end: Vector2 in [
		r.position + Vector2(4, 4), r.position + Vector2(r.size.x * 0.55, 3),
		Vector2(r.end.x - 4, r.position.y + 8), Vector2(r.end.x - 3, r.end.y - 6),
		Vector2(r.position.x + 3, r.end.y - 10),
	]:
		var mid := hit.lerp(end, 0.5) + Vector2(2, -2)
		draw_line(hit, mid, crack, 1.0)
		draw_line(mid, end, crack, 1.0)
	# The frame snapped in one corner
	draw_line(Vector2(r.end.x - 10, r.end.y), Vector2(r.end.x, r.end.y - 8), crack, 2.0)


## Bits of glass and frame scattered on the floor around where it landed.
func _draw_shards(at: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 9:
		var p := at + Vector2(rng.randf_range(-46, 46), rng.randf_range(-2, 12))
		var s := rng.randf_range(1.5, 3.0)
		var col := Color("#c9a24a") if i % 3 == 0 else Color(0.85, 0.9, 0.95, 0.85)
		draw_colored_polygon(PackedVector2Array([p, p + Vector2(s, -s * 0.6), p + Vector2(s * 0.4, s)]), col)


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

extends Node2D
## Flower field (Arc 1, part 2).
##
## The field is split into AREAS (one screen-group each). Running into the right edge of
## an area moves on to the next one, and Rose comes in from the left a moment later.
## Maria waits near the end of the last area.
##
## Flow: arrive (area 1) -> flowers wither under her feet -> Rose appears and chases ->
## run through the areas -> reach Maria and talk -> Maria stops Rose -> end of demo.
## If Rose catches her, the chase restarts at the start of the area she was caught in.
##
## Your own backgrounds: save a picture as assets/environments/flower_field/area_<n>.png
## (n = 1, 2, 3 ...). That area then shows the picture instead of the placeholder grass,
## and the area becomes the same size as the picture. See the README in that folder.

enum Stage { ARRIVE, WALK, CHASE, TRANSITION, ENDING }

## One entry per area, left to right. Add or remove entries to change how many areas there are.
## width / height are only used when the area has no background picture.
## bushes = how many placeholder bushes (obstacles). Areas with a picture get none.
const AREAS := [
	{"width": 1000.0, "height": 480.0, "bushes": 10},
	{"width": 1100.0, "height": 480.0, "bushes": 16},
	{"width": 900.0, "height": 480.0, "bushes": 10},
]
const BACKGROUND_PATH := "res://assets/environments/flower_field/area_%d.png"

const CHUNK := 200.0
const SPACING := 18.0
const WITHER_RADIUS := 20.0
const START_POS := Vector2(260, 240)  # Where she arrives in area 1
const ENTRY_X := 24.0                 # Where she appears after running into a new area
const RETRY_X := 200.0                # Where she restarts after being caught
const EXIT_MARGIN := 10.0             # How close to the right edge counts as "ran off the edge"
const MARIA_FROM_RIGHT := 180.0       # Maria's distance from the right edge of the last area
const SAFE_RADIUS := 110.0            # Flowers around Maria never die.
const FIELD_SCENE := "res://scenes/flower_field/flower_field.tscn"
const END_SCENE := "res://scenes/ui/end.tscn"
const CALM := Color(0.8, 0.82, 0.92)
const DANGER := Color(0.9, 0.58, 0.6)
const CAUGHT_RED := Color(0.35, 0.0, 0.03)


class FlowerChunk extends Node2D:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var alive := PackedByteArray()

	func _draw() -> void:
		for i in points.size():
			var p := points[i]
			if alive[i] == 1:
				draw_line(p, p + Vector2(0, 5), Color("#3f7a3a"), 1.0)
				draw_circle(p, 3.0, colors[i])
				draw_circle(p, 1.2, Color("#ffe9a8"))
			else:
				draw_line(p + Vector2(0, 2), p + Vector2(1, 5), Color("#4a3b2a"), 1.0)
				draw_circle(p + Vector2(1, 2), 2.0, Color("#5b4632"))


class Bushes extends Node2D:
	var spots := PackedVector2Array()

	func _draw() -> void:
		for p in spots:
			draw_circle(p + Vector2(-6, 2), 9.0, Color("#2c4a28"))
			draw_circle(p + Vector2(6, 2), 9.0, Color("#2c4a28"))
			draw_circle(p + Vector2(0, -4), 10.0, Color("#365a30"))


## The dark void around the area, plus placeholder grass when there is no background picture.
class Ground extends Node2D:
	var size := Vector2.ZERO
	var grass := true
	var pattern := 0
	var open_left := false
	var open_right := false

	func _draw() -> void:
		draw_rect(Rect2(-400, -400, size.x + 800, size.y + 800), Color("#0b0a0f"))
		if not grass:
			return
		draw_rect(Rect2(Vector2.ZERO, size), Color("#5f8a4e"))
		var rng := RandomNumberGenerator.new()
		rng.seed = 11 + pattern
		for i in int(size.x * size.y / 1400.0):
			var p := Vector2(rng.randf() * size.x, rng.randf() * size.y)
			draw_line(p, p + Vector2(1, -4), Color("#527a42"), 1.0)
		# Darker edges so the field fades into nothing. Edges that lead to another area stay bright.
		for i in 6:
			var shade := Color(0, 0, 0, 0.5 - i * 0.08)
			draw_rect(Rect2(0, i * 6, size.x, 6), shade)
			draw_rect(Rect2(0, size.y - 6 - i * 6, size.x, 6), shade)
			if not open_left:
				draw_rect(Rect2(i * 6, 0, 6, size.y), shade)
			if not open_right:
				draw_rect(Rect2(size.x - 6 - i * 6, 0, 6, size.y), shade)


var _stage := Stage.ARRIVE
var _area_index := 0
var _area: Node2D       # Holds everything that belongs to the current area; rebuilt on every area change.
var _size := Vector2.ZERO
var _chunks: Array[FlowerChunk] = []
var _player: Player
var _rose: Npc
var _maria: Npc         # Only exists in the last area.
var _maria_pos := Vector2.ZERO
var _mood: CanvasModulate
var _chase_timer: Timer
var _chase_index := 0
var _walked := 0.0
var _hint_shown := false
var _rose_spawn_id := 0  # Cancels a pending Rose entrance when something newer happens.


func _ready() -> void:
	Game.frame.visible = true
	y_sort_enabled = true
	_mood = CanvasModulate.new()
	_mood.color = CALM
	add_child(_mood)

	_rose = Npc.new()
	_rose.dress_color = Color("#b8323f")
	_rose.hair_color = Color("#6a1f24")
	_rose.visible = false
	_rose.caught_target.connect(_on_caught)
	add_child(_rose)

	_player = Player.new()
	_player.facing = Vector2.RIGHT
	_player.moved.connect(_on_player_moved)
	add_child(_player)

	_chase_timer = Timer.new()
	_chase_timer.wait_time = 4.5
	_chase_timer.timeout.connect(_on_chase_line)
	add_child(_chase_timer)

	if Game.flags.get("chase_checkpoint", false):
		var index: int = clampi(Game.flags.get("chase_area", 0), 0, AREAS.size() - 1)
		_enter_area(index, func() -> Vector2: return Vector2(RETRY_X, _size.y / 2.0))
		_retry()
	else:
		_enter_area(0, func() -> Vector2: return START_POS)
		_arrive()


func _physics_process(_delta: float) -> void:
	if _stage != Stage.CHASE:
		return
	if _maria and not _hint_shown and _player.position.distance_to(_maria_pos) < 120.0:
		_hint_shown = true
		Game.toast("กด Z เพื่อคุยกับมาเรีย", 3.0)
	if not _is_last_area() and _player.position.x > _size.x - EXIT_MARGIN:
		_next_area()


# --- Story beats ---

func _arrive() -> void:
	Game.lock()
	Game.set_black(Color.WHITE)
	await get_tree().create_timer(0.3).timeout
	await Game.fade_in(1.5)
	await Game.say("field_arrive")
	Game.unlock()
	_stage = Stage.WALK


func _on_player_moved(dist: float) -> void:
	_wither(_player.position)
	if _stage == Stage.WALK:
		_walked += dist
		if _walked > 40.0:
			_stage = Stage.ARRIVE  # Block re-entry while the cutscene runs.
			_rose_appears()


func _rose_appears() -> void:
	Game.lock()
	await Game.say("field_wither")
	await get_tree().create_timer(0.5).timeout
	_rose.position = Vector2(maxf(_player.position.x - 240.0, 30.0), _player.position.y)
	_rose.facing = Vector2.RIGHT
	_rose.modulate.a = 0.0
	_rose.visible = true
	_player.facing = Vector2.LEFT
	var tw := create_tween()
	tw.tween_property(_rose, "modulate:a", 1.0, 1.2)
	await tw.finished
	await Game.say("rose_appear")
	Game.flags["chase_checkpoint"] = true
	Game.unlock()
	_start_chase()
	Game.toast("Shift = วิ่ง    วิ่งไปทางขวา!", 2.5)


func _retry() -> void:
	Game.lock()
	await Game.fade_in(0.8)
	Game.toast("หนี!", 1.5)
	Game.unlock()
	_start_chase()
	_spawn_rose_later(1.0)


func _start_chase() -> void:
	_stage = Stage.CHASE
	Game.flags["chase_area"] = _area_index
	_rose.eye_color = Color(0.9, 0.05, 0.1)
	if _rose.visible:
		_rose.chase_target = _player
	create_tween().tween_property(_mood, "color", DANGER, 1.0)
	_chase_timer.start()


func _on_chase_line() -> void:
	var lines := Game.get_lines("chase")
	Game.toast(str(lines[_chase_index % lines.size()]), 2.5)
	_chase_index += 1


func _on_caught() -> void:
	if _stage != Stage.CHASE:
		return
	_stage = Stage.ENDING
	_chase_timer.stop()
	Game.lock()
	await Game.fade_out(0.5, CAUGHT_RED)
	await Game.say("caught")
	Game.change_scene(FIELD_SCENE, 0.1, CAUGHT_RED)


func _on_maria(_id: String) -> void:
	if _stage != Stage.CHASE:
		return
	_stage = Stage.ENDING
	_rose_spawn_id += 1  # Cancel a Rose entrance that hasn't happened yet.
	_chase_timer.stop()
	_rose.stop_chase()
	Game.lock()

	_maria.facing = Actor.dir_to_facing(_player.position - _maria.position)
	await Game.say("maria_1")

	# Rose catches up and stops behind the heroine.
	var rose_spot := _player.position + Vector2(-110, 0)
	if not _rose.visible or _rose.position.distance_to(rose_spot) > 300.0:
		_rose.position = rose_spot + Vector2(-260, 0)
	_rose.modulate.a = 1.0
	_rose.visible = true
	_player.facing = Vector2.LEFT
	await _rose.walk_to(rose_spot, 160.0)
	_rose.facing = Vector2.RIGHT

	# Maria walks past the heroine and stands in front of Rose.
	await _maria.walk_to(_player.position + Vector2(-50, 0), 70.0)
	_maria.facing = Vector2.LEFT
	await Game.say("maria_2")

	# Rose calms down and fades away.
	_rose.eye_color = Color(0.12, 0.1, 0.12)
	create_tween().tween_property(_mood, "color", CALM, 1.5)
	var tw := create_tween()
	tw.tween_property(_rose, "modulate:a", 0.0, 1.5)
	await tw.finished

	_maria.facing = Vector2.RIGHT
	await get_tree().create_timer(0.4).timeout
	await Game.say("maria_3")

	Game.flags.erase("chase_checkpoint")
	Game.flags.erase("chase_area")
	Game.change_scene(END_SCENE, 2.0)


# --- Areas ---

func _is_last_area() -> bool:
	return _area_index == AREAS.size() - 1


## She ran off the right edge: quick fade, build the next area, and Rose follows a bit later.
## The further behind Rose was, the longer she takes to come in.
func _next_area() -> void:
	_stage = Stage.TRANSITION
	var gap := _rose.position.distance_to(_player.position) if _rose.visible else 300.0
	_rose_spawn_id += 1
	_rose.stop_chase()
	_rose.visible = false
	Game.lock()
	await Game.fade_out(0.25)
	var y := _player.position.y
	_enter_area(_area_index + 1, func() -> Vector2: return Vector2(ENTRY_X, clampf(y, 20.0, _size.y - 20.0)))
	Game.flags["chase_area"] = _area_index
	await Game.fade_in(0.25)
	Game.unlock()
	_stage = Stage.CHASE
	_spawn_rose_later(clampf(gap / _rose.chase_speed, 0.8, 2.5))


## Rose walks in from the left edge after `delay` seconds and starts chasing again.
func _spawn_rose_later(delay: float) -> void:
	_rose_spawn_id += 1
	var id := _rose_spawn_id
	await get_tree().create_timer(delay).timeout
	if id != _rose_spawn_id or _stage != Stage.CHASE:
		return
	_rose.position = Vector2(10, clampf(_player.position.y, 20.0, _size.y - 20.0))
	_rose.facing = Vector2.RIGHT
	_rose.modulate.a = 1.0
	_rose.visible = true
	_rose.chase_target = _player


## Throws away the current area and builds area `index`.
## `player_pos` is called after the area is built, so it can use the new area's _size.
func _enter_area(index: int, player_pos: Callable) -> void:
	if _area:
		_area.queue_free()
	_area_index = index
	_chunks.clear()
	_maria = null
	_hint_shown = false

	_area = Node2D.new()
	_area.y_sort_enabled = true
	add_child(_area)

	var data: Dictionary = AREAS[index]
	var ground := Ground.new()
	ground.z_index = -2
	ground.pattern = index
	ground.open_left = index > 0
	ground.open_right = not _is_last_area()
	var picture_path := BACKGROUND_PATH % (index + 1)
	var has_picture := ResourceLoader.exists(picture_path)
	if has_picture:
		var picture := Sprite2D.new()
		picture.texture = load(picture_path)
		picture.centered = false
		picture.z_index = -1
		_area.add_child(picture)
		_size = picture.texture.get_size()
		ground.grass = false
	else:
		_size = Vector2(data.width, data.height)
	ground.size = _size
	_area.add_child(ground)

	_maria_pos = Vector2(_size.x - MARIA_FROM_RIGHT, _size.y / 2.0)
	_build_flowers(index)
	if not has_picture:
		_build_bushes(index, data.bushes)
	_add_body(Rect2(-16, -16, _size.x + 32, 16))
	_add_body(Rect2(-16, _size.y, _size.x + 32, 16))
	_add_body(Rect2(-16, 0, 16, _size.y))
	_add_body(Rect2(_size.x, 0, 16, _size.y))

	if _is_last_area():
		_maria = Npc.new()
		_maria.dress_color = Color("#6d9bd8")
		_maria.hair_color = Color("#c9a26a")
		_maria.position = _maria_pos
		_maria.facing = Vector2.LEFT
		_area.add_child(_maria)
		var talk := Interactable.new("maria", Rect2(-14, -30, 28, 34))
		talk.interacted.connect(_on_maria)
		_maria.add_child(talk)

	_player.position = player_pos.call()
	_player.facing = Vector2.RIGHT
	_player.set_camera_limits(Rect2(Vector2.ZERO, _size))


# --- Flowers ---

func _wither(pos: Vector2) -> void:
	var first := maxi(int((pos.x - WITHER_RADIUS) / CHUNK), 0)
	var last := mini(int((pos.x + WITHER_RADIUS) / CHUNK), _chunks.size() - 1)
	for c in range(first, last + 1):
		var chunk := _chunks[c]
		var changed := false
		for i in chunk.points.size():
			var p := chunk.points[i]
			if chunk.alive[i] == 0 or p.distance_to(pos) >= WITHER_RADIUS:
				continue
			if _maria and p.distance_to(_maria_pos) <= SAFE_RADIUS:
				continue
			chunk.alive[i] = 0
			changed = true
		if changed:
			chunk.queue_redraw()


func _build_flowers(index: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + index
	var palette: Array[Color] = [Color("#f4a6c0"), Color("#f7e07a"), Color("#ffffff"), Color("#c9a7f2"), Color("#f59a8a")]
	for c in int(ceil(_size.x / CHUNK)):
		var chunk := FlowerChunk.new()
		var y := 8.0
		while y < _size.y - 4.0:
			var x := c * CHUNK + 6.0
			while x < minf((c + 1) * CHUNK, _size.x):
				chunk.points.append(Vector2(x + rng.randf_range(-5, 5), y + rng.randf_range(-5, 5)))
				chunk.colors.append(palette[rng.randi() % palette.size()])
				chunk.alive.append(1)
				x += SPACING
			y += SPACING
		_area.add_child(chunk)
		_chunks.append(chunk)


func _build_bushes(index: int, count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21 + index
	var bushes := Bushes.new()
	var min_x := START_POS.x + 260.0 if index == 0 else RETRY_X + 60.0  # Keep the entrance clear
	for i in count:
		var p := Vector2(rng.randf_range(min_x, _size.x - 160.0), rng.randf_range(30, _size.y - 30))
		if _is_last_area() and p.distance_to(_maria_pos) < 180.0:
			continue
		bushes.spots.append(p)
		var body := StaticBody2D.new()
		body.position = p
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 11.0
		shape.shape = circle
		body.add_child(shape)
		_area.add_child(body)
	_area.add_child(bushes)


func _add_body(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	_area.add_child(body)

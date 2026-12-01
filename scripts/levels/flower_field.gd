extends Node2D
## Flower field (Arc 1, part 2).
##
## The field is split into AREAS (one screen-group each). Running into the right edge of an
## area moves on to the next one. Maria stands near the end of the last area.
##
## Flow:
##   arrive -> she walks STEPS_BEFORE_ROSE steps (the flowers don't mind her) ->
##   CG: the camera goes to Rose, who walks in while the flowers wither behind her ->
##   chase through the areas (flowers wither wherever Rose runs) ->
##   in the last area she sees Maria and runs to her by herself (cutscene):
##   "ช่วยด้วย!!" / "เอ๊ะ?" / Maria turns / Rose: "ไม่ใช่ตอนนี้..." and Rose vanishes ->
##   explore. Talking to Maria afterwards: she says she'll take her home and joins
##   (Game.flags["maria_follows"]); from then on she walks behind the heroine (Follower)
##   and the right edge of the last area leads to the flower garden.
## If Rose catches her, the chase restarts at the start of the area she was caught in.
##
## Look: pixel art like the other maps. The ground (grass, dirt path, plateaus, pine, bushes)
## is one picture per area (assets/environments/flower_field/area_<n>.png), drawn by
## source/FieldBuild.cs. That script also prints AREAS below. The blue nemophila flowers are
## drawn here (FlowerChunk) so they can sway in the wind and wither.

enum Stage { ARRIVE, WALK, CG, CHASE, TRANSITION, MEET, EXPLORE, ENDING }

## Made by FieldBuild.cs. All in game pixels. One entry per area, left to right.
## size: area size (the picture is drawn at 1 / ART_SCALE).
## path: the dirt path = [height (0 = top edge, 1 = bottom edge), wave size, wave length, wave offset].
## plateaus: raised grass tops; the cliff face hangs CLIFF_H below each one.
## bushes: solid shrubs (radius BUSH_R).
const AREAS := [
	{"size": Vector2(1002, 480), "path": [0.78, 22, 0.006, 0],
		"plateaus": [Rect2(690, 50, 260, 95)],
		"bushes": [Vector2(522, 122), Vector2(696, 253), Vector2(838, 383), Vector2(657, 389)]},
	{"size": Vector2(900, 480), "path": [0.84, 16, 0.008, 3],
		"plateaus": [Rect2(260, 50, 190, 80)],
		"bushes": [Vector2(307, 203), Vector2(427, 219), Vector2(484, 318), Vector2(261, 442)]},
]
const BACKGROUND_PATH := "res://assets/environments/flower_field/area_%d.png"
const ART_SCALE := 2.0
const U := 1.5                        # One "art pixel" in game pixels (3 picture pixels / ART_SCALE)

const CLIFF_H := 34.0                 # Height of a plateau's cliff face
const PATH_W := 22.0                  # Width of the dirt path
const BUSH_R := 11.0
const BUTTERFLIES := 5                # Per area
const CHUNK := 80.0
const FLOWER_SPACING := 18.0          # Bigger = fewer flowers
const FLOWER_PATCHES := -0.05         # -1..1: higher = more bare grass between patches of flowers
const WITHER_RADIUS := 24.0           # Flowers this close to Rose wither
const WIND_TICK := 0.1                # Seconds between flower animation frames
const STEP_SIZE := 16.0
const STEPS_BEFORE_ROSE := 8          # Steps she can walk before Rose comes
const ROSE_CG_SPEED := 55.0           # How fast Rose walks in during the CG (slow = scarier)
const START_POS := Vector2(260, 240)  # Where she arrives in area 1
const ENTRY_X := 24.0                 # Where she appears after running into a new area
const RETRY_X := 200.0                # Where she restarts after being caught
const EXIT_MARGIN := 10.0             # How close to the edge counts as "ran off the edge"
const MARIA_FROM_RIGHT := 180.0       # Maria's distance from the right edge of the last area
const MEET_DISTANCE := 150.0          # During the chase, getting this close to Maria starts the cutscene
const SAFE_RADIUS := 110.0            # Flowers around Maria never die.
const FIELD_SCENE := "res://scenes/flower_field/flower_field.tscn"
## After talking to Maria, the right edge of the last area leads here.
const GARDEN_SCENE := "res://scenes/flower_garden/flower_garden.tscn"
const CALM := Color(0.92, 0.94, 1.0)
const DANGER := Color(0.9, 0.58, 0.6)
const CAUGHT_RED := Color(0.35, 0.0, 0.03)
const ROSE_EYES := Color(0.9, 0.05, 0.1)


## Pixel-art nemophila flowers. They sway in a wind wave and wither in steps
## (fade -> droop -> dead) when Rose passes. Each flower sits on the art-pixel grid.
class FlowerChunk extends Node2D:
	const LEAF_DARK := Color("#2f5a3e")
	const LEAF := Color("#3d6e37")
	const CENTER := Color("#eef4ff")
	const FADED := Color("#8a86a8")
	const WILT := Color("#8f7d6a")
	const DEAD := Color("#6b5640")
	const DEAD_DARK := Color("#4a3b2a")
	var rect := Rect2()
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var phases := PackedFloat32Array()
	var dead_at := PackedFloat32Array()  # -1 = alive, otherwise the time it starts to wither
	var immortal := PackedByteArray()    # 1 = on a plateau, never withers
	var now := 0.0

	func _draw() -> void:
		for i in points.size():
			var p := points[i]
			var age: float = now - dead_at[i] if dead_at[i] >= 0.0 else -1.0
			if age < 0.0:
				# Alive: the head sways one art pixel left or right with the wind.
				var w := sin(now * 1.6 - p.x * 0.02 + phases[i])
				var sway := 1.0 if w > 0.55 else (-1.0 if w < -0.8 else 0.0)
				_flower(p, sway, colors[i])
			elif age < 0.4:
				_flower(p, 0.0, colors[i].lerp(FADED, age / 0.4))
			elif age < 0.9:
				# Drooping: the head bends down to the right and goes brown.
				_px(p, 0, 2, LEAF.lerp(DEAD_DARK, 0.5))
				_px(p, -1, 2, LEAF_DARK.lerp(DEAD, 0.5))
				_px(p, 0, 1, WILT)
				_px(p, 1, 1, WILT.darkened(0.2))
				_px(p, 1, 0, WILT)
				_px(p, 2, 1, WILT)
			else:
				_px(p, 0, 2, DEAD_DARK)
				_px(p, -1, 2, DEAD)
				_px(p, 1, 2, DEAD_DARK)
				_px(p, 1, 1, DEAD)

	func _flower(p: Vector2, sway: float, c: Color) -> void:
		_px(p, 0, 2, LEAF)
		_px(p, -1, 2, LEAF_DARK)
		_px(p, 1, 1, LEAF)
		_px(p, sway, -1, c.lightened(0.3))
		_px(p, sway - 1, 0, c)
		_px(p, sway + 1, 0, c)
		_px(p, sway, 1, c.darkened(0.15))
		_px(p, sway, 0, CENTER)

	## One art pixel at (cx, cy) cells from p.
	func _px(p: Vector2, cx: float, cy: float, c: Color) -> void:
		draw_rect(Rect2(p.x + cx * U, p.y + cy * U, U, U), c)


## The dark nothing around the area.
class Darkness extends Node2D:
	var size := Vector2.ZERO

	func _draw() -> void:
		draw_rect(Rect2(-400, -400, size.x + 800, size.y + 800), Color("#0b0a0f"))


## A small pixel butterfly that flutters around a home point.
class Butterfly extends Node2D:
	var home := Vector2.ZERO
	var color := Color("#d9925a")
	var _t := 0.0

	func _ready() -> void:
		_t = randf() * 100.0
		z_index = 2

	func _process(delta: float) -> void:
		_t += delta
		var p := home + Vector2(sin(_t * 0.6) * 50.0 + sin(_t * 1.7) * 10.0, sin(_t * 0.9) * 18.0 + cos(_t * 2.3) * 6.0)
		position = (p / U).floor() * U
		queue_redraw()

	func _draw() -> void:
		var open := sin(_t * 14.0) > 0.0
		draw_rect(Rect2(0, -U, U, U * 3), Color("#3a2a1e"))
		if open:
			draw_rect(Rect2(-U * 2, -U * 2, U * 2, U * 2), color)
			draw_rect(Rect2(U, -U * 2, U * 2, U * 2), color)
			draw_rect(Rect2(-U, 0, U, U), color.darkened(0.3))
			draw_rect(Rect2(U, 0, U, U), color.darkened(0.3))
		else:
			draw_rect(Rect2(-U, -U * 2, U, U * 2), color)
			draw_rect(Rect2(U, -U * 2, U, U * 2), color)


var _stage := Stage.ARRIVE
var _area_index := 0
var _area: Node2D       # Holds everything that belongs to the current area; rebuilt on every area change.
var _size := Vector2.ZERO
var _path: Array = []
var _plateaus: Array[Rect2] = []      # Blocked rects (grass top + cliff) of the current area.
var _plateau_tops: Array[Rect2] = []  # Just the grass tops (flowers there never wither).
var _bushes: Array[Vector2] = []
var _chunks: Array[FlowerChunk] = []
var _player: Player
var _rose: Npc
var _maria: Npc         # Maria standing in the last area (until she joins).
var _follower: Follower # Maria walking behind the heroine (after she joins).
var _maria_pos := Vector2.ZERO
var _mood: CanvasModulate
var _chase_timer: Timer
var _chase_index := 0
var _walked := 0.0
var _hint_shown := false
var _rose_spawn_id := 0  # Cancels a pending Rose entrance when something newer happens.
var _withered := {}      # Area index -> each chunk's dead_at, so dead flowers stay dead.
var _now := 0.0
var _wind_timer := 0.0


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

	if Game.flags.get("field_entry", "") == "garden":
		# Back from the flower garden: come in at the right edge of the last area.
		Game.flags.erase("field_entry")
		_enter_area(AREAS.size() - 1, func() -> Vector2: return Vector2(_size.x - ENTRY_X, _mid_y()))
		_player.facing = Vector2.LEFT
		_fade_in_to_explore()
	elif Game.flags.get("field_done", false):
		# Rose is gone already (e.g. loading a save made later): just walk around.
		_enter_area(0, func() -> Vector2: return START_POS)
		_fade_in_to_explore()
	elif Game.flags.get("chase_checkpoint", false):
		var index: int = clampi(Game.flags.get("chase_area", 0), 0, AREAS.size() - 1)
		_enter_area(index, func() -> Vector2: return Vector2(RETRY_X, _mid_y()))
		_retry()
	else:
		_enter_area(0, func() -> Vector2: return START_POS)
		_arrive()
	_follower = Follower.add_maria(self, _player)


func _process(delta: float) -> void:
	_now += delta
	_wind_timer += delta
	if _wind_timer < WIND_TICK:
		return
	_wind_timer = 0.0
	# Only the flowers on screen are redrawn.
	var view := (get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()).grow(20.0)
	for chunk in _chunks:
		if chunk.rect.intersects(view):
			chunk.now = _now
			chunk.queue_redraw()


func _physics_process(_delta: float) -> void:
	if _rose.visible and _stage in [Stage.CG, Stage.CHASE, Stage.MEET]:
		_wither(_rose.position)
	match _stage:
		Stage.CHASE:
			if _maria and _player.position.distance_to(_maria_pos) < MEET_DISTANCE:
				_meet_maria()
			elif not _is_last_area() and _player.position.x > _size.x - EXIT_MARGIN:
				_next_area()
		Stage.EXPLORE:
			if _maria and not _hint_shown and _player.position.distance_to(_maria_pos) < 120.0:
				_hint_shown = true
				Game.toast("กด Z เพื่อคุยกับมาเรีย", 3.0)
			if _player.position.x > _size.x - EXIT_MARGIN:
				if not _is_last_area():
					_walk_to_area(1)
				elif Game.flags.get("met_maria", false):
					_stage = Stage.TRANSITION
					Game.change_scene(GARDEN_SCENE)
			elif _area_index > 0 and _player.position.x < EXIT_MARGIN:
				_walk_to_area(-1)


# --- Story beats ---

func _arrive() -> void:
	Game.lock()
	Game.set_black(Color.WHITE)
	await get_tree().create_timer(0.3).timeout
	await Game.fade_in(1.5)
	await Game.say("field_arrive")
	Game.unlock()
	_walked = 0.0
	_stage = Stage.WALK


func _fade_in_to_explore() -> void:
	Game.lock()
	await Game.fade_in(0.8)
	Game.unlock()
	_stage = Stage.EXPLORE


func _on_player_moved(dist: float) -> void:
	if _stage != Stage.WALK:
		return
	_walked += dist
	if _walked >= STEPS_BEFORE_ROSE * STEP_SIZE:
		_stage = Stage.CG
		_rose_cg()


## The camera goes to Rose, who walks in from the left; the flowers wither behind her.
func _rose_cg() -> void:
	Game.lock()
	await Game.say("rose_footsteps")
	var y := _clamp_y(_player.position.y)
	var start := Vector2(14, y)
	var stop := Vector2(maxf(_player.position.x - 150.0, 90.0), y)
	_rose.position = start
	_rose.facing = Vector2.RIGHT
	_rose.eye_color = ROSE_EYES
	_rose.modulate.a = 1.0
	_rose.visible = true
	_player.facing = Vector2.LEFT
	create_tween().tween_property(_mood, "color", DANGER, 2.5)

	# A second camera takes over, zooms in on Rose and follows her.
	var main_cam := _player.camera
	var cam := Camera2D.new()
	cam.limit_left = main_cam.limit_left
	cam.limit_top = main_cam.limit_top
	cam.limit_right = main_cam.limit_right
	cam.limit_bottom = main_cam.limit_bottom
	cam.zoom = main_cam.zoom
	cam.position = main_cam.get_screen_center_position()
	add_child(cam)
	cam.make_current()
	var look := Vector2(30, -10)  # Look a little ahead of her
	var go := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	go.tween_property(cam, "position", start + look, 1.0)
	go.tween_property(cam, "zoom", Vector2(3, 3), 1.0)
	await go.finished
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(cam, "position", stop + look, start.distance_to(stop) / ROSE_CG_SPEED)
	await _rose.walk_to(stop, ROSE_CG_SPEED)
	await get_tree().create_timer(0.6).timeout

	# Back to the heroine.
	var back := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	back.tween_property(cam, "position", main_cam.get_screen_center_position(), 0.9)
	back.tween_property(cam, "zoom", main_cam.zoom, 0.9)
	await back.finished
	main_cam.make_current()
	main_cam.reset_smoothing()
	cam.queue_free()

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
	_rose.eye_color = ROSE_EYES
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


## During the chase she sees Maria and runs to her by herself. Rose catches up, says
## "not now" and vanishes.
func _meet_maria() -> void:
	_stage = Stage.MEET
	_rose_spawn_id += 1  # Cancel a Rose entrance that hasn't happened yet.
	_chase_timer.stop()
	_rose.stop_chase()
	Game.lock()

	var spot := _maria_pos + Vector2(-36, 0)
	await _player.walk_to(spot, Player.RUN_SPEED)
	_player.facing = Vector2.RIGHT
	await Game.say("maria_meet_1")       # ช่วยด้วย!! / เอ๊ะ?
	_maria.facing = Vector2.LEFT
	await get_tree().create_timer(0.4).timeout
	await Game.say("maria_meet_2")       # หญิงสาวหันมา

	# Rose catches up and stops behind the heroine.
	var rose_spot := Vector2(maxf(spot.x - 100.0, 20.0), spot.y)
	if not _rose.visible or _rose.position.distance_to(rose_spot) > 300.0:
		_rose.position = Vector2(maxf(rose_spot.x - 240.0, 10.0), rose_spot.y)
	_rose.modulate.a = 1.0
	_rose.visible = true
	_player.facing = Vector2.LEFT
	await _rose.walk_to(rose_spot, 140.0)
	_rose.facing = Vector2.RIGHT
	await get_tree().create_timer(0.3).timeout
	await Game.say("maria_meet_3")       # โรส: ไม่ใช่ตอนนี้...

	# Rose fades away and the field calms down.
	_rose.eye_color = Color(0.12, 0.1, 0.12)
	create_tween().tween_property(_mood, "color", CALM, 1.5)
	var tw := create_tween()
	tw.tween_property(_rose, "modulate:a", 0.0, 1.5)
	await tw.finished
	_rose.visible = false

	Game.flags.erase("chase_checkpoint")
	Game.flags.erase("chase_area")
	Game.flags["field_done"] = true
	_hint_shown = false
	Game.unlock()
	_stage = Stage.EXPLORE


## Talking to Maria: during the chase it starts the meeting; afterwards she offers to take
## the heroine home and joins (she follows from now on, all the way to the house).
func _on_maria(_id: String) -> void:
	if _stage == Stage.CHASE:
		_meet_maria()
		return
	if _stage != Stage.EXPLORE:
		return
	_stage = Stage.ARRIVE  # Block re-entry while she talks.
	_maria.facing = Actor.dir_to_facing(_player.position - _maria.position)
	await Game.say("maria_join")
	Game.flags["met_maria"] = true
	Game.flags["maria_follows"] = true
	# Swap the standing Maria for one who follows.
	_follower = Follower.maria()
	_follower.leader = _player
	_follower.position = _maria.position
	_follower.facing = _maria.facing
	add_child(_follower)
	_follower.start_following()
	_maria.queue_free()
	_maria = null
	_stage = Stage.EXPLORE
	Game.toast("มาเรียเข้าร่วมทีม    ไปทางขวา →", 3.0)


# --- Areas ---

func _is_last_area() -> bool:
	return _area_index == AREAS.size() - 1


## Middle of the area, top to bottom.
func _mid_y() -> float:
	return _size.y / 2.0


## Keeps a y inside the area.
func _clamp_y(y: float) -> float:
	return clampf(y, 20.0, _size.y - 20.0)


## Chase: she ran off the right edge. Quick fade, build the next area, and Rose follows a bit
## later. The further behind Rose was, the longer she takes to come in.
func _next_area() -> void:
	_stage = Stage.TRANSITION
	var gap := _rose.position.distance_to(_player.position) if _rose.visible else 300.0
	_rose_spawn_id += 1
	_rose.stop_chase()
	_rose.visible = false
	Game.lock()
	await Game.fade_out(0.25)
	var y := _player.position.y
	_enter_area(_area_index + 1, func() -> Vector2: return Vector2(ENTRY_X, _clamp_y(y)))
	Game.flags["chase_area"] = _area_index
	await Game.fade_in(0.25)
	Game.unlock()
	_stage = Stage.CHASE
	_spawn_rose_later(clampf(gap / _rose.chase_speed, 0.8, 2.5))


## Explore: she walked off the left (step = -1) or right (step = 1) edge.
## She comes in on the matching side of the other area, at the same height.
func _walk_to_area(step: int) -> void:
	_stage = Stage.TRANSITION
	Game.lock()
	await Game.fade_out(0.25)
	var y := _player.position.y
	var index := _area_index + step
	_enter_area(index, func() -> Vector2: return Vector2(ENTRY_X if step > 0 else _size.x - ENTRY_X, _clamp_y(y)))
	if step < 0:
		_player.facing = Vector2.LEFT
	await Game.fade_in(0.25)
	Game.unlock()
	_stage = Stage.EXPLORE


## Rose walks in from the left edge after `delay` seconds and starts chasing again.
func _spawn_rose_later(delay: float) -> void:
	_rose_spawn_id += 1
	var id := _rose_spawn_id
	await get_tree().create_timer(delay).timeout
	if id != _rose_spawn_id or _stage != Stage.CHASE:
		return
	_rose.position = Vector2(10, _clamp_y(_player.position.y))
	_rose.facing = Vector2.RIGHT
	_rose.modulate.a = 1.0
	_rose.visible = true
	_rose.chase_target = _player


## Throws away the current area and builds area `index`.
## `player_pos` is called after the area is built, so it can use the new area's _size.
func _enter_area(index: int, player_pos: Callable) -> void:
	if _area:
		var saved: Array[PackedFloat32Array] = []
		for chunk in _chunks:
			saved.append(chunk.dead_at)
		_withered[_area_index] = saved
		_area.queue_free()
	_area_index = index
	_chunks.clear()
	_plateaus.clear()
	_plateau_tops.clear()
	_bushes.clear()
	_maria = null
	_hint_shown = false

	_area = Node2D.new()
	_area.y_sort_enabled = true
	add_child(_area)

	var data: Dictionary = AREAS[index]
	var picture := Sprite2D.new()
	picture.texture = load(BACKGROUND_PATH % (index + 1))
	picture.centered = false
	picture.scale = Vector2.ONE / ART_SCALE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.z_index = -2
	_area.add_child(picture)
	_size = picture.texture.get_size() / ART_SCALE
	var dark := Darkness.new()
	dark.size = _size
	dark.z_index = -3
	_area.add_child(dark)

	_path = data.path
	for top: Rect2 in data.plateaus:
		_add_plateau(top)
	for spot: Vector2 in data.bushes:
		_add_bush(spot)
	_maria_pos = Vector2(_size.x - MARIA_FROM_RIGHT, _mid_y())
	_build_flowers(index)
	_build_butterflies(index)
	_add_body(Rect2(-16, -16, _size.x + 32, 16))
	_add_body(Rect2(-16, _size.y, _size.x + 32, 16))
	_add_body(Rect2(-16, 0, 16, _size.y))
	_add_body(Rect2(_size.x, 0, 16, _size.y))

	if _is_last_area() and not Game.flags.get("maria_follows", false):
		_maria = Npc.new()
		_maria.dress_color = Color("#6d9bd8")
		_maria.hair_color = Color("#c9a26a")
		_maria.position = _maria_pos
		# Before the meeting she has her back to the heroine (who comes from the left).
		_maria.facing = Vector2.LEFT if Game.flags.get("field_done", false) else Vector2.RIGHT
		_area.add_child(_maria)
		var talk := Interactable.new("maria", Rect2(-14, -30, 28, 34))
		talk.interacted.connect(_on_maria)
		_maria.add_child(talk)

	_player.position = player_pos.call()
	_player.facing = Vector2.RIGHT
	_player.set_camera_limits(Rect2(Vector2.ZERO, _size))
	if _follower:
		_follower.place_behind()


## A plateau, blocked by a sideways capsule so Rose slides around it instead of getting stuck
## on a flat wall. (The plateau itself is in the picture.)
func _add_plateau(top: Rect2) -> void:
	_plateau_tops.append(top)
	var blocked := Rect2(top.position, top.size + Vector2(0, CLIFF_H))
	_plateaus.append(blocked)
	var body := StaticBody2D.new()
	body.position = blocked.get_center()
	var shape := CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	capsule.radius = blocked.size.y / 2.0
	capsule.height = maxf(blocked.size.x, blocked.size.y)
	shape.shape = capsule
	shape.rotation = PI / 2.0
	body.add_child(shape)
	_area.add_child(body)


func _add_bush(spot: Vector2) -> void:
	_bushes.append(spot)
	var body := StaticBody2D.new()
	body.position = spot
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = BUSH_R
	shape.shape = circle
	body.add_child(shape)
	_area.add_child(body)


func _path_y(x: float) -> float:
	var amp: float = _path[1]
	var freq: float = _path[2]
	var phase: float = _path[3]
	return _size.y * float(_path[0]) + amp * sin(x * freq + phase) + amp * 0.4 * sin(x * freq * 2.3 + phase * 1.7)


func _on_path(p: Vector2, margin: float) -> bool:
	return absf(p.y - _path_y(p.x)) < PATH_W / 2.0 + margin


func _on_plateau(p: Vector2, margin: float) -> bool:
	for r in _plateaus:
		if r.grow(margin).has_point(p):
			return true
	return false


func _on_plateau_top(p: Vector2, margin: float) -> bool:
	for r in _plateau_tops:
		if r.grow(margin).has_point(p):
			return true
	return false


func _near_bush(p: Vector2, dist: float) -> bool:
	for b in _bushes:
		if b.distance_to(p) < dist:
			return true
	return false


# --- Flowers ---

## Flowers near `pos` start to wither (a little later the further out they are).
func _wither(pos: Vector2) -> void:
	var cols := int(ceil(_size.x / CHUNK))
	var rows := int(ceil(_size.y / CHUNK))
	for cx in range(maxi(int((pos.x - WITHER_RADIUS) / CHUNK), 0), mini(int((pos.x + WITHER_RADIUS) / CHUNK), cols - 1) + 1):
		for cy in range(maxi(int((pos.y - WITHER_RADIUS) / CHUNK), 0), mini(int((pos.y + WITHER_RADIUS) / CHUNK), rows - 1) + 1):
			var chunk := _chunks[cx * rows + cy]
			for i in chunk.points.size():
				if chunk.dead_at[i] >= 0.0 or chunk.immortal[i] == 1:
					continue
				var d := chunk.points[i].distance_to(pos)
				if d >= WITHER_RADIUS:
					continue
				if _maria and chunk.points[i].distance_to(_maria_pos) <= SAFE_RADIUS:
					continue
				chunk.dead_at[i] = _now + randf() * 0.3 + d / WITHER_RADIUS * 0.3


func _build_flowers(index: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + index
	var noise := FastNoiseLite.new()
	noise.seed = 3 + index
	noise.frequency = 0.012
	# Mostly mid blues, some pale and some deep, like nemophila.
	var palette: Array[Color] = [Color("#5f8fe0"), Color("#6f9cea"), Color("#7fa8f0"), Color("#5a86c9"),
		Color("#9dbcf5"), Color("#b9d0f8"), Color("#4a72c8")]
	# The field is cut into CHUNK x CHUNK squares (column by column), so only the squares
	# on screen are redrawn.
	var cols := int(ceil(_size.x / CHUNK))
	var rows := int(ceil(_size.y / CHUNK))
	for c in cols * rows:
		var chunk := FlowerChunk.new()
		chunk.rect = Rect2(Vector2(floorf(float(c) / rows), c % rows) * CHUNK, Vector2(CHUNK, CHUNK)).grow(6.0)
		chunk.z_index = -1
		_chunks.append(chunk)
	var y := FLOWER_SPACING / 2.0
	var row := 0
	while y < _size.y - 8.0:
		var x := FLOWER_SPACING / 2.0 + (row % 2) * FLOWER_SPACING / 2.0
		while x < _size.x - 4.0:
			var p := Vector2(x + rng.randf_range(-5, 5), y + rng.randf_range(-5, 5))
			x += FLOWER_SPACING
			var on_top := _on_plateau_top(p, -6.0)
			if not on_top:
				if noise.get_noise_2d(p.x, p.y) < FLOWER_PATCHES:
					continue  # Bare grass between the patches
				if _on_path(p, 4.0) or _on_plateau(p, 6.0) or _near_bush(p, 14.0):
					continue
			p = (p / U).floor() * U  # On the art-pixel grid
			var chunk := _chunks[clampi(int(p.x / CHUNK), 0, cols - 1) * rows + clampi(int(p.y / CHUNK), 0, rows - 1)]
			chunk.points.append(p)
			chunk.colors.append(palette[rng.randi() % palette.size()])
			chunk.phases.append(rng.randf() * 1.5)
			chunk.dead_at.append(-1.0)
			chunk.immortal.append(1 if on_top else 0)
		y += FLOWER_SPACING * 0.87
		row += 1
	# Coming back to an area: the flowers are placed the same way (same seed), so the saved
	# withered state lines up with them.
	if _withered.has(index):
		var saved: Array = _withered[index]
		if saved.size() == _chunks.size():
			for i in _chunks.size():
				if saved[i].size() == _chunks[i].dead_at.size():
					_chunks[i].dead_at = saved[i]
	for chunk in _chunks:
		chunk.now = _now
		_area.add_child(chunk)


func _build_butterflies(index: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41 + index
	var colors: Array[Color] = [Color("#d9925a"), Color("#e0a878"), Color("#c47a4a"), Color("#7fa6e6")]
	for i in BUTTERFLIES:
		var b := Butterfly.new()
		b.home = Vector2(rng.randf_range(80, _size.x - 80), rng.randf_range(20.0, _size.y - 20.0))
		b.color = colors[i % colors.size()]
		_area.add_child(b)


func _add_body(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	_area.add_child(body)

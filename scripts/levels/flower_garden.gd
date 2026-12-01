@tool
extends Node2D
## Flower garden (Arc 1, after meeting Maria). The garden is one picture (BG_TEXTURE) drawn
## at 1 / ART_SCALE size. Everything solid is a box in SOLIDS.
## The picture is drawn as pixel art by assets/environments/flower_garden/source/GardenBuild.cs
## (layout based on source/flower_garden_reference.png). That script also prints SOLIDS and
## LOOKS below. If you change the picture there, paste the new lists here.
##
## She comes in on the left (the gap in the left hedge), from the flower field.
## Left = back to the flower field, next to Maria.
## Up (the gap in the hedge above the fountain) = the yard with the wooden house (NEXT_SCENE).
## Down (bottom of the stone path) = BOTTOM_SCENE. Not open yet: she is told she can't go there.

## Picture pixels per game pixel. At 2, the garden is 840 x 381 and the heroine
## (30 px tall) is about as tall as a bench is wide.
const ART_SCALE := 2.0
const BG_TEXTURE := preload("res://assets/environments/flower_garden/flower_garden.png")
const FIELD_SCENE := "res://scenes/flower_field/flower_field.tscn"
## Where the top exit goes (the yard with the wooden house). Empty = she can't go on.
const NEXT_SCENE := "res://scenes/wooden_house/wooden_house.tscn"
## Where the bottom exit goes. Empty = closed for now.
## When you open it, set Game.flags["garden_entry"] = "bottom" before coming back here.
const BOTTOM_SCENE := ""

# ============================================================
#  LAYOUT. All numbers are in PICTURE pixels. Rect2(x, y, width, height).
#  Made by GardenBuild.cs. Tick "show_guides" in the Inspector to see them over the picture.
#  Lamp posts aren't solid (they're thin), so the paths stay easy to walk.
# ============================================================

## Solid things she can't walk through. Round things are cut into a few strips.
const SOLIDS := [
	Rect2(0, 0, 735, 54),  # Hedge, top-left
	Rect2(855, 0, 825, 54),  # Hedge, top-right
	Rect2(0, 0, 60, 234),  # Hedge, left (top)
	Rect2(0, 336, 60, 426),  # Hedge, left (bottom)
	Rect2(1620, 0, 60, 762),  # Hedge, right
	Rect2(0, 708, 675, 54),  # Hedge, bottom-left
	Rect2(915, 708, 765, 54),  # Hedge, bottom-right
	Rect2(642, 54, 81, 18),  # Bed, left of the fountain
	Rect2(636, 72, 69, 18),  # Bed, left of the fountain (2)
	Rect2(627, 90, 63, 18),  # Bed, left of the fountain (3)
	Rect2(624, 108, 57, 18),  # Bed, left of the fountain (4)
	Rect2(621, 126, 54, 18),  # Bed, left of the fountain (5)
	Rect2(621, 144, 51, 18),  # Bed, left of the fountain (6)
	Rect2(621, 162, 54, 18),  # Bed, left of the fountain (7)
	Rect2(624, 180, 54, 18),  # Bed, left of the fountain (8)
	Rect2(627, 198, 60, 18),  # Bed, left of the fountain (9)
	Rect2(633, 216, 66, 18),  # Bed, left of the fountain (10)
	Rect2(639, 234, 63, 6),  # Bed, left of the fountain (11)
	Rect2(867, 54, 81, 18),  # Bed, right of the fountain
	Rect2(885, 72, 69, 18),  # Bed, right of the fountain (2)
	Rect2(900, 90, 63, 18),  # Bed, right of the fountain (3)
	Rect2(909, 108, 57, 18),  # Bed, right of the fountain (4)
	Rect2(915, 126, 54, 18),  # Bed, right of the fountain (5)
	Rect2(918, 144, 51, 18),  # Bed, right of the fountain (6)
	Rect2(915, 162, 54, 18),  # Bed, right of the fountain (7)
	Rect2(912, 180, 54, 18),  # Bed, right of the fountain (8)
	Rect2(903, 198, 60, 18),  # Bed, right of the fountain (9)
	Rect2(891, 216, 66, 18),  # Bed, right of the fountain (10)
	Rect2(888, 234, 63, 6),  # Bed, right of the fountain (11)
	Rect2(777, 117, 36, 12),  # Fountain
	Rect2(762, 129, 66, 12),  # Fountain (2)
	Rect2(753, 141, 84, 24),  # Fountain (3)
	Rect2(756, 165, 78, 12),  # Fountain (4)
	Rect2(774, 177, 42, 9),  # Fountain (5)
	Rect2(120, 15, 72, 18),  # Tree, top-left
	Rect2(96, 33, 120, 18),  # Tree, top-left (2)
	Rect2(87, 51, 138, 18),  # Tree, top-left (3)
	Rect2(84, 69, 144, 36),  # Tree, top-left (4)
	Rect2(90, 105, 132, 18),  # Tree, top-left (5)
	Rect2(108, 123, 96, 18),  # Tree, top-left (6)
	Rect2(144, 141, 27, 45),  # Tree, top-left (7)
	Rect2(324, 72, 90, 39),  # Bench, top-left
	Rect2(468, 78, 108, 18),  # Bed, along the top hedge (left)
	Rect2(456, 96, 132, 36),  # Bed, along the top hedge (left) (2)
	Rect2(468, 132, 108, 18),  # Bed, along the top hedge (left) (3)
	Rect2(1014, 81, 120, 18),  # Bed, along the top hedge (right)
	Rect2(996, 99, 156, 36),  # Bed, along the top hedge (right) (2)
	Rect2(1005, 135, 138, 18),  # Bed, along the top hedge (right) (3)
	Rect2(1053, 153, 42, 9),  # Bed, along the top hedge (right) (4)
	Rect2(1200, 24, 198, 222),  # Gazebo
	Rect2(1482, 21, 72, 18),  # Tree, top-right
	Rect2(1458, 39, 120, 18),  # Tree, top-right (2)
	Rect2(1449, 57, 138, 18),  # Tree, top-right (3)
	Rect2(1446, 75, 144, 36),  # Tree, top-right (4)
	Rect2(1452, 111, 132, 18),  # Tree, top-right (5)
	Rect2(1470, 129, 96, 18),  # Tree, top-right (6)
	Rect2(1506, 147, 27, 45),  # Tree, top-right (7)
	Rect2(1428, 318, 114, 18),  # Pond
	Rect2(1413, 336, 144, 36),  # Pond (2)
	Rect2(1428, 372, 114, 18),  # Pond (3)
	Rect2(282, 405, 186, 18),  # Bed, big left
	Rect2(240, 423, 270, 18),  # Bed, big left (2)
	Rect2(210, 441, 330, 18),  # Bed, big left (3)
	Rect2(192, 459, 366, 18),  # Bed, big left (4)
	Rect2(177, 477, 396, 18),  # Bed, big left (5)
	Rect2(171, 495, 408, 18),  # Bed, big left (6)
	Rect2(165, 513, 420, 54),  # Bed, big left (7)
	Rect2(171, 567, 408, 18),  # Bed, big left (8)
	Rect2(177, 585, 396, 18),  # Bed, big left (9)
	Rect2(192, 603, 366, 18),  # Bed, big left (10)
	Rect2(210, 621, 330, 18),  # Bed, big left (11)
	Rect2(240, 639, 270, 18),  # Bed, big left (12)
	Rect2(282, 657, 186, 18),  # Bed, big left (13)
	Rect2(1122, 405, 186, 18),  # Bed, big right
	Rect2(1080, 423, 270, 18),  # Bed, big right (2)
	Rect2(1050, 441, 330, 18),  # Bed, big right (3)
	Rect2(1032, 459, 366, 18),  # Bed, big right (4)
	Rect2(1017, 477, 396, 18),  # Bed, big right (5)
	Rect2(1011, 495, 408, 18),  # Bed, big right (6)
	Rect2(1005, 513, 420, 54),  # Bed, big right (7)
	Rect2(1011, 567, 408, 18),  # Bed, big right (8)
	Rect2(1017, 585, 396, 18),  # Bed, big right (9)
	Rect2(1032, 603, 366, 18),  # Bed, big right (10)
	Rect2(1050, 621, 330, 18),  # Bed, big right (11)
	Rect2(1080, 639, 270, 18),  # Bed, big right (12)
	Rect2(1122, 657, 186, 18),  # Bed, big right (13)
	Rect2(69, 408, 66, 18),  # Tree, left
	Rect2(51, 426, 102, 18),  # Tree, left (2)
	Rect2(48, 444, 108, 36),  # Tree, left (3)
	Rect2(57, 480, 90, 18),  # Tree, left (4)
	Rect2(84, 498, 36, 18),  # Tree, left (5)
	Rect2(90, 516, 27, 24),  # Tree, left (6)
	Rect2(1458, 444, 90, 39),  # Bench, right
	Rect2(972, 378, 18, 24),  # Sign
	Rect2(87, 627, 54, 18),  # Bush, bottom-left
	Rect2(81, 645, 66, 36),  # Bush, bottom-left (2)
	Rect2(93, 681, 42, 12),  # Bush, bottom-left (3)
	Rect2(1539, 627, 54, 18),  # Bush, bottom-right
	Rect2(1533, 645, 66, 36),  # Bush, bottom-right (2)
	Rect2(1545, 681, 42, 12),  # Bush, bottom-right (3)
]

## Things she can inspect: id -> rect. The dialogue key is "garden_" + the part of the id
## before any "_" (so "bench_1" and "bench_2" both read "garden_bench"), from
## data/dialogue/flower_garden.json.
const LOOKS := {
	"fountain": Rect2(744, 114, 105, 78),
	"bench_1": Rect2(318, 66, 102, 60),
	"gazebo": Rect2(1212, 222, 174, 42),
	"pond": Rect2(1404, 312, 165, 87),
	"bench_2": Rect2(1452, 438, 102, 60),
	"sign": Rect2(948, 348, 66, 66),
}

## The ways out (picture pixels, along the edge).
const EXIT_LEFT_Y := Vector2(234, 336)  # Gap in the left hedge (to the flower field)
const EXIT_UP_X := Vector2(741, 849)    # Top of the path above the fountain (gap in the top hedge)
const EXIT_DOWN_X := Vector2(675, 915)  # Bottom of the stone path (gap in the bottom hedge)
const EXIT_MARGIN := 10.0               # Game pixels from the edge that count as "walked out"
## Where she arrives (picture pixels).
const START_LEFT := Vector2(45, 285)    # From the flower field, facing right
const START_TOP := Vector2(795, 45)     # Back from the wooden house, facing down
const START := Vector2(798, 735)        # From the bottom (once BOTTOM_SCENE is open), facing up
## Middle of the fountain's pool (picture pixels). Must match FX, FY in GardenBuild.cs (x 3).
const FOUNTAIN := Vector2(795, 156)


## The moving water of the fountain, drawn over the picture: a jet from the top, water
## spilling from the upper bowl, ripples where it lands, and sparkles on the pool.
## Works in the picture's "art pixels" (1 cell = 3 picture pixels = 1.5 game pixels),
## with (0, 0) at the middle of the pool.
class FountainWater extends Node2D:
	const U := 1.5
	const LIGHT := Color("#e0f8f8")
	const MID := Color("#9fdbe4")
	const SPARKS := [Vector2(-9, 1), Vector2(-4, 3), Vector2(3, 4), Vector2(9, 0), Vector2(-6, -4), Vector2(6, 2)]
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		# Ripples where the falling water hits the pool.
		for side: float in [-1.0, 1.0]:
			for j in 3:
				var r := fposmod(_t * 0.6 + j / 3.0 + (0.5 if side > 0.0 else 0.0), 1.0)
				_ring(Vector2(side * 7.0, -1.0), 1.0 + r * 4.0, Color(LIGHT, (1.0 - r) * 0.8))
		# Sparkles that blink on and off.
		for k in SPARKS.size():
			if sin(_t * (2.0 + k * 0.7) + k * 1.9) > 0.6:
				_dot(SPARKS[k], LIGHT)
		# Water spilling over the upper bowl's rim, with drops running down it.
		for side: float in [-1.0, 1.0]:
			for y in range(-8, -1):
				_dot(Vector2(side * 7.0, y), Color(MID, 0.6))
			for k in 3:
				var s := fposmod(_t * 1.8 + k / 3.0 + side * 0.17, 1.0)
				_dot(Vector2(side * (7.0 + s * 0.8), -8.0 + s * 7.0), LIGHT)
		# The jet: a flickering column, and drops arcing out and falling into the bowl.
		for y in range(-17, -12):
			var flick := (y + int(_t * 18.0)) % 2 == 0
			_dot(Vector2(-1, y), LIGHT if flick else MID)
			_dot(Vector2(0, y), MID if flick else LIGHT)
		for i in 10:
			var t := fposmod(_t * 0.9 + i / 10.0, 1.0)
			var dir := -1.0 if i % 2 == 0 else 1.0
			var x := -0.5 + dir * (0.5 + 5.5 * t)
			var y := -17.0 - 3.0 * sin(PI * t) + 7.0 * t
			_dot(Vector2(x, y), LIGHT if t < 0.5 else MID)

	## One art pixel at cell `p`.
	func _dot(p: Vector2, c: Color) -> void:
		draw_rect(Rect2(p.floor() * U, Vector2(U, U)), c)

	## A flat ring of art pixels (seen from above at an angle).
	func _ring(center: Vector2, radius: float, c: Color) -> void:
		var steps := 8 + int(radius * 3.0)
		for i in steps:
			var a := TAU * i / steps
			_dot(center + Vector2(cos(a) * radius, sin(a) * radius * 0.45), c)

## Editor only: red boxes for SOLIDS, cyan for LOOKS, green for the exits.
@export var show_guides := false:
	set(value):
		show_guides = value
		queue_redraw()

var _player: Player
var _follower: Follower
var _leaving := false


func _ready() -> void:
	# The picture is drawn at half size; smooth it down cleanly.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if Engine.is_editor_hint():
		return
	Game.frame.visible = true
	y_sort_enabled = true
	var mood := CanvasModulate.new()
	mood.color = Color(0.94, 0.95, 1.0)
	add_child(mood)

	var size := _size()
	_add_body(Rect2(-16, -16, size.x + 32, 16))
	_add_body(Rect2(-16, size.y, size.x + 32, 16))
	_add_body(Rect2(-16, 0, 16, size.y))
	_add_body(Rect2(size.x, 0, 16, size.y))
	for r: Rect2 in SOLIDS:
		_add_body(_to_game(r))
	for id: String in LOOKS:
		var look := Interactable.new(id, _to_game(LOOKS[id]))
		look.interacted.connect(_on_look)
		add_child(look)
	var water := FountainWater.new()
	water.position = FOUNTAIN / ART_SCALE
	add_child(water)

	_player = Player.new()
	var entry: String = Game.flags.get("garden_entry", "")
	Game.flags.erase("garden_entry")
	if entry == "top":
		_player.position = START_TOP / ART_SCALE
		_player.facing = Vector2.DOWN
	elif entry == "bottom":
		_player.position = START / ART_SCALE
		_player.facing = Vector2.UP
	else:
		_player.position = START_LEFT / ART_SCALE
		_player.facing = Vector2.RIGHT
	add_child(_player)
	_player.set_camera_limits(Rect2(Vector2.ZERO, size))
	_follower = Follower.add_maria(self, _player)  # Maria walks behind her once she has joined.
	_arrive()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / ART_SCALE)
	draw_texture(BG_TEXTURE, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not (show_guides and Engine.is_editor_hint()):
		return
	for r: Rect2 in SOLIDS:
		draw_rect(_to_game(r), Color(1, 0, 0, 0.8), false, 1.0)
	for id: String in LOOKS:
		draw_rect(_to_game(LOOKS[id]), Color(0, 1, 1, 0.8), false, 1.0)
	var size := _size()
	draw_line(Vector2(EXIT_DOWN_X.x / ART_SCALE, size.y), Vector2(EXIT_DOWN_X.y / ART_SCALE, size.y), Color.GREEN, 3.0)
	draw_line(Vector2(EXIT_UP_X.x / ART_SCALE, 0), Vector2(EXIT_UP_X.y / ART_SCALE, 0), Color.GREEN, 3.0)
	draw_line(Vector2(0, EXIT_LEFT_Y.x / ART_SCALE), Vector2(0, EXIT_LEFT_Y.y / ART_SCALE), Color.GREEN, 3.0)
	draw_circle(START_LEFT / ART_SCALE, 3.0, Color.CYAN)
	draw_circle(START / ART_SCALE, 3.0, Color.CYAN)
	draw_circle(START_TOP / ART_SCALE, 3.0, Color.CYAN)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _leaving or not _player:
		return
	var p := _player.position
	var x := p.x * ART_SCALE
	var y := p.y * ART_SCALE
	if p.x < EXIT_MARGIN and y >= EXIT_LEFT_Y.x and y <= EXIT_LEFT_Y.y:
		_leaving = true
		Game.flags["field_entry"] = "garden"
		Game.change_scene(FIELD_SCENE)
	elif p.y > _size().y - EXIT_MARGIN and x >= EXIT_DOWN_X.x and x <= EXIT_DOWN_X.y:
		if BOTTOM_SCENE == "":
			_player.position.y -= 14.0
			Game.toast("ทางนี้ยังไปไม่ได้", 2.0)
		else:
			_leaving = true
			Game.change_scene(BOTTOM_SCENE)
	elif p.y < EXIT_MARGIN and x >= EXIT_UP_X.x and x <= EXIT_UP_X.y:
		if NEXT_SCENE == "":
			_player.position.y += 14.0
			Game.toast("ทางข้างหน้ายังไปไม่ได้", 2.0)
		else:
			_leaving = true
			Game.change_scene(NEXT_SCENE)


func _arrive() -> void:
	Game.lock()
	await Game.fade_in(0.8)
	if not Game.flags.get("garden_seen", false):
		Game.flags["garden_seen"] = true
		if _follower:
			# First time here with Maria: they talk.
			await Game.say("garden_arrive")
			var was := _player.facing
			_follower.face_leader()
			await get_tree().create_timer(0.3).timeout
			await Game.say("garden_arrive_maria")
			_player.facing = was
		else:
			await Game.say("garden_arrive")
	Game.unlock()


func _on_look(id: String) -> void:
	await Game.say("garden_" + id.get_slice("_", 0))


## Size of the garden in game pixels.
func _size() -> Vector2:
	return BG_TEXTURE.get_size() / ART_SCALE


func _to_game(r: Rect2) -> Rect2:
	return Rect2(r.position / ART_SCALE, r.size / ART_SCALE)


func _add_body(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	add_child(body)

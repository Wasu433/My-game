@tool
class_name PictureLevel
extends Node2D
## Base for a level that is one pixel-art picture drawn at 1 / ART_SCALE size, with solid
## boxes (SOLIDS) and things to inspect (LOOKS), both in picture pixels. Used by the house floors.
##
## A level script extends this and overrides the functions under "Override". It also gets:
## the player (+ Maria behind her once she has joined), a fade-in, Z to inspect LOOKS
## (dialogue key = _dialogue_prefix() + the part of the id before any "_"), and go_to() to
## change scenes. In the editor, tick "show_guides" to see the boxes over the picture.

const ART_SCALE := 2.0
const EXIT_MARGIN := 10.0  # Game pixels from an edge that count as "walked out"

## Editor only: red boxes for SOLIDS, cyan for LOOKS.
@export var show_guides := false:
	set(value):
		show_guides = value
		queue_redraw()

var _player: Player
var _follower: Follower
var _leaving := false


# --- Override ---

func _texture() -> Texture2D:
	return null


func _solids() -> Array:
	return []


func _looks() -> Dictionary:
	return {}


func _dialogue_prefix() -> String:
	return ""


## Where she starts, in picture pixels, and which way she faces: [position, facing].
func _start() -> Array:
	return [Vector2.ZERO, Vector2.DOWN]


## Runs after the fade-in, while the player is still locked (e.g. a first-visit line).
func _arrived() -> void:
	pass


## Called every physics frame with the player's position in picture pixels (not during
## dialogue). Check exits here and call go_to().
func _check_exits(_p: Vector2) -> void:
	pass


func _mood_color() -> Color:
	return Color(0.9, 0.88, 0.95)


# --- Built in ---

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if Engine.is_editor_hint():
		return
	Game.frame.visible = true
	y_sort_enabled = true
	var mood := CanvasModulate.new()
	mood.color = _mood_color()
	add_child(mood)

	var size := _size()
	_add_body(Rect2(-16, -16, size.x + 32, 16))
	_add_body(Rect2(-16, size.y, size.x + 32, 16))
	_add_body(Rect2(-16, 0, 16, size.y))
	_add_body(Rect2(size.x, 0, 16, size.y))
	for r: Rect2 in _solids():
		_add_body(_to_game(r))
	var looks := _looks()
	for id: String in looks:
		var look := Interactable.new(id, _to_game(looks[id]))
		look.interacted.connect(_on_look)
		add_child(look)

	_player = Player.new()
	var start := _start()
	_player.position = start[0] / ART_SCALE
	_player.facing = start[1]
	add_child(_player)
	_player.set_camera_limits(Rect2(Vector2.ZERO, size))
	_follower = Follower.add_maria(self, _player)  # Maria walks behind her once she has joined.
	_arrive()


func _draw() -> void:
	var tex := _texture()
	if tex == null:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / ART_SCALE)
	draw_texture(tex, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not (show_guides and Engine.is_editor_hint()):
		return
	for r: Rect2 in _solids():
		draw_rect(_to_game(r), Color(1, 0, 0, 0.8), false, 1.0)
	var looks := _looks()
	for id: String in looks:
		draw_rect(_to_game(looks[id]), Color(0, 1, 1, 0.8), false, 1.0)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _leaving or not _player or Game.busy:
		return
	_check_exits(_player.position * ART_SCALE)


func _arrive() -> void:
	Game.lock()
	await Game.fade_in(0.6)
	await _arrived()
	Game.unlock()


func _on_look(id: String) -> void:
	await Game.say(_dialogue_prefix() + id.get_slice("_", 0))


## Leaves for `scene`. If `flag` is given, Game.flags[flag] = value first (to tell the next
## scene where she came from).
func go_to(scene: String, flag := "", value: Variant = null) -> void:
	_leaving = true
	if flag != "":
		Game.flags[flag] = value
	Game.change_scene(scene)


## Size of the level in game pixels.
func _size() -> Vector2:
	return _texture().get_size() / ART_SCALE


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

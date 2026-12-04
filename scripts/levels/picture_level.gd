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
var _mood: CanvasModulate
var _solid_bodies := {}  # SOLIDS rect -> its StaticBody2D (see remove_solid)
var _look_nodes := {}    # LOOKS id -> its Interactable (see remove_look)


# --- Override ---

func _texture() -> Texture2D:
	return null


func _solids() -> Array:
	return []


func _looks() -> Dictionary:
	return {}


func _dialogue_prefix() -> String:
	return ""


## If not empty and a line exists under this prefix, it is used instead of _dialogue_prefix()
## (e.g. different lines once the house is ruined).
func _alt_prefix() -> String:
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
	if Game.flags.get("house_ruined", false):
		return Color(0.74, 0.72, 0.82)  # The ruined house is dimmer
	return Color(0.9, 0.88, 0.95)


# --- Built in ---

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if Engine.is_editor_hint():
		return
	Game.frame.visible = true
	y_sort_enabled = true
	_mood = CanvasModulate.new()
	_mood.color = _mood_color()
	add_child(_mood)

	var size := _size()
	_add_body(Rect2(-16, -16, size.x + 32, 16))
	_add_body(Rect2(-16, size.y, size.x + 32, 16))
	_add_body(Rect2(-16, 0, 16, size.y))
	_add_body(Rect2(size.x, 0, 16, size.y))
	for r: Rect2 in _solids():
		_solid_bodies[r] = _add_body(_to_game(r))
	var looks := _looks()
	for id: String in looks:
		var look := Interactable.new(id, _to_game(looks[id]))
		look.interacted.connect(_on_look)
		add_child(look)
		_look_nodes[id] = look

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
	@warning_ignore("redundant_await")
	await _arrived()  # Levels that override it can make it a coroutine.
	Game.unlock()


func _on_look(id: String) -> void:
	var item := id.get_slice("_", 0)
	if _alt_prefix() != "" and Game.has_lines(_alt_prefix() + item):
		await Game.say(_alt_prefix() + item)
	else:
		await Game.say(_dialogue_prefix() + item)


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


## Takes away one of the SOLIDS boxes (picture pixels, exactly as in the list), e.g. when that
## furniture becomes movable.
func remove_solid(r: Rect2) -> void:
	if _solid_bodies.has(r):
		_solid_bodies[r].queue_free()
		_solid_bodies.erase(r)


## Takes away one of the LOOKS spots.
func remove_look(id: String) -> void:
	if _look_nodes.has(id):
		_look_nodes[id].queue_free()
		_look_nodes.erase(id)


func _add_body(rect: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	return body

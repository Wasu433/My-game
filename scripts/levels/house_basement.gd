@tool
extends PictureLevel
## The basement under the trapdoor in the ruined living room (house_floor_1). It's dark: she
## only sees a little around herself (DARK_SHADER, a layer over the world that follows her),
## plus a dim glow under the open trapdoor. The ladder goes back up. The key to the upstairs
## bedrooms ("กุญแจเก่า") is in the old chest.
## The picture is drawn by assets/environments/house_interior/source/InteriorBuild.cs
## (RunBasement), which also prints SOLIDS and LOOKS below.
## Dialogue: data/dialogue/house.json ("basement_" + id).

const BG := preload("res://assets/environments/house_interior/house_basement.png")
const LIVING_ROOM_SCENE := "res://scenes/house/house_floor_1.tscn"
## After the key: the ladder is gone (same layout, see InteriorBuild.RunBasement).
const BG_CLOSED := preload("res://assets/environments/house_interior/house_basement_closed.png")
## Where the world changes to once she has the key.
const CORRIDOR_SCENE := "res://scenes/painted_corridor/painted_corridor.tscn"
const LADDER_SOLID := Rect2(276, 120, 48, 24)
const KEY_ITEM := "กุญแจเก่า"

## Made by InteriorBuild.cs (RunBasement). Walls and furniture, cut into boxes.
const SOLIDS := [
	Rect2(0, 0, 600, 120),  # Wall / furniture
	Rect2(0, 120, 72, 360),  # Wall / furniture (2)
	Rect2(90, 120, 102, 12),  # Wall / furniture (3)
	Rect2(276, 120, 48, 24),  # Wall / furniture (4)
	Rect2(408, 120, 192, 54),  # Wall / furniture (5)
	Rect2(528, 174, 72, 306),  # Wall / furniture (6)
	Rect2(438, 324, 78, 42),  # Wall / furniture (7)
	Rect2(102, 348, 66, 30),  # Wall / furniture (8)
	Rect2(72, 420, 456, 60),  # Wall / furniture (9)
]

const LOOKS := {
	"ladder": Rect2(264, 114, 72, 42),
	"shelf": Rect2(84, 108, 114, 36),
	"barrels": Rect2(402, 108, 126, 78),
	"sheet": Rect2(432, 300, 90, 78),
	"chest": Rect2(96, 330, 78, 60),
	"stain": Rect2(288, 288, 78, 54),
}

## Picture pixels.
const START := Vector2(300, 168)       # At the foot of the ladder, facing down
const HOLE_LIGHT := Vector2(300, 150)  # Where the light from the trapdoor falls

## How far she can see, in game pixels (the light fades out to this).
const LIGHT_RADIUS := 44.0
const HOLE_RADIUS := 34.0
const DARKNESS := 0.97  # How black it is outside the light (1 = nothing at all)

const DARK_SHADER := """
shader_type canvas_item;
uniform vec2 size = vec2(1.0);
uniform vec2 center;         // Her position on screen (px)
uniform vec2 hole;           // The light under the trapdoor (px)
uniform float radius = 80.0;
uniform float hole_radius = 60.0;
uniform float darkness = 0.97;

void fragment() {
	vec2 p = UV * size;
	float a = smoothstep(radius * 0.3, radius, distance(p, center));
	float h = smoothstep(hole_radius * 0.15, hole_radius, distance(p, hole));
	a = min(a, mix(0.6, 1.0, h));  // The trapdoor only gives a dim glow
	a = floor(a * 10.0 + 0.5) / 10.0;  // A few soft steps, to suit the pixel art
	COLOR = vec4(0.0, 0.0, 0.012, a * darkness);
}
"""

var _dark_rect: ColorRect
var _dark: ShaderMaterial
var _time := 0.0
var _closed := false
var _light_scale := 1.0  # Her light (shrinks when the world changes)
var _hole_scale := 1.0   # The light from the trapdoor (goes out)


func _texture() -> Texture2D:
	return BG_CLOSED if _closed else BG


func _solids() -> Array:
	return SOLIDS


func _looks() -> Dictionary:
	return LOOKS


func _dialogue_prefix() -> String:
	return "basement_"


func _start() -> Array:
	Game.flags.erase("house_entry")
	return [START, Vector2.DOWN]


func _mood_color() -> Color:
	return Color(0.78, 0.74, 0.8)


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	var layer := CanvasLayer.new()
	layer.layer = 80  # Over the world, under the fade, the side frame and the dialogue box
	add_child(layer)
	_dark_rect = ColorRect.new()
	_dark_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = DARK_SHADER
	_dark.shader = shader
	_dark.set_shader_parameter("darkness", DARKNESS)
	_dark_rect.material = _dark
	layer.add_child(_dark_rect)
	_update_dark(0.0)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _dark == null:
		return
	_update_dark(delta)


## Moves the light with her (on screen), flickering a little.
func _update_dark(delta: float) -> void:
	_time += delta
	var canvas := get_viewport().get_canvas_transform()
	var zoom := canvas.get_scale().x
	var flicker := 1.0 + 0.025 * sin(_time * 7.0) + 0.015 * sin(_time * 13.0 + 1.0)
	_dark.set_shader_parameter("size", _dark_rect.size)
	_dark.set_shader_parameter("center", canvas * (_player.global_position + Vector2(0, -8)))
	_dark.set_shader_parameter("hole", canvas * (HOLE_LIGHT / ART_SCALE))
	_dark.set_shader_parameter("radius", LIGHT_RADIUS * zoom * flicker * _light_scale)
	_dark.set_shader_parameter("hole_radius", HOLE_RADIUS * zoom * _hole_scale + 0.001)


func _arrived() -> void:
	if Game.flags.get("basement_seen", false):
		return
	Game.flags["basement_seen"] = true
	await Game.say("basement_arrive")


func _on_look(id: String) -> void:
	match id:
		"ladder":
			await Game.say("basement_ladder")
			if await Game.choose("ขึ้นไปข้างบนไหม?", ["ขึ้นไป", "ยังก่อน"], 1) == 0:
				go_to(LIVING_ROOM_SCENE, "house_entry", "basement")
		"chest":
			if Game.flags.get("key_taken", false):
				await Game.say("basement_chest_empty")
			else:
				await Game.say("basement_chest")
				Game.flags["key_taken"] = true
				Game.give_item(KEY_ITEM)
				await _world_shifts()
		_:
			super(id)


## Once she has the key, the world changes: the light from above goes out, the ladder is
## gone (no way back), and the dark takes her to the painted corridor.
func _world_shifts() -> void:
	Game.lock()
	await _wait(1.0)
	_shake(2.0, 1.2)
	await Game.say("basement_shift")
	var tw := create_tween()
	tw.tween_property(self, "_hole_scale", 0.0, 1.4)
	await tw.finished
	_closed = true
	queue_redraw()
	remove_solid(LADDER_SOLID)
	remove_look("ladder")
	_player.facing = Vector2.UP
	await _wait(0.6)
	await Game.say("basement_ladder_gone")
	tw = create_tween()
	tw.tween_property(self, "_light_scale", 0.35, 2.5)
	await Game.say("basement_whisper")
	await tw.finished
	Game.flags["basement_closed"] = true
	go_to(CORRIDOR_SCENE)


func _shake(amount: float, time: float) -> void:
	var cam := _player.camera
	var tw := create_tween()
	for i in int(time / 0.04):
		tw.tween_property(cam, "offset", Vector2(randf_range(-amount, amount), randf_range(-amount, amount)), 0.04)
	tw.tween_property(cam, "offset", Vector2.ZERO, 0.05)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

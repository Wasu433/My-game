@tool
extends PictureLevel
## Inside the wooden house, ground floor. In from the front door at the bottom: the entrance
## hall leads up into the living room (dining table, sofa, TV, stairs up on the right).
## The kitchen is through the doorway on the left of the living room; the bathroom is off
## the hall.
## First visit: Maria leads her to the table and goes to make tea. Sitting down starts the tea
## party (see _tea_party), which ends with the house ruined (Game.flags["house_ruined"]).
## In the ruined house, house_floor_1_ruins.gd runs the events: pushing the sofa and the
## table aside and rolling up the rug to find the basement trapdoor (pried open with the
## crowbar), and the bathtub of red water where the crowbar is.
## The picture is drawn by assets/environments/house_interior/source/InteriorBuild.cs, which
## also prints SOLIDS and LOOKS below (paste them in again after changing the picture).
## Dialogue: data/dialogue/house.json ("home_" + id).

const BG := preload("res://assets/environments/house_interior/house_floor_1.png")
## The same place gone old and about to fall apart (after the tea party: Game.flags["house_ruined"]),
## without the sofa, the coffee table and the rug: house_floor_1_ruins.gd draws those on top
## so they can be moved. (house_floor_1_ruined.png is the same with them in.)
## (Must be held here: a texture only load()ed inside _draw() is freed again right after, and draws white.)
const BG_RUINED_BARE := preload("res://assets/environments/house_interior/house_floor_1_ruined_bare.png")
const Ruins := preload("res://scripts/levels/house_floor_1_ruins.gd")
const UPSTAIRS_SCENE := "res://scenes/house/house_floor_2.tscn"
const THIS_SCENE := "res://scenes/house/house_floor_1.tscn"
## The save point: her painting from the bedroom (Luna and Rose in the flower field) hangs here
## again, over frame_1's empty frame (picture pixels). Inspect it to save.
const SAVE_PAINTING := preload("res://assets/environments/bedroom/bedroom_painting.png")
const SAVE_PAINTING_RECT := Rect2(543, 138, 54, 36)
const SAVE_SPOT := Vector2(570, 232)          # Loading a save made here: standing at it, facing up

## Made by InteriorBuild.cs. Walls, the void and furniture, cut into boxes.
const SOLIDS := [
	Rect2(0, 0, 1200, 192),  # Wall / furniture
	Rect2(0, 192, 372, 48),  # Wall / furniture (2)
	Rect2(636, 192, 120, 24),  # Wall / furniture (3)
	Rect2(996, 192, 12, 228),  # Wall / furniture (4)
	Rect2(1128, 192, 72, 720),  # Wall / furniture (5)
	Rect2(381, 210, 36, 30),  # Wall / furniture (6)
	Rect2(0, 240, 72, 672),  # Wall / furniture (7)
	Rect2(354, 240, 18, 108),  # Wall / furniture (8)
	Rect2(414, 246, 150, 156),  # Wall / furniture (9)
	Rect2(654, 312, 84, 42),  # Wall / furniture (10)
	Rect2(144, 336, 132, 132),  # Wall / furniture (11)
	Rect2(612, 408, 168, 48),  # Wall / furniture (12)
	Rect2(804, 438, 18, 15),  # Wall / furniture (13)
	Rect2(354, 480, 18, 432),  # Wall / furniture (14)
	Rect2(78, 528, 30, 36),  # Wall / furniture (15)
	Rect2(1080, 528, 36, 30),  # Wall / furniture (16)
	Rect2(72, 570, 282, 342),  # Wall / furniture (17)
	Rect2(372, 570, 288, 72),  # Wall / furniture (18)
	Rect2(768, 570, 360, 72),  # Wall / furniture (19)
	Rect2(372, 642, 18, 270),  # Wall / furniture (20)
	Rect2(402, 642, 126, 78),  # Wall / furniture (21)
	Rect2(558, 642, 48, 54),  # Wall / furniture (22)
	Rect2(624, 642, 18, 90),  # Wall / furniture (23)
	Rect2(786, 642, 342, 270),  # Wall / furniture (24)
	Rect2(756, 666, 30, 90),  # Wall / furniture (25)
	Rect2(390, 762, 48, 66),  # Wall / furniture (26)
	Rect2(624, 822, 18, 90),  # Wall / furniture (27)
	Rect2(390, 876, 234, 36),  # Wall / furniture (28)
	Rect2(642, 876, 144, 36),  # Wall / furniture (29)
]

const LOOKS := {
	"frontdoor": Rect2(678, 846, 72, 48),
	"tv": Rect2(630, 168, 132, 60),
	"sofa": Rect2(600, 396, 192, 72),
	"dining": Rect2(408, 240, 162, 174),
	"plant_1": Rect2(375, 192, 48, 60),
	"plant_2": Rect2(1074, 510, 48, 60),
	"frame_1": Rect2(546, 162, 48, 42),
	"frame_2": Rect2(786, 162, 48, 42),
	"window_1": Rect2(432, 162, 90, 42),
	"window_2": Rect2(864, 162, 90, 42),
	"stove": Rect2(138, 186, 60, 66),
	"sink": Rect2(276, 186, 72, 66),
	"fridge": Rect2(72, 180, 60, 72),
	"tub": Rect2(396, 630, 138, 102),
	"toilet": Rect2(552, 630, 60, 78),
	"basin": Rect2(384, 750, 66, 90),
	"shoes": Rect2(744, 654, 48, 114),
	"table": Rect2(648, 306, 96, 54),
}

## Picture pixels.
const STAIRS_TOP := Rect2(1008, 192, 108, 36)  # Walking up into here = upstairs
const START_DOOR := Vector2(714, 852)          # Coming in from the yard, facing up
const START_STAIRS := Vector2(1062, 450)       # Coming down the stairs, facing down
## (The front door is shut for good once she's inside: there's no way back out.)

## First time in: Maria leads her up the hall to the dining table, then goes to the kitchen
## to make tea (picture pixels).
const MARIA_LEADS := [Vector2(744, 820), Vector2(744, 600), Vector2(588, 380)]
const PLAYER_FOLLOWS := [Vector2(714, 600), Vector2(500, 440)]
const MARIA_TO_KITCHEN := [Vector2(588, 450), Vector2(366, 420), Vector2(240, 258)]
const MARIA_IN_KITCHEN := Vector2(240, 258)    # At the counter, facing it
## Sitting at the dining table (bottom-left chair, facing the table).
const CHAIR_FRONT := Vector2(453, 430)
const CHAIR_SEAT := Vector2(453, 390)

## Waking up after the painted corridor (house_entry = "wake"): she lies on the living room
## floor, the house is back to normal, and Luna comes from the kitchen to wake her (picture px).
const WAKE_HEAD := Vector2(880, 480)        # Her head; she lies sideways, feet to the right
const WAKE_STAND := Vector2(900, 500)       # Where she stands up
const LUNA_COMES := [Vector2(240, 300), Vector2(366, 420), Vector2(588, 500), Vector2(846, 500)]

## The tea party (picture pixels).
const MARIA_BRINGS_TEA := [Vector2(240, 300), Vector2(366, 420), Vector2(588, 450), Vector2(588, 300)]
const MARIA_SEAT := Vector2(525, 266)          # The chair across the table (top right), facing down
## After each wrong answer the screen goes black and she is suddenly standing here.
const MARIA_BESIDE := Vector2(489, 392)        # Standing right beside the heroine's chair (stab)
const SHADOW_SEAT := Vector2(525, 390)         # The chair beside the heroine (round 4)
const TABLE_VIEW := Vector2(489, 330)          # The camera looks here, zoomed in
const QUESTIONS := 4
## How the room changes as she asks each question (index = question number; 0 = normal).
const MOOD := [Color(0.9, 0.88, 0.95), Color(1.0, 0.72, 0.72), Color(1.0, 0.6, 0.6),
	Color(0.95, 0.5, 0.5), Color(0.85, 0.4, 0.42)]
const WARP := [0.0, 0.5, 1.0, 1.6, 2.4]        # How much the screen wobbles
const REDNESS := [0.0, 0.35, 0.5, 0.62, 0.75]
const VIGNETTE := [0.0, 0.35, 0.5, 0.65, 0.85]
const STAB_RED := Color(0.55, 0.0, 0.05)

## Screen effect for the tea party: the picture wobbles, goes red and dark at the edges.
const FX_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float strength = 0.0;
uniform float redness = 0.0;
uniform float vignette = 0.0;
void fragment() {
	vec2 uv = SCREEN_UV;
	uv.x += sin(uv.y * 28.0 + TIME * 2.2) * 0.0035 * strength;
	uv.y += cos(uv.x * 22.0 + TIME * 1.6) * 0.0025 * strength;
	vec3 c = texture(screen_tex, uv).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(l * 1.3, l * 0.22, l * 0.22), redness);
	float d = distance(SCREEN_UV, vec2(0.5));
	c *= 1.0 - smoothstep(0.3, 0.75, d) * vignette;
	COLOR = vec4(c, 1.0);
}
"""


## The tea and cake Maria brings, drawn on the dining table in the picture's art pixels.
## blood (0..1): blood on the table and dripping to the floor. rot (0..1): the cake rots,
## the tea turns to blood, and flies buzz around.
class TeaTable extends Node2D:
	const C := 3.0  # One art pixel, in picture pixels (drawn at half size)
	var blood := 0.0
	var rot := 0.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if rot > 0.0:
			queue_redraw()

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
		# Teapot in the middle.
		var white := Color("#e4e8ec")
		_rect(158, 104, 165, 109, white.lerp(Color("#8a8a7a"), rot * 0.6))
		_rect(158, 108, 165, 109, Color("#a8acb2"))
		_rect(160, 103, 163, 104, white)
		_px(161, 102, Color("#c8ccd2"))
		_px(165, 105, white)
		_px(166, 104, white)
		_px(157, 105, Color("#a8acb2"))
		_px(157, 106, Color("#a8acb2"))
		# A slice of cake and a cup of tea for each of them.
		for spot: Vector2 in [Vector2(149, 112), Vector2(173, 100)]:
			var cream := Color("#f4ead8").lerp(Color("#7a8a5a"), rot)
			var sponge := Color("#e8c890").lerp(Color("#5a6a3a"), rot)
			_rect(spot.x, spot.y, spot.x + 4, spot.y + 1, cream)
			_rect(spot.x, spot.y + 1, spot.x + 4, spot.y + 2, cream)
			_px(spot.x + 1, spot.y + 1, Color("#d83040").lerp(Color("#3a2020"), rot))
			_rect(spot.x, spot.y + 2, spot.x + 4, spot.y + 3, sponge)
			if rot > 0.3:
				_px(spot.x + 2, spot.y, Color("#2a3a1a"))
				_px(spot.x + 3, spot.y + 2, Color("#2a3a1a"))
		for cup: Vector2 in [Vector2(156, 112), Vector2(180, 100)]:
			_rect(cup.x, cup.y, cup.x + 3, cup.y + 3, white)
			_px(cup.x + 1, cup.y + 1, Color("#8a4a1e").lerp(Color("#5a0610"), rot))
			_px(cup.x + 3, cup.y + 1, white)
		# Blood.
		if blood > 0.0:
			var dark := Color(0.42, 0.02, 0.06, blood)
			var mid := Color(0.55, 0.04, 0.08, blood)
			var shine := Color(0.75, 0.15, 0.2, blood)
			_blob(166, 116, 7, 2.5, mid)
			_blob(150, 106, 3, 1.6, mid)
			_blob(176, 109, 4, 2, dark)
			_px(164, 115, shine)
			_px(175, 108, shine)
			for drip: Vector2 in [Vector2(150, 5), Vector2(163, 9), Vector2(171, 4), Vector2(178, 6)]:
				_rect(drip.x, 120, drip.x + 1, 120 + drip.y, dark)
				_px(drip.x, 120 + drip.y, mid)
			_blob(163, 129, 8, 2.2, dark)
		# Flies around the rotting cake.
		if rot > 0.0:
			var fly := Color(0.06, 0.06, 0.06, rot)
			for i in 5:
				var home := Vector2(151, 111) if i % 2 == 0 else Vector2(175, 99)
				_px(home.x + sin(_t * 7.0 + i * 1.3) * 4.0, home.y - 2.0 + cos(_t * 9.0 + i * 2.1) * 2.5, fly)

	func _px(x: float, y: float, c: Color) -> void:
		draw_rect(Rect2(floorf(x) * C, floorf(y) * C, C, C), c)

	func _rect(x0: float, y0: float, x1: float, y1: float, c: Color) -> void:
		draw_rect(Rect2(x0 * C, y0 * C, (x1 - x0) * C, (y1 - y0) * C), c)

	func _blob(cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
		for y in range(int(cy - ry), int(cy + ry) + 1):
			for x in range(int(cx - rx), int(cx + rx) + 1):
				var n := Vector2((x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry)
				if n.length_squared() <= 1.0:
					_px(x, y, c)


var _maria_walking := false
var _sitting := false
var _in_cutscene := false
var _cam: Camera2D
var _fx: ShaderMaterial
var _fx_layer: CanvasLayer
var _tea: TeaTable
var _shadow: Npc

var _ruins: Ruins
var _waking := false


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	if _waking:
		# Out cold on the floor, lying on her side (the camera doesn't turn with her).
		_player.pose = Actor.Pose.LIE
		_player.eyes_closed = true
		_player.rotation = -PI / 2.0
		_player.set_physics_process(false)
	if Game.flags.get("house_ruined", false):
		_add_ruins()
	# Coming back later (before the tea): Maria is still busy in the kitchen.
	if Game.flags.get("maria_in_kitchen", false) and _follower == null:
		_spawn_kitchen_maria()


func _spawn_kitchen_maria() -> void:
	_follower = Follower.maria()
	_follower.leader = _player
	_follower.following = false
	_follower.talk_key = "home_maria_kitchen"
	_follower.position = MARIA_IN_KITCHEN / ART_SCALE
	_follower.facing = Vector2.UP
	add_child(_follower)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or not _sitting or _in_cutscene or Game.busy:
		return
	# Any move key gets her up from the chair.
	if Input.is_action_pressed("move_up") or Input.is_action_pressed("move_down") \
			or Input.is_action_pressed("move_left") or Input.is_action_pressed("move_right"):
		_stand_up()


func _texture() -> Texture2D:
	return BG_RUINED_BARE if not Engine.is_editor_hint() and Game.flags.get("house_ruined", false) else BG


func _solids() -> Array:
	return SOLIDS


func _looks() -> Dictionary:
	return LOOKS


func _dialogue_prefix() -> String:
	return "home_"


## In the ruined house, "ruin_" lines are used where they exist.
func _alt_prefix() -> String:
	return "ruin_" if Game.flags.get("house_ruined", false) else ""


func _start() -> Array:
	var entry: String = Game.flags.get("house_entry", "")
	Game.flags.erase("house_entry")
	if entry == "upstairs":
		return [START_STAIRS, Vector2.DOWN]
	if entry == "tub":  # Trying again after drowning
		return [Ruins.TUB_FRONT, Vector2.UP]
	if entry == "basement":  # Back up the ladder, next to the open trapdoor
		return [Ruins.TRAPDOOR_FROM, Vector2.DOWN]
	if entry == "painting":  # Loaded from a save made at the painting
		return [SAVE_SPOT, Vector2.UP]
	if entry == "wake":  # Through the door at the end of the painted corridor
		_waking = true
		return [WAKE_HEAD, Vector2.DOWN]
	return [START_DOOR, Vector2.UP]


func _arrived() -> void:
	if _waking:
		await _wake_up()
		return
	if Game.flags.get("home_seen", false):
		return
	Game.flags["home_seen"] = true
	await Game.say("home_arrive")
	if _follower == null:
		return
	# Maria walks ahead up the hall to the dining table; the heroine follows her.
	_follower.following = false
	_follow_path(_follower, MARIA_LEADS, 70.0)
	await _wait(0.6)
	await _walk_path(_player, PLAYER_FOLLOWS, 70.0)
	while _maria_walking:
		await get_tree().process_frame
	_player.facing = Vector2.RIGHT
	_follower.facing = Vector2.LEFT
	await Game.say("home_tea")
	# She goes off to the kitchen and stays there. She's no longer in the party.
	Game.flags["maria_follows"] = false
	Game.flags["maria_in_kitchen"] = true
	_follower.talk_key = "home_maria_kitchen"
	await _walk_path(_follower, MARIA_TO_KITCHEN, 70.0)
	_follower.facing = Vector2.UP
	Game.toast("ไปนั่งรอที่โต๊ะทานข้าว", 3.0)


func _check_exits(p: Vector2) -> void:
	if STAIRS_TOP.has_point(p) and _player.moving and _player.facing == Vector2.UP:
		go_to(UPSTAIRS_SCENE, "house_entry", "downstairs")


func _on_look(id: String) -> void:
	if id == "frame_1":
		await _painting_save()
		return
	if id == "dining" and Game.flags.get("maria_in_kitchen", false) and not _sitting:
		_offer_seat()
		return
	if _ruins and _ruins.handles(id):
		_ruins.on_look(id)
		return
	super(id)


## The ruined house's events and movable furniture (see house_floor_1_ruins.gd).
func _add_ruins() -> void:
	_ruins = Ruins.new()
	add_child(_ruins)
	_ruins.setup(self, THIS_SCENE)


# --- The save point ---

func _draw() -> void:
	super()
	var r := Rect2(SAVE_PAINTING_RECT.position / ART_SCALE, SAVE_PAINTING_RECT.size / ART_SCALE)
	var ruined: bool = not Engine.is_editor_hint() and Game.flags.get("house_ruined", false)
	draw_rect(r.grow(1.5), Color("#3d281d"))
	draw_rect(r.grow(0.75), Color("#a8822e"))
	draw_texture_rect(SAVE_PAINTING, r, false, Color(0.75, 0.7, 0.75) if ruined else Color.WHITE)


## A save made here starts in this room, in front of the painting.
func _painting_save() -> void:
	await Game.say("ruin_painting" if Game.flags.get("house_ruined", false) else "home_painting")
	Game.flags["house_entry"] = "painting"
	await Game.offer_save(THIS_SCENE, "บ้านของลูน่า", "บันทึกเกมไหม?")
	Game.flags.erase("house_entry")


# --- Waking up ---

## After the painted corridor: Luna comes from the kitchen and wakes her. The house is
## normal again (as if none of it happened), but she still has the key. Luna joins again.
func _wake_up() -> void:
	_waking = false
	await _wait(1.5)
	await Game.say("home_wake_call")
	var luna := Follower.maria()
	luna.leader = _player
	luna.following = false
	luna.position = LUNA_COMES[0] / ART_SCALE
	add_child(luna)
	_follower = luna
	await _walk_path(luna, LUNA_COMES, 90.0)
	luna.facing = Vector2.RIGHT
	await _wait(0.3)
	await Game.say("home_wake_shake")
	_player.eyes_closed = false
	await _wait(1.0)
	await Game.say("home_wake_open")
	await Game.fade_out(0.5)
	_player.rotation = 0.0
	_player.pose = Actor.Pose.STAND
	_player.position = WAKE_STAND / ART_SCALE
	_player.facing = Vector2.LEFT
	_player.set_physics_process(true)
	_player.camera.reset_smoothing()
	await _wait(0.4)
	await Game.fade_in(0.5)
	await Game.say("home_wake_talk")
	Game.flags["maria_follows"] = true
	Game.flags["woke_up"] = true
	luna.talk_key = "maria_follow"
	luna.start_following()
	Game.toast("ลูน่าเข้าร่วมทีม    กด E เพื่อคุยกับเพื่อนร่วมทีม", 3.5)


# --- Sitting down ---

func _offer_seat() -> void:
	var pick := await Game.choose("นั่งรอที่โต๊ะไหม?", ["นั่ง", "ยังก่อน"], 1)
	if pick != 0:
		return
	Game.lock()
	await _player.walk_to(CHAIR_FRONT / ART_SCALE, 70.0)
	await _player.walk_to(CHAIR_SEAT / ART_SCALE, 40.0)
	_player.facing = Vector2.UP
	_player.set_physics_process(false)  # She stays on the chair.
	_sitting = true
	await Game.say("home_sit")
	await _tea_party()


func _stand_up() -> void:
	_sitting = false
	Game.lock()
	await _player.walk_to(CHAIR_FRONT / ART_SCALE, 50.0)
	_player.set_physics_process(true)
	Game.unlock()


# --- The tea party ---

## Maria brings tea and cake, they talk, then she asks QUESTIONS questions. Every answer is
## wrong: she slowly gets up, the screen goes black, she is beside her, and the screen goes red. The
## heroine doesn't die: it starts over at the next question, and the room gets worse each
## time. After the last one the house is old and falling apart, and she can walk around.
## (Game is locked the whole time.)
func _tea_party() -> void:
	_in_cutscene = true
	Game.flags["maria_in_kitchen"] = false
	if _follower == null:
		_spawn_kitchen_maria()
	_follower.following = false
	_start_camera()
	_make_fx()
	_tea = TeaTable.new()
	_tea.modulate.a = 0.0
	add_child(_tea)
	_shadow = _make_shadow()

	# Maria comes in from the kitchen with the tea and cake.
	await _wait(0.8)
	await _walk_path(_follower, MARIA_BRINGS_TEA, 60.0)
	_follower.facing = Vector2.LEFT
	await Game.say("home_tea_arrive")
	create_tween().tween_property(_tea, "modulate:a", 1.0, 0.8)
	await _wait(1.0)
	await _follower.walk_to(MARIA_SEAT / ART_SCALE, 50.0)
	_follower.facing = Vector2.DOWN
	await _wait(0.4)
	await Game.say("home_tea_talk")

	for n in range(1, QUESTIONS + 1):
		if n == 1:
			await _atmosphere(1, 3.0)  # The room slowly turns red while they talk
		await Game.say("home_q%d" % n)
		var lines := Game.get_lines("home_q%d" % n)
		await Game.choose(str(lines.back()).get_slice(": ", 1), Game.get_lines("home_q%d_options" % n))
		await Game.say("home_q%d_wrong" % n)
		await _maria_rises()
		await _stab()
		if n < QUESTIONS:
			# Back at the table as if nothing happened... but the room is worse.
			await _atmosphere(n + 1, 0.01)
			_reset_seats()
			await Game.fade_in(0.6)
			await Game.say("home_back_%d" % n)
	await _ruin()


func _start_camera() -> void:
	var main_cam := _player.camera
	_cam = Camera2D.new()
	_cam.limit_left = main_cam.limit_left
	_cam.limit_top = main_cam.limit_top
	_cam.limit_right = main_cam.limit_right
	_cam.limit_bottom = main_cam.limit_bottom
	_cam.zoom = main_cam.zoom
	_cam.position = main_cam.get_screen_center_position()
	add_child(_cam)
	_cam.make_current()
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_cam, "position", TABLE_VIEW / ART_SCALE, 1.2)
	tw.tween_property(_cam, "zoom", Vector2(3, 3), 1.2)


func _make_fx() -> void:
	_fx_layer = CanvasLayer.new()
	_fx_layer.layer = 80  # Over the world, under the fade, the side frame and the dialogue box
	add_child(_fx_layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = FX_SHADER
	_fx.shader = shader
	rect.material = _fx
	_fx_layer.add_child(rect)


## The black shadow that sits beside her in the last round. Hidden until then.
func _make_shadow() -> Npc:
	var s := Npc.new()
	s.dress_color = Color("#08080c")
	s.hair_color = Color("#040406")
	s.skin_color = Color("#101014")
	s.eye_color = Color("#d8d8e8")
	s.collision_layer = 0
	s.collision_mask = 0
	s.position = SHADOW_SEAT / ART_SCALE
	s.facing = Vector2.UP
	s.modulate.a = 0.0
	add_child(s)
	return s


## Changes the room to `stage` (1 = red, 2 = + blood, 3 = + rotten food, 4 = + the shadow).
func _atmosphere(stage: int, time: float) -> void:
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_fx, "shader_parameter/strength", WARP[stage], time)
	tw.tween_property(_fx, "shader_parameter/redness", REDNESS[stage], time)
	tw.tween_property(_fx, "shader_parameter/vignette", VIGNETTE[stage], time)
	tw.tween_property(_mood, "color", MOOD[stage], time)
	if stage >= 2:
		tw.tween_property(_tea, "blood", 1.0, time)
	if stage >= 3:
		tw.tween_property(_tea, "rot", 1.0, time)
	if stage >= 4:
		tw.tween_property(_shadow, "modulate:a", 0.85, time)
	await tw.finished
	_tea.queue_redraw()


## Maria slowly gets up from her chair.
func _maria_rises() -> void:
	_follower.eye_color = Color(0.05, 0.0, 0.02)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_follower, "position:y", _follower.position.y - 6.0, 2.5)
	await tw.finished
	await _wait(0.5)


## The screen goes black. When it comes back, she is standing right beside the heroine.
## The heroine turns... and the screen goes red at once (no knife shown). Ends on black.
func _stab() -> void:
	await Game.fade_out(0.5, Color.BLACK)
	_follower.position = MARIA_BESIDE / ART_SCALE
	_follower.facing = Vector2.LEFT
	await _wait(0.8)
	await Game.fade_in(0.3)
	await _wait(0.9)
	_player.facing = Vector2.RIGHT  # She turns... and Luna is right there
	_player.exclaim = true
	await _wait(0.5)
	_shake()
	await Game.fade_out(0.06, STAB_RED)
	await Game.say("home_stab")
	Game.set_black(Color.BLACK)
	_player.exclaim = false
	await _wait(1.2)

## Everyone back in their seats, as if nothing happened (done while the screen is black).
func _reset_seats() -> void:
	_follower.position = MARIA_SEAT / ART_SCALE
	_follower.facing = Vector2.DOWN
	_follower.eye_color = Color(0.12, 0.1, 0.12)
	_player.position = CHAIR_SEAT / ART_SCALE
	_player.facing = Vector2.UP


func _shake() -> void:
	var tw := create_tween()
	for i in 8:
		tw.tween_property(_cam, "offset", Vector2(randf_range(-4, 4), randf_range(-3, 3)), 0.03)
	tw.tween_property(_cam, "offset", Vector2.ZERO, 0.05)


## After the last question: the house is old and about to fall apart. Maria is gone.
func _ruin() -> void:
	await _wait(1.5)
	Game.flags["house_ruined"] = true
	Game.flags["tea_done"] = true
	_tea.queue_free()
	_shadow.queue_free()
	_follower.queue_free()
	_follower = null
	_fx_layer.queue_free()
	_mood.color = _mood_color()
	queue_redraw()  # Switches to the ruined picture
	_add_ruins()    # ...with the sofa, table, rug and the tub's red water on it
	_player.position = CHAIR_FRONT / ART_SCALE
	_player.facing = Vector2.DOWN
	_player.set_physics_process(true)
	_sitting = false
	_player.camera.make_current()
	_player.camera.reset_smoothing()
	_cam.queue_free()
	await Game.fade_in(2.0)
	await Game.say("home_ruined_wake")
	_in_cutscene = false
	Game.unlock()


# --- Helpers ---

## Walks `actor` through `points` (picture pixels), one after the other.
func _walk_path(actor: Actor, points: Array, speed: float) -> void:
	for p: Vector2 in points:
		await actor.walk_to(p / ART_SCALE, speed)


## Like _walk_path, but doesn't wait: _maria_walking is true until she gets there.
func _follow_path(actor: Actor, points: Array, speed: float) -> void:
	_maria_walking = true
	await _walk_path(actor, points, speed)
	_maria_walking = false


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

@tool
extends PictureLevel
## The painted corridor: where she ends up after taking the key in the basement (the way back
## is gone). A narrow hall that winds left and right, top to bottom, its walls lined with
## paintings. Something climbs out of one of them and she has to run (Shift).
##   - The chaser (Chaser) follows her through the halls (A* over FLOORS). Sometimes it sinks
##     away and climbs out of a painting AHEAD of her (AMBUSHES), so she has to take the
##     other way. Touching her = game over (try again starts the corridor over).
##   - Every painting she runs past falls off the wall and breaks (Painting).
##   - The world follows her mood: calm = cold and dim; the closer it gets, the redder and
##     darker it is, with a heartbeat (MOOD_SHADER, _fear).
##   - She hallucinates: more figures running after her (_ghosts), and a double image that
##     drifts the opposite way to where she runs (the shader's `ghost`).
##   - At the bottom, a door: a short cutscene, she throws herself through it, and wakes up
##     in the (normal) house: house_floor_1.gd, house_entry = "wake".
## The picture is drawn by assets/environments/painted_corridor/source/CorridorBuild.cs, which
## also prints FLOORS, FRAMES, DOOR and SOLIDS below.
## Dialogue: data/dialogue/painted_corridor.json.

const BG := preload("res://assets/environments/painted_corridor/painted_corridor.png")
const THIS_SCENE := "res://scenes/painted_corridor/painted_corridor.tscn"
const WAKE_SCENE := "res://scenes/house/house_floor_1.tscn"

## Made by CorridorBuild.cs. Floor, in tiles (TILE picture pixels).
const FLOORS := [
	Rect2i(2, 3, 21, 2),
	Rect2i(21, 3, 2, 8),
	Rect2i(4, 9, 19, 2),
	Rect2i(12, 9, 2, 8),
	Rect2i(2, 15, 22, 2),
	Rect2i(2, 15, 2, 10),
	Rect2i(22, 15, 2, 10),
	Rect2i(2, 23, 22, 2),
	Rect2i(12, 23, 2, 10),
	Rect2i(3, 31, 20, 2),
	Rect2i(3, 31, 2, 10),
	Rect2i(21, 31, 2, 10),
	Rect2i(3, 39, 20, 2),
]

## Made by CorridorBuild.cs. Where the paintings hang (picture pixels). "back" = on a wall
## face; "left" / "right" = on the side wall to the left / right of a hall going down.
const FRAMES := [
	{"side": "back", "rect": Rect2(87, 48, 42, 30)},
	{"side": "back", "rect": Rect2(162, 48, 57, 27)},
	{"side": "back", "rect": Rect2(243, 48, 51, 27)},
	{"side": "back", "rect": Rect2(321, 48, 54, 30)},
	{"side": "back", "rect": Rect2(411, 48, 42, 33)},
	{"side": "back", "rect": Rect2(492, 48, 57, 27)},
	{"side": "back", "rect": Rect2(582, 48, 39, 30)},
	{"side": "back", "rect": Rect2(666, 48, 42, 30)},
	{"side": "back", "rect": Rect2(750, 48, 51, 27)},
	{"side": "back", "rect": Rect2(159, 264, 45, 33)},
	{"side": "back", "rect": Rect2(237, 264, 57, 27)},
	{"side": "back", "rect": Rect2(327, 264, 51, 30)},
	{"side": "back", "rect": Rect2(411, 264, 57, 30)},
	{"side": "back", "rect": Rect2(498, 264, 57, 27)},
	{"side": "back", "rect": Rect2(591, 264, 57, 33)},
	{"side": "back", "rect": Rect2(678, 264, 57, 27)},
	{"side": "back", "rect": Rect2(87, 480, 54, 27)},
	{"side": "back", "rect": Rect2(174, 480, 39, 27)},
	{"side": "back", "rect": Rect2(249, 480, 45, 27)},
	{"side": "back", "rect": Rect2(339, 480, 51, 30)},
	{"side": "back", "rect": Rect2(519, 480, 51, 33)},
	{"side": "back", "rect": Rect2(603, 480, 57, 30)},
	{"side": "back", "rect": Rect2(699, 480, 48, 30)},
	{"side": "back", "rect": Rect2(774, 480, 57, 33)},
	{"side": "back", "rect": Rect2(159, 768, 54, 27)},
	{"side": "back", "rect": Rect2(237, 768, 48, 30)},
	{"side": "back", "rect": Rect2(309, 768, 51, 33)},
	{"side": "back", "rect": Rect2(402, 768, 45, 30)},
	{"side": "back", "rect": Rect2(489, 768, 39, 33)},
	{"side": "back", "rect": Rect2(567, 768, 54, 30)},
	{"side": "back", "rect": Rect2(651, 768, 48, 33)},
	{"side": "back", "rect": Rect2(729, 768, 45, 30)},
	{"side": "back", "rect": Rect2(123, 1056, 42, 27)},
	{"side": "back", "rect": Rect2(207, 1056, 48, 27)},
	{"side": "back", "rect": Rect2(285, 1056, 51, 33)},
	{"side": "back", "rect": Rect2(369, 1056, 51, 30)},
	{"side": "back", "rect": Rect2(519, 1056, 42, 33)},
	{"side": "back", "rect": Rect2(585, 1056, 39, 30)},
	{"side": "back", "rect": Rect2(660, 1056, 51, 33)},
	{"side": "back", "rect": Rect2(753, 1056, 45, 27)},
	{"side": "back", "rect": Rect2(195, 1344, 45, 30)},
	{"side": "back", "rect": Rect2(282, 1344, 57, 30)},
	{"side": "back", "rect": Rect2(363, 1344, 54, 30)},
	{"side": "back", "rect": Rect2(513, 1344, 42, 30)},
	{"side": "back", "rect": Rect2(582, 1344, 39, 27)},
	{"side": "back", "rect": Rect2(657, 1344, 54, 30)},
	{"side": "left", "rect": Rect2(60, 570, 12, 48)},
	{"side": "left", "rect": Rect2(60, 672, 12, 48)},
	{"side": "left", "rect": Rect2(60, 780, 12, 48)},
	{"side": "left", "rect": Rect2(96, 1146, 12, 48)},
	{"side": "left", "rect": Rect2(96, 1251, 12, 48)},
	{"side": "left", "rect": Rect2(96, 1353, 12, 48)},
	{"side": "left", "rect": Rect2(420, 930, 12, 48)},
	{"side": "left", "rect": Rect2(744, 1218, 12, 48)},
	{"side": "left", "rect": Rect2(780, 642, 12, 48)},
	{"side": "right", "rect": Rect2(144, 642, 12, 48)},
	{"side": "right", "rect": Rect2(180, 1218, 12, 48)},
	{"side": "right", "rect": Rect2(504, 930, 12, 48)},
	{"side": "right", "rect": Rect2(828, 138, 12, 48)},
	{"side": "right", "rect": Rect2(828, 228, 12, 48)},
	{"side": "right", "rect": Rect2(828, 1146, 12, 48)},
	{"side": "right", "rect": Rect2(828, 1254, 12, 48)},
	{"side": "right", "rect": Rect2(828, 1353, 12, 48)},
	{"side": "right", "rect": Rect2(864, 570, 12, 48)},
	{"side": "right", "rect": Rect2(864, 663, 12, 48)},
	{"side": "right", "rect": Rect2(864, 777, 12, 48)},
]

const DOOR := Rect2(441, 1335, 54, 69)

## Made by CorridorBuild.cs. Everything that isn't floor.
const SOLIDS := [
	Rect2(0, 0, 936, 108),  # Wall
	Rect2(0, 108, 72, 1440),  # Wall (2)
	Rect2(828, 108, 108, 432),  # Wall (3)
	Rect2(72, 180, 684, 144),  # Wall (4)
	Rect2(72, 324, 72, 216),  # Wall (5)
	Rect2(144, 396, 288, 144),  # Wall (6)
	Rect2(504, 396, 324, 144),  # Wall (7)
	Rect2(864, 540, 72, 1008),  # Wall (8)
	Rect2(144, 612, 648, 216),  # Wall (9)
	Rect2(72, 900, 360, 216),  # Wall (10)
	Rect2(504, 900, 360, 216),  # Wall (11)
	Rect2(72, 1116, 36, 432),  # Wall (12)
	Rect2(828, 1116, 36, 432),  # Wall (13)
	Rect2(180, 1188, 576, 216),  # Wall (14)
	Rect2(108, 1476, 720, 72),  # Wall (15)
]

const TILE := 36.0                    # Picture pixels per tile (FLOORS)
const MAP_TILES := Vector2i(26, 43)
const FACE_DROP := 30.0               # Game px from a back painting's top down to the floor

## The start (picture pixels).
const START := Vector2(96, 150)          # Facing right
const INTRO_WALK := Vector2(300, 150)    # She walks in this far...
const INTRO_PAINTING := Vector2(190, 60) # ...past this painting, which it climbs out of
const BACK_AWAY := Vector2(384, 150)     # She backs away to here
const BACK_AWAY_SPEED := 14.0

## Where it gets in front of her. Walking into `zone` (once): it sinks away and climbs out of
## the painting on the wall above one of `spots` (picked at random), ahead of her. `spots` are
## on the floor, where it ends up standing (picture pixels).
const AMBUSHES := [
	{"zone": Rect2(648, 324, 180, 72), "spots": [Vector2(190, 360)]},
	{"zone": Rect2(432, 468, 72, 72), "spots": [Vector2(200, 576), Vector2(720, 576)]},
	{"zone": Rect2(432, 1044, 72, 72), "spots": [Vector2(220, 1152), Vector2(690, 1152)]},
]

const DOOR_REACHED_Y := 1416.0            # Picture px: in the last hall = she sees the door
const DOOR_FRONT := Vector2(468, 1440)
const DOOR_IN := Vector2(468, 1396)

const CHASE_SPEED := 118.0   # Running is 150, walking 80: walking, it catches her
const CATCH_DISTANCE := 11.0
const CAUGHT_RED := Color(0.35, 0.0, 0.04)

## The world follows her mood: CALM_COLOR when it's far, FEAR_COLOR when it's close.
const CALM_COLOR := Color(0.62, 0.62, 0.78)
const FEAR_COLOR := Color(1.0, 0.6, 0.6)
const GHOST_DELAYS := [26, 44, 64]  # Physics frames behind her, for each phantom chaser
## The copies of her (see _update_decoys): how each one turns her running around.
## 0 = the opposite way, 1 = mirrored left/right, 2 = axes swapped (set in code).
const DECOY_MOVES := [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]
const DECOY_SPEED := [1.0, 0.95, 1.05]
const DECOY_CAMERA_DRIFT := 20.0  # How far (game px) the camera can drift toward the copies
## The camera is close in here (other levels: 2), so she only sees a little of the map at a
## time. Past SIGHT (game px) around her it fades to dark: the halls show up as she runs.
const CAMERA_ZOOM := 3.5
const SIGHT := 70.0
const SIGHT_DARK := 0.92  # How dark it gets past SIGHT (1 = black)

const MOOD_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float fear = 0.0;       // 0 = calm .. 1 = it's right behind her
uniform float pulse = 0.0;      // Heartbeat, 0..1
uniform vec2 ghost = vec2(0.0); // Where the double image is (screen UV offset)
uniform float ghost_amount = 0.0;
uniform vec2 center = vec2(0.5);  // Her position on screen (UV)
uniform float aspect = 1.78;      // Screen width / height
uniform float sight = 0.3;        // How far she can see (in screen heights)
uniform float sight_dark = 0.92;

void fragment() {
	vec2 uv = SCREEN_UV;
	float w = fear * fear;
	uv.x += sin(uv.y * 26.0 + TIME * 2.4) * 0.0022 * w;
	uv.y += cos(uv.x * 20.0 + TIME * 1.7) * 0.0016 * w;
	vec3 c = texture(screen_tex, uv).rgb;
	vec3 g = texture(screen_tex, uv - ghost).rgb;
	c = mix(c, max(c, g), ghost_amount);
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 calm = mix(c, vec3(l * 0.8, l * 0.86, l * 1.12), 0.4);
	vec3 red = vec3(l * 1.3 + c.r * 0.25, l * 0.28, l * 0.3);
	c = mix(calm, red, clamp(fear * 0.8 + pulse * 0.15, 0.0, 1.0));
	float d = distance(SCREEN_UV, vec2(0.5));
	c *= 1.0 - smoothstep(0.22 - fear * 0.08, 0.78, d) * (0.5 + fear * 0.4 + pulse * 0.15);
	c *= 1.0 + pulse * 0.08;
	// She only sees what's near her; the rest of the hall is lost in the dark.
	vec2 off = (SCREEN_UV - center) * vec2(aspect, 1.0);
	c *= 1.0 - smoothstep(sight * 0.55, sight, length(off)) * sight_dark;
	COLOR = vec4(c, 1.0);
}
"""


## A painting on the wall. Falls off and breaks (fall()). The chaser can climb out of one
## (empty = it's gone from the picture). Drawn in code, in blocks of P game pixels.
class Painting extends Node2D:
	enum Side { BACK, LEFT, RIGHT }
	enum Style { PORTRAIT, FIELD, EYE, SMEAR, VASE, FIGURE }
	const P := 1.5
	const DROP := 30.0  # = FACE_DROP
	const GOLD := [Color("#4a3010"), Color("#8a6424"), Color("#c89a40")]

	var side := Side.BACK
	var size := Vector2.ZERO
	var style := Style.PORTRAIT
	var fallen := false
	var empty := false
	var scratched := false
	var drop := 0.0:
		set(v):
			drop = v
			queue_redraw()
	var tilt := 0.0:
		set(v):
			tilt = v
			queue_redraw()
	var _broken := false
	var _shards: Array[Vector2] = []
	var _bg := Color.BLACK

	## Local rect of the frame while it hangs (the node sits on the floor line below it).
	func frame_rect() -> Rect2:
		match side:
			Side.BACK:
				return Rect2(0, -DROP, size.x, size.y)
			Side.LEFT:
				return Rect2(-size.x, -size.y, size.x, size.y)
			_:
				return Rect2(0, -size.y, size.x, size.y)

	## Where its middle is, in the level.
	func center() -> Vector2:
		return position + frame_rect().get_center()

	func setup(index: int) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = index * 7919 + 17
		style = rng.randi_range(0, Style.VASE) as Style
		scratched = rng.randf() < 0.25
		_bg = [Color("#2a3426"), Color("#3a2a1c"), Color("#22202e"), Color("#2e1a1c")][rng.randi_range(0, 3)]
		for i in 9:
			_shards.append(Vector2(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.5, 0.9)))

	func fall() -> void:
		if fallen:
			return
		fallen = true
		var tw := create_tween()
		tw.tween_property(self, "tilt", 0.08 if randf() < 0.5 else -0.08, 0.06)
		if side == Side.BACK:
			tw.tween_property(self, "drop", DROP + 3.0 - size.y, 0.26).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		else:
			tw.tween_property(self, "drop", 6.0, 0.12).set_ease(Tween.EASE_IN)
			tw.tween_property(self, "tilt", 1.3 if side == Side.LEFT else -1.3, 0.16).set_ease(Tween.EASE_IN)
		await tw.finished
		_broken = true
		queue_redraw()
		_burst()

	func _burst() -> void:
		var p := CPUParticles2D.new()
		p.one_shot = true
		p.emitting = true
		p.amount = 14
		p.lifetime = 0.45
		p.explosiveness = 1.0
		p.direction = Vector2.UP
		p.spread = 80.0
		p.initial_velocity_min = 25.0
		p.initial_velocity_max = 60.0
		p.gravity = Vector2(0, 220)
		p.scale_amount_min = 1.0
		p.scale_amount_max = 2.0
		p.color = Color("#dfe4ec")
		p.position = _broken_center()
		add_child(p)
		get_tree().create_timer(1.0).timeout.connect(p.queue_free)

	func _broken_center() -> Vector2:
		match side:
			Side.BACK:
				return Vector2(size.x / 2.0, 5)  # On the floor, just in front of the wall
			Side.LEFT:
				return Vector2(7, -2)
			_:
				return Vector2(-7, -2)

	func _draw() -> void:
		if _broken:
			_draw_broken()
			return
		var r := frame_rect()
		if side == Side.BACK and drop > 0.0:
			# The pale patch on the wallpaper where it hung.
			draw_rect(r.grow(-1.0), Color(0.5, 0.3, 0.32, 0.25))
		r.position.y += drop
		if side == Side.BACK:
			draw_set_transform(r.get_center(), tilt, Vector2.ONE)
			_draw_frame(Rect2(-r.size / 2.0, r.size))
		else:
			var pivot := Vector2(r.end.x if side == Side.LEFT else r.position.x, r.end.y)
			draw_set_transform(pivot, tilt, Vector2.ONE)
			_draw_side(Rect2(r.position - pivot, r.size))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_frame(r: Rect2) -> void:
		draw_rect(Rect2(r.position + Vector2(1, 2), r.size), Color(0, 0, 0, 0.35))  # Shadow on the wall
		draw_rect(r, GOLD[0])
		draw_rect(r.grow(-P * 0.5), GOLD[1])
		draw_rect(Rect2(r.position + Vector2(P * 0.5, P * 0.5), Vector2(r.size.x - P, P * 0.5)), GOLD[2])
		_draw_canvas(r.grow(-P * 1.5))

	func _draw_canvas(c: Rect2) -> void:
		draw_rect(c, _bg)
		var cw := c.size.x
		var ch := c.size.y
		var o := c.position
		match style:
			Style.PORTRAIT:
				var head := o + Vector2(cw * 0.5, ch * 0.38)
				draw_rect(Rect2(o + Vector2(cw * 0.22, ch * 0.66), Vector2(cw * 0.56, ch * 0.34)), Color("#3a1a22"))
				draw_circle(head + Vector2(0, -0.5), ch * 0.27, Color("#1a1210"))
				draw_circle(head + Vector2(0, 0.6), ch * 0.2, Color("#d8c8b8"))
				if scratched:
					draw_rect(Rect2(head + Vector2(-ch * 0.25, -ch * 0.06), Vector2(ch * 0.5, ch * 0.16)), Color("#0a0606"))
			Style.FIELD:
				draw_rect(Rect2(o, Vector2(cw, ch * 0.5)), Color("#5a6a8a"))
				draw_rect(Rect2(o + Vector2(0, ch * 0.3), Vector2(cw, ch * 0.2)), Color("#8a7a78"))
				draw_rect(Rect2(o + Vector2(0, ch * 0.5), Vector2(cw, ch * 0.5)), Color("#34502a"))
				for i in 7:
					draw_rect(Rect2(o + Vector2(fmod(i * 5.3, cw - 1.0), ch * 0.58 + fmod(i * 2.7, ch * 0.36)), Vector2(1, 1)), Color("#6aa0e0"))
				draw_rect(Rect2(o + Vector2(cw * 0.7, ch * 0.18), Vector2(1.5, ch * 0.4)), Color("#2a1a12"))
				draw_circle(o + Vector2(cw * 0.7 + 0.75, ch * 0.2), ch * 0.18, Color("#22381e"))
			Style.EYE:
				var e := o + Vector2(cw * 0.5, ch * 0.5)
				draw_circle(e, ch * 0.32, Color("#d8d4cc"))
				draw_circle(e, ch * 0.2, Color("#8a1018"))
				draw_circle(e, ch * 0.09, Color("#080404"))
				draw_rect(Rect2(e + Vector2(-ch * 0.34, -ch * 0.34), Vector2(ch * 0.68, ch * 0.12)), _bg)
			Style.SMEAR:
				for i in 4:
					var y := o.y + ch * (0.15 + i * 0.2)
					draw_line(Vector2(o.x + 1, y + 2), Vector2(o.x + cw - 1, y - 1), Color(0.55, 0.05, 0.08, 0.9), 1.5)
				draw_rect(Rect2(o + Vector2(cw * 0.4, ch * 0.3), Vector2(2, ch * 0.6)), Color("#3a0408"))
			Style.VASE:
				draw_rect(Rect2(o + Vector2(cw * 0.42, ch * 0.55), Vector2(cw * 0.16, ch * 0.4)), Color("#a8a49c"))
				for i in 5:
					draw_circle(o + Vector2(cw * (0.32 + i * 0.09), ch * (0.3 + 0.08 * (i % 2))), 1.2, Color("#5a8ad0"))
			Style.FIGURE:
				var f := o + Vector2(cw * 0.5, ch * 0.3)
				if empty:
					# It's gone: just its outline left on the canvas.
					draw_arc(f, ch * 0.17, 0, TAU, 12, Color(0.1, 0.08, 0.1), 1.0)
					draw_rect(Rect2(f + Vector2(-ch * 0.2, ch * 0.18), Vector2(ch * 0.4, ch * 0.5)), Color(0.1, 0.08, 0.1), false, 1.0)
				else:
					draw_rect(Rect2(f + Vector2(-ch * 0.22, ch * 0.16), Vector2(ch * 0.44, ch * 0.56)), Color("#3a0a12"))
					draw_circle(f, ch * 0.2, Color("#0a0608"))
					draw_circle(f + Vector2(0, 1), ch * 0.12, Color("#d0c8c8"))

	## Seen edge-on, on a side wall.
	func _draw_side(r: Rect2) -> void:
		draw_rect(r, GOLD[0])
		draw_rect(r.grow(-0.75), GOLD[1])
		draw_rect(Rect2(r.position.x + 1.5, r.position.y + 2, r.size.x - 3.0, r.size.y - 4.0), _bg.lightened(0.15))

	func _draw_broken() -> void:
		var c := _broken_center()
		var w := size.x if side == Side.BACK else 14.0
		var h := (size.y if side == Side.BACK else 9.0) * 0.55
		# The canvas lying face up, squashed (seen from above), a little crooked.
		draw_set_transform(c + Vector2(0, -h * 0.5), tilt * 0.6 + 0.12, Vector2(1, 0.55))
		var r := Rect2(-w / 2.0, -h / 0.55 / 2.0, w, h / 0.55)
		if side == Side.BACK:
			draw_rect(r.grow(-P * 1.5), _bg)
			_draw_canvas(r.grow(-P * 1.5))
		else:
			draw_rect(r.grow(-1.5), _bg.lightened(0.1))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# The frame, snapped into bars.
		var bar := Color(GOLD[1])
		draw_set_transform(c + Vector2(-w * 0.5, -h), -0.25, Vector2.ONE)
		draw_rect(Rect2(0, 0, w * 0.55, P), bar)
		draw_set_transform(c + Vector2(w * 0.1, 0.5), 0.15, Vector2.ONE)
		draw_rect(Rect2(0, 0, w * 0.5, P), bar)
		draw_set_transform(c + Vector2(w * 0.5 + 1.0, -h), 1.2, Vector2.ONE)
		draw_rect(Rect2(0, 0, h + 2.0, P), GOLD[0])
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# Broken glass.
		for s: Vector2 in _shards:
			draw_rect(Rect2(c + Vector2(s.x * (w + 6.0), s.y * 6.0 - 2.0), Vector2(1, 1)), Color(0.86, 0.9, 0.95, 0.8))


## The figure from the paintings. Follows her through the halls (A* over the floor tiles).
class Chaser extends Npc:
	signal caught

	var astar: AStarGrid2D
	var target: Actor
	var active := false
	var can_catch := true
	const CATCH := 11.0  # = CATCH_DISTANCE
	var speed := 118.0  # Set from CHASE_SPEED
	var _path := PackedVector2Array()
	var _repath := 0.0

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 0
		dress_color = Color("#3a0a12")
		hair_color = Color("#060406")
		skin_color = Color("#d0c8c8")
		eye_color = Color("#060404")
		hair_length = 22.0

	func _physics_process(delta: float) -> void:
		if not active or target == null or (Game.busy and can_catch):
			moving = false
			return
		var to_her := target.position - position
		if can_catch and to_her.length() < CATCH:
			active = false
			moving = false
			caught.emit()
			return
		_repath -= delta
		if _repath <= 0.0:
			_repath = 0.15
			_path = astar.get_point_path(_tile(position), _tile(target.position))
		var goal := target.position
		if _path.size() > 2:
			goal = _path[1]
			if position.distance_to(goal) < 3.0:
				_path.remove_at(0)
				goal = _path[1]
		var far := _path.size() > 14
		var step := (speed * (1.5 if far else 1.0)) * delta
		var to := goal - position
		if to.length() > 0.5:
			position += to.limit_length(step)
			facing = dir_to_facing(to)
			moving = true

	## The floor tile at `p`. If `p` is in a wall (it can stand right at a wall's foot), the
	## nearest floor tile: a path from a wall tile is empty, and it would walk through walls.
	func _tile(p: Vector2) -> Vector2i:
		var t := Vector2i(floori(p.x / astar.cell_size.x), floori(p.y / astar.cell_size.y))
		t = t.clamp(Vector2i.ZERO, astar.region.size - Vector2i.ONE)
		if not astar.is_point_solid(t):
			return t
		for r in range(1, 4):
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					var n := t + Vector2i(dx, dy)
					if astar.is_in_boundsv(n) and not astar.is_point_solid(n):
						return n
		return t


var _paintings: Array[Painting] = []
var _chaser: Chaser
var _ghosts: Array[Npc] = []
var _trail: Array[Vector2] = []  # Her recent positions (one per physics frame), newest last
var _astar: AStarGrid2D
var _fx: ShaderMaterial
var _chasing := false
var _over := false
var _ambushed := {}
var _fear := 0.0
var _beat := 0.0
var _ghost_offset := Vector2.ZERO
var _decoys: Array[Actor] = []
var _decoy_timers: Array[float] = []
var _cam: Camera2D


func _texture() -> Texture2D:
	return BG


func _solids() -> Array:
	return SOLIDS


func _dialogue_prefix() -> String:
	return "corridor_"


func _start() -> Array:
	Game.flags.erase("house_entry")
	if Game.flags.get("corridor_seen", false):  # Trying again: straight to where it comes out
		return [INTRO_WALK, Vector2.LEFT]
	return [START, Vector2.RIGHT]


func _mood_color() -> Color:
	return CALM_COLOR


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	_build_astar()
	for i in FRAMES.size():
		var f: Dictionary = FRAMES[i]
		var r: Rect2 = f["rect"]
		var p := Painting.new()
		p.size = r.size / ART_SCALE
		match f["side"]:
			"back":
				p.side = Painting.Side.BACK
				p.position = Vector2(r.position.x, r.position.y) / ART_SCALE + Vector2(0, FACE_DROP)
			"left":
				p.side = Painting.Side.LEFT
				p.position = Vector2(r.end.x, r.end.y) / ART_SCALE
			_:
				p.side = Painting.Side.RIGHT
				p.position = Vector2(r.position.x, r.end.y) / ART_SCALE
		p.setup(i)
		add_child(p)
		_paintings.append(p)
	var first := _nearest_painting(INTRO_PAINTING / ART_SCALE)
	if first:
		first.style = Painting.Style.FIGURE

	_chaser = Chaser.new()
	_chaser.speed = CHASE_SPEED
	_chaser.astar = _astar
	_chaser.target = _player
	_chaser.modulate.a = 0.0
	_chaser.caught.connect(_on_caught)
	add_child(_chaser)
	for i in GHOST_DELAYS.size():
		var g := Npc.new()
		g.collision_layer = 0
		g.collision_mask = 0
		g.dress_color = Color("#2a0810")
		g.hair_color = Color("#040304")
		g.skin_color = Color("#b8b0b4")
		g.hair_length = 22.0
		g.modulate.a = 0.0
		add_child(g)
		_ghosts.append(g)
	for i in DECOY_MOVES.size():
		var d := Actor.new()
		d.sprites = _player.sprites.duplicate()
		d.texture_filter = _player.texture_filter
		d.collision_layer = 0  # Walls stop her, nothing else
		d.collision_mask = 1
		d.modulate.a = 0.0
		d.position = _player.position
		add_child(d)
		_decoys.append(d)
		_decoy_timers.append(randf_range(0.5, 1.5))
	_make_fx()
	_player.camera.zoom = Vector2.ONE * CAMERA_ZOOM
	_player.set_camera_limits(Rect2(Vector2.ZERO, _size()))


func _build_astar() -> void:
	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(Vector2i.ZERO, MAP_TILES)
	_astar.cell_size = Vector2.ONE * TILE / ART_SCALE
	_astar.offset = _astar.cell_size / 2.0
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_astar.update()
	_astar.fill_solid_region(_astar.region, true)
	for r: Rect2i in FLOORS:
		_astar.fill_solid_region(r, false)


func _make_fx() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 80  # Over the world, under the fade, the side frame and the dialogue box
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = MOOD_SHADER
	_fx.shader = shader
	for param: String in ["fear", "pulse", "ghost_amount"]:
		_fx.set_shader_parameter(param, 0.0)
	_fx.set_shader_parameter("ghost", Vector2.ZERO)
	_fx.set_shader_parameter("sight_dark", SIGHT_DARK)
	rect.material = _fx
	layer.add_child(rect)


# --- Every frame ---

func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _fx == null:
		return
	_update_mood(delta)
	_update_ghosts()
	if not _chasing or Game.busy:
		return
	# The copies knock paintings down too, so a falling one doesn't give her away.
	var runners: Array[Vector2] = [_player.position]
	for d in _decoys:
		if d.modulate.a > 0.3:
			runners.append(d.position)
	for p in _paintings:
		if p.fallen:
			continue
		for at in runners:
			if _passing(p, at):
				p.fall()
				_shake(1.5)
				break
	var here := _player.position * ART_SCALE
	for i in AMBUSHES.size():
		if not _ambushed.has(i) and (AMBUSHES[i]["zone"] as Rect2).has_point(here):
			_ambushed[i] = true
			_ambush(AMBUSHES[i]["spots"])


func _physics_process(delta: float) -> void:
	super(delta)
	if Engine.is_editor_hint() or _player == null:
		return
	_trail.append(_player.position)
	if _trail.size() > 90:
		_trail.pop_front()
	_update_decoys(delta)


## The copies of her (hallucination): each runs the way she does, but turned around
## (DECOY_MOVES), sliding along the walls. Every so often one snaps back onto her and splits
## off again, so it's hard to tell which one is really her. More of them the more afraid she is.
## She flickers a little too, and the camera drifts toward the middle of them all.
func _update_decoys(delta: float) -> void:
	var count := 0
	if _chasing and not _over:
		count = 1 + int(_fear > 0.45) + int(_fear > 0.75)
	var v := _player.velocity
	var middle := _player.position
	var shown := 1
	for i in _decoys.size():
		var d := _decoys[i]
		if i >= count:
			d.modulate.a = move_toward(d.modulate.a, 0.0, delta * 3.0)
			d.moving = false
			if d.modulate.a <= 0.0:
				d.position = _player.position
			continue
		_decoy_timers[i] -= delta
		if _decoy_timers[i] <= 0.0:
			# Back onto her for a moment, then off again.
			_decoy_timers[i] = randf_range(1.3, 2.6)
			d.position = _player.position
			d.modulate.a = 0.35
		var m: Vector2 = DECOY_MOVES[i]
		var dv := Vector2(v.x * m.x, v.y * m.y)
		if i == 2:
			dv = Vector2(v.y, v.x)  # Swapped: she runs sideways, it runs up or down
		d.velocity = dv * DECOY_SPEED[i]
		d.move_and_slide()
		d.moving = d.velocity.length() > 1.0
		if d.moving:
			d.facing = Actor.dir_to_facing(d.velocity)
		else:
			d.facing = _player.facing
		d.exclaim = _player.exclaim
		var flicker := 0.78 + 0.2 * sin(_beat * 0.7 + i * 2.3)
		d.modulate.a = move_toward(d.modulate.a, flicker, delta * 2.0)
		middle += d.position
		shown += 1
	# The real one flickers as well, so she doesn't stand out.
	var real_a := 1.0
	if count > 0:
		real_a = 0.8 + 0.2 * sin(_beat * 0.6 + 1.0)
	if not _over:  # (Going through the door fades her out on its own)
		_player.modulate.a = move_toward(_player.modulate.a, real_a, delta * 2.0)
	# The camera drifts toward the middle of all of them.
	var drift := Vector2.ZERO
	if count > 0:
		drift = ((middle / shown) - _player.position).limit_length(DECOY_CAMERA_DRIFT)
	_player.camera.position = _player.camera.position.lerp(drift, minf(delta * 2.0, 1.0))


## Is someone at `me` running past `p` right now?
func _passing(p: Painting, me: Vector2) -> bool:
	if p.side == Painting.Side.BACK:
		return me.x > p.position.x - 2.0 and me.x < p.position.x + p.size.x + 2.0 \
			and me.y > p.position.y and me.y < p.position.y + 40.0
	var mid := p.position.y - p.size.y / 2.0
	return absf(me.y - mid) < 12.0 and absf(me.x - p.position.x) < 40.0


## Her mood colours the world: how close it is (fear), with a heartbeat that speeds up.
func _update_mood(delta: float) -> void:
	var target_fear := 0.0
	if _chaser.modulate.a > 0.5 or _chasing:
		var d := _chaser.position.distance_to(_player.position)
		target_fear = clampf(1.0 - (d - 20.0) / 170.0, 0.2, 1.0)
	_fear = move_toward(_fear, target_fear, delta * 0.8)
	_beat += delta * (1.0 + _fear * 1.8) * TAU
	var pulse := pow(maxf(sin(_beat), 0.0), 12.0) + 0.6 * pow(maxf(sin(_beat - 0.7), 0.0), 12.0)
	# The double image drifts away the opposite way to where she runs.
	var v := _player.velocity
	var want := Vector2.ZERO
	if v.length() > 1.0 and _chasing:
		want = -v.normalized() * (0.014 + 0.026 * _fear) * (0.75 + 0.25 * sin(_beat * 0.25))
		want.y *= 1.6  # Screen is wider than tall
	_ghost_offset = _ghost_offset.lerp(want, minf(delta * 3.0, 1.0))
	# Her light follows her on screen (the camera drifts and is held at the map edges).
	var view := get_viewport().get_visible_rect().size
	var on_screen := get_viewport().get_canvas_transform() * (_player.position + Vector2(0, -10))
	var zoom := get_viewport().get_canvas_transform().get_scale().y
	_fx.set_shader_parameter("center", on_screen / view)
	_fx.set_shader_parameter("aspect", view.x / view.y)
	_fx.set_shader_parameter("sight", SIGHT * zoom / view.y * (1.0 - 0.15 * _fear))
	_fx.set_shader_parameter("fear", _fear)
	_fx.set_shader_parameter("pulse", pulse * minf(_fear * 2.0, 1.0))
	_fx.set_shader_parameter("ghost", _ghost_offset)
	_fx.set_shader_parameter("ghost_amount", (0.35 + 0.3 * _fear) if _chasing else 0.0)
	_mood.color = CALM_COLOR.lerp(FEAR_COLOR, _fear)


## The figures she imagines running after her, along her own footsteps.
func _update_ghosts() -> void:
	for i in _ghosts.size():
		var g := _ghosts[i]
		var delay: int = GHOST_DELAYS[i]
		if not _chasing or _trail.size() <= delay:
			g.modulate.a = move_toward(g.modulate.a, 0.0, 0.05)
			g.moving = false
			continue
		var p := _trail[_trail.size() - 1 - delay]
		var before := _trail[maxi(_trail.size() - 4 - delay, 0)]
		var wobble := Vector2(sin(_beat * 0.5 + i * 2.0), cos(_beat * 0.4 + i)) * 3.0
		g.position = p + wobble
		g.moving = p.distance_to(before) > 0.5
		if g.moving:
			g.facing = Actor.dir_to_facing(p - before)
		# Flickers in and out; stronger the more afraid she is.
		var on := sin(_beat * 0.3 + i * 1.7) > -0.2 and randf() > 0.04
		g.modulate.a = move_toward(g.modulate.a, (0.2 + 0.3 * _fear) if on else 0.0, 0.08)


# --- Events ---

func _arrived() -> void:
	var first: bool = not Game.flags.get("corridor_seen", false)
	Game.flags["corridor_seen"] = true
	var painting := _nearest_painting(INTRO_PAINTING / ART_SCALE)
	if first:
		await Game.say("corridor_arrive")
		await _player.walk_to(INTRO_WALK / ART_SCALE, 40.0)
		await _wait(0.6)
		await Game.say("corridor_creak")
		_player.facing = Vector2.LEFT
		await _wait(0.5)
		await _emerge(painting, 1.6)
		_player.exclaim = true
		await Game.say("corridor_emerge")
		_player.exclaim = false
		# She backs away slowly, still facing it; it comes after her, just as slowly.
		_chaser.walk_to(_chaser.position + Vector2(BACK_AWAY.x - INTRO_WALK.x, 0) / ART_SCALE, BACK_AWAY_SPEED)
		await _back_away(BACK_AWAY / ART_SCALE, BACK_AWAY_SPEED)
		await Game.say("corridor_back")
		await Game.say("corridor_run")
		Game.toast("วิ่งหนี!   กด Shift ค้างไว้เพื่อวิ่ง", 3.0)
	else:
		await _emerge(painting, 0.8)
		_player.exclaim = true
		await _wait(0.6)
		_player.exclaim = false
		_player.facing = Vector2.RIGHT
	_chasing = true
	_chaser.active = true


## Moves her backwards to `to` (game px), still facing the way she was.
func _back_away(to: Vector2, speed: float) -> void:
	var was := _player.facing
	_player.set_physics_process(false)
	_player.moving = true
	var tw := create_tween()
	tw.tween_property(_player, "position", to, _player.position.distance_to(to) / speed)
	await tw.finished
	_player.facing = was
	_player.moving = false
	_player.set_physics_process(true)


## It climbs out of `p` and stands on the floor in front of it.
func _emerge(p: Painting, time: float, fallback := Vector2.ZERO) -> void:
	var out := fallback
	if p:
		p.style = Painting.Style.FIGURE
		p.empty = true
		p.queue_redraw()
		out = Vector2(p.position.x + p.size.x / 2.0, p.position.y)
	_chaser.position = out
	_chaser.facing = Vector2.DOWN
	_chaser.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_chaser, "modulate:a", 1.0, time * 0.7)
	tw.tween_property(_chaser, "position", out + Vector2(0, 12), time).set_trans(Tween.TRANS_SINE)
	_shake(1.0)
	await tw.finished


## It sinks away behind her and climbs out of a painting ahead of her.
func _ambush(spots: Array) -> void:
	_chaser.active = false
	var spot: Vector2 = spots[randi() % spots.size()] / ART_SCALE
	var tw := create_tween()
	tw.tween_property(_chaser, "modulate:a", 0.0, 0.25)
	await tw.finished
	var p := _nearest_painting(spot)
	# Only a painting on the wall right above that spot (not one in another hall).
	if p and (absf(p.center().x - spot.x) > 50.0 or spot.y < p.position.y or spot.y - p.position.y > 30.0):
		p = null
	_player.exclaim = true
	await _emerge(p, 0.7, spot - Vector2(0, 12))
	_player.exclaim = false
	if not _over and _chasing:
		_chaser.active = true


func _nearest_painting(at: Vector2) -> Painting:
	var best: Painting = null
	var best_d := INF
	for p in _paintings:
		if p.side != Painting.Side.BACK or p.fallen:
			continue
		var d := p.center().distance_to(at)
		if d < best_d:
			best = p
			best_d = d
	return best


func _on_caught() -> void:
	if _over:
		return
	_over = true
	_chasing = false
	Game.lock()
	_player.exclaim = true
	_shake(5.0)
	Game.game_over(THIS_SCENE, CAUGHT_RED)


## In the last hall: she sees the door and throws herself through it.
func _check_exits(p: Vector2) -> void:
	if _chasing and not _over and p.y >= DOOR_REACHED_Y:
		_through_the_door()


func _through_the_door() -> void:
	_over = true
	_chasing = false
	_chaser.can_catch = false  # It keeps coming, but it's too late
	Game.lock()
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
	var door := (DOOR.get_center() + Vector2(0, 30)) / ART_SCALE
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_cam, "position", door, 0.6)
	tw.tween_property(_cam, "zoom", Vector2.ONE * (CAMERA_ZOOM + 1.0), 0.6)
	_player.facing = Vector2.UP
	_player.exclaim = true
	await tw.finished
	await Game.say("corridor_door")
	_player.exclaim = false
	await _player.walk_to(Vector2(_player.position.x, DOOR_FRONT.y / ART_SCALE), 200.0)
	await _player.walk_to(DOOR_FRONT / ART_SCALE, 220.0)
	var dive := create_tween().set_parallel()
	dive.tween_property(_player, "position", DOOR_IN / ART_SCALE, 0.18)
	dive.tween_property(_player, "modulate:a", 0.0, 0.18)
	_player.moving = true
	await Game.fade_out(0.18, Color.WHITE)
	# Back in the house, as if none of it happened.
	Game.flags["house_ruined"] = false
	Game.flags["house_entry"] = "wake"
	Game.change_scene(WAKE_SCENE, 1.2, Color.BLACK)


func _shake(amount: float) -> void:
	var cam := _cam if _cam else _player.camera
	var tw := create_tween()
	for i in 6:
		tw.tween_property(cam, "offset", Vector2(randf_range(-amount, amount), randf_range(-amount, amount)), 0.03)
	tw.tween_property(cam, "offset", Vector2.ZERO, 0.05)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

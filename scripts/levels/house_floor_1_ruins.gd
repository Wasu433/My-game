extends Node
## The ruined ground floor's events (added by house_floor_1.gd once Game.flags["house_ruined"]):
##
## The hidden basement, step by step (each step is a short cutscene with the camera close in):
##   1. The coffee table: the rug under it bulges (rug_noticed). Push the table aside (table_moved).
##   2. Push the sofa aside (sofa_moved). (Either order.)
##   3. With both out of the way, roll up the rug (basement_found): a trapdoor in the floor.
##      It's stuck: it needs something to pry it open.
##   4. With the crowbar (item "ชะแลง"): pry it open (basement_open). Then inspecting it again
##      offers to go down (house_basement.gd: dark, a little light around her).
##
## The bathtub is full of red water (moving like real water: WATER_SHADER). Reaching in to pull
## the plug, something grabs her hand: mash Space to break free. Free = the water drains and
## the crowbar is lying at the bottom (tub_drained). Inspect the tub again to pick it up
## (crowbar_taken: it goes into the items). Not = pulled under, game over.
## At the stuck trapdoor she can use an item from her items: the crowbar pries it open.
##
## The sofa, table and rug are pictures cut out of the ruined floor by InteriorBuild.cs
## (RunLayers); the floor under them is house_floor_1_ruined_bare.png. Positions here are in
## picture pixels (the level is drawn at 1 / ART_SCALE).

const ART_SCALE := 2.0
const SOFA_TEX := "res://assets/environments/house_interior/house_floor_1_ruined_sofa.png"
const TABLE_TEX := "res://assets/environments/house_interior/house_floor_1_ruined_table.png"
const RUG_TEX := "res://assets/environments/house_interior/house_floor_1_ruined_rug.png"
const CROWBAR := "ชะแลง"
const BASEMENT_SCENE := "res://scenes/house/house_basement.tscn"

## Made by InteriorBuild.cs (RunLayers): where each cut-out piece sits in the picture.
const PIECES := {
	"sofa": Rect2(612, 408, 171, 54),
	"table": Rect2(654, 312, 87, 45),
	"rug": Rect2(588, 276, 216, 192),
}
## Their boxes in SOLIDS / LOOKS (house_floor_1.gd). In the ruined house these move with them.
const SOFA_SOLID := Rect2(612, 408, 168, 48)
const TABLE_SOLID := Rect2(654, 312, 84, 42)
const SOFA_LOOK := Rect2(600, 396, 192, 72)
const TABLE_LOOK := Rect2(648, 306, 96, 54)

## Pushing them aside.
const SOFA_SHIFT := Vector2(-192, 0)            # To the left, off the rug
const TABLE_SHIFT := Vector2(180, 0)            # To the right, off the rug
const SOFA_PUSH_FROM := Vector2(792, 432)       # She stands here (right of the sofa), facing left
const TABLE_PUSH_FROM := Vector2(636, 336)      # She stands here (left of the table), facing right
const PUSH_STEPS := 3                           # Shoves per push
const RUG_FROM := Vector2(696, 486)             # Below the rug, facing up; she follows the roll up
const ROLL_TIME := 3.0
const TRAPDOOR := Rect2(660, 348, 72, 54)       # In the floor, under the middle of the rug
const TRAPDOOR_FROM := Vector2(696, 426)        # Standing at it, facing up

## The tub.
const TUB_WATER := Rect2(411, 642, 108, 69)     # Inside the tub
const TUB_FRONT := Vector2(465, 744)            # Standing at the tub, facing it
const TUB_PULLED := Vector2(465, 724)           # Pulled right up against it
const STRUGGLE_START := 0.4                     # Her grip: 0 = drowned .. 1 = broke free
const STRUGGLE_PER_PRESS := 0.08                # Each Space press
const STRUGGLE_PULL := 0.2                      # Lost per second
const DRAIN_TIME := 4.0
const DROWN_RED := Color(0.25, 0.0, 0.03)

## Red water. The surface is worked out per art pixel (so it matches the pixel art), but it
## moves smoothly: slow swells, small ripples and light glinting off them. `churn` = something
## pulling under the surface (choppy, rings, bubbles). `level` 1 = full .. 0 = drained: the
## water pulls back toward the drain while it swirls (`swirl`).
const WATER_SHADER := """
shader_type canvas_item;
uniform float level = 1.0;
uniform float churn = 0.0;
uniform float swirl = 0.0;
uniform vec2 cells = vec2(36.0, 23.0);
uniform vec2 drain = vec2(0.5, 0.62);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float height(vec2 p, float t, vec2 mid) {
	float h = noise(p * 3.0 + vec2(t * 0.30, t * 0.17)) * 0.55;
	h += noise(p * 6.5 - vec2(t * 0.45, -t * 0.25)) * 0.3;
	h += sin(p.x * 7.0 + p.y * 3.0 + t * 1.4 + noise(p * 2.0 + t * 0.2) * 4.0) * 0.08;
	h += churn * (noise(p * 9.0 + vec2(t * 3.0, t * 2.3)) - 0.5) * 0.7;
	float r = length(p - mid);
	h += churn * sin(r * 30.0 - t * 12.0) * 0.12 * exp(-r * 2.5);
	return h;
}
void fragment() {
	vec2 cell = floor(UV * cells);
	vec2 uv = (cell + 0.5) / cells;
	float a = cells.x / cells.y;
	vec2 p = uv * vec2(a, 1.0);
	vec2 dp = drain * vec2(a, 1.0);
	float t = TIME;
	// Draining: the edge of the water pulls back toward the drain.
	float r = length(p - dp);
	float reach = level * (a + 0.5);
	float wob = noise(p * 4.0 + t) * 0.12;
	if (r > reach + wob - 0.05) {
		discard;
	}
	// Swirling round the drain while it empties.
	vec2 q = p - dp;
	float ang = swirl * (3.0 / (length(q) + 0.25) + t * 2.0);
	q = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang))) * q;
	vec2 ps = q + dp;
	vec2 mid = vec2(a * 0.5, 0.55);
	float e = 0.04;
	float h = height(ps, t, mid);
	float hx = height(ps + vec2(e, 0.0), t, mid) - h;
	float hy = height(ps + vec2(0.0, e), t, mid) - h;
	vec3 n = normalize(vec3(-hx / e * 0.15, -hy / e * 0.15, 1.0));
	vec3 l = normalize(vec3(-0.5, -0.7, 0.6));
	float diff = clamp(dot(n, l), 0.0, 1.0);
	float spec = pow(clamp(dot(reflect(-l, n), vec3(0.0, 0.0, 1.0)), 0.0, 1.0), 24.0);
	// A few flat tones, like the rest of the pixel art.
	vec3 deep = vec3(0.20, 0.01, 0.03);
	vec3 mid_c = vec3(0.38, 0.03, 0.06);
	vec3 lit = vec3(0.56, 0.07, 0.10);
	vec3 shine = vec3(0.92, 0.50, 0.50);
	vec3 col = deep;
	if (diff > 0.62) col = mid_c;
	if (diff > 0.80) col = lit;
	if (spec > 0.55) col = shine;
	// Darker against the tub's sides; a lighter rim where the water pulls back.
	if (cell.x < 1.0 || cell.y < 1.0 || cell.x > cells.x - 2.0 || cell.y > cells.y - 2.0) col *= 0.7;
	if (level < 1.0 && r > reach + wob - 0.12) col = mix(col, lit, 0.6);
	// Bubbles while something pulls.
	if (hash(cell + floor(t * 10.0)) > 1.0 - churn * 0.05) col = shine;
	COLOR = vec4(col, 0.96);
}
"""


## A cut-out piece of furniture (sofa or table). Its position is its bottom-left corner, so it
## sorts with the heroine by where it stands. Its solid box and inspect spot move with it.
class Piece extends Node2D:
	var texture: Texture2D

	func _draw() -> void:
		var size := texture.get_size() / 2.0
		draw_texture_rect(texture, Rect2(Vector2(0, -size.y), size), false)


## The rug, flat on the floor. `roll` 0..1: it rolls up from the bottom edge toward the top,
## leaving a rolled-up rug along the top edge.
class Rug extends Node2D:
	const C := 1.5  # One art pixel, in game pixels
	var texture: Texture2D
	var roll := 0.0:
		set(v):
			roll = v
			queue_redraw()

	func _draw() -> void:
		var size := texture.get_size() / 2.0
		var thick := lerpf(2.0, 7.0, roll) * C  # The roll gets fatter as it takes up more rug
		var flat := maxf(size.y * (1.0 - roll) - thick / 2.0, 0.0)
		if flat > 0.0:
			var src_h := flat / size.y * texture.get_size().y
			draw_texture_rect_region(texture, Rect2(0, 0, size.x, flat), Rect2(0, 0, texture.get_size().x, src_h))
		if roll <= 0.0:
			return
		# The roll: a tube lying across the rug, lit from above.
		var y := maxf(flat - thick / 2.0, 0.0)
		var shades := [Color("#6e5650"), Color("#584440"), Color("#463634"), Color("#2e2424")]
		var bands := int(thick / C)
		for i in bands:
			var c: Color = shades[mini(int(float(i) / bands * shades.size()), shades.size() - 1)]
			draw_rect(Rect2(0, y + i * C, size.x, C), c)
		for x in range(0, int(size.x / C), 5):  # The rug's pattern showing on the roll
			draw_rect(Rect2(x * C, y + C, C, C), Color("#7e6858"))
		draw_rect(Rect2(0, y + thick, size.x, C), Color(0, 0, 0, 0.35))  # Its shadow


## The trapdoor: a wooden hatch with an iron ring, or (open) the hatch flipped back and dark
## steps going down.
class TrapDoor extends Node2D:
	const C := 1.5
	var size := Vector2.ZERO  # Game pixels
	var open := false:
		set(v):
			open = v
			queue_redraw()

	func _draw() -> void:
		var cols := int(size.x / C)
		var rows := int(size.y / C)
		if not open:
			_hatch(0.0, rows, false)
			var mid := Vector2(floorf(cols / 2.0), floorf(rows / 2.0))
			for p: Vector2 in [Vector2(-1, -1), Vector2(0, -1), Vector2(-2, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(0, 1)]:
				draw_rect(Rect2((mid + p) * C, Vector2(C, C)), Color("#7a7e86"))
			return
		# The hole: steps going down into the dark.
		for y in rows:
			var dark := clampf(float(y) / rows * 1.4, 0.0, 1.0)
			for x in cols:
				var c := Color("#2a1a12").lerp(Color("#020102"), dark)
				if y % 4 == 3:
					c = c.darkened(0.5)  # Edge of a step
				if x == 0 or x == cols - 1 or y == rows - 1:
					c = Color("#140c08")
				draw_rect(Rect2(x * C, y * C, C, C), c)
		# The hatch, flipped back onto the floor above the hole (its underside, lighter wood).
		var lid := int(rows * 0.6)
		_hatch(-lid * C, lid, true)

	func _hatch(top: float, rows: int, underside: bool) -> void:
		var cols := int(size.x / C)
		for y in rows:
			for x in cols:
				var c := Color("#2a1a12") if (x + 1) % 5 == 0 else Color("#3d281d")
				if underside:
					c = c.lightened(0.15)
				if x == 0 or y == 0 or x == cols - 1 or y == rows - 1:
					c = Color("#140c08")
				draw_rect(Rect2(x * C, top + y * C, C, C), c)


## What's at the bottom of the tub: the crowbar, and the drain.
class TubBottom extends Node2D:
	const C := 1.5
	var crowbar := true:
		set(v):
			crowbar = v
			queue_redraw()

	func _draw() -> void:
		# The drain, where the plug was.
		_px(17, 14, Color("#1a1418")); _px(18, 14, Color("#1a1418"))
		_px(17, 15, Color("#3a3438")); _px(18, 15, Color("#3a3438"))
		if not crowbar:
			return
		# A crowbar lying across the bottom, rusted red, with its hooked end on the right.
		for i in 21:
			var x := 6 + i
			var y := 16 - int(i * 0.33)
			_px(x, y, Color("#3a3640"))
			_px(x, y - 1, Color("#6a6670") if i % 3 != 0 else Color("#6a2a20"))
		_px(27, 9, Color("#3a3640")); _px(28, 8, Color("#3a3640")); _px(28, 7, Color("#6a6670"))
		_px(27, 6, Color("#6a6670")); _px(26, 6, Color("#3a3640"))
		_px(5, 17, Color("#3a3640")); _px(5, 16, Color("#6a6670"))  # The flat end

	func _px(x: float, y: float, c: Color) -> void:
		draw_rect(Rect2(x * C, y * C, C, C), c)


var level: PictureLevel
var this_scene := ""
var _player: Player
var _sofa: Piece
var _table: Piece
var _rug: Rug
var _rug_look: Interactable
var _trapdoor: TrapDoor
var _trapdoor_look: Interactable
var _hole: StaticBody2D
var _water: ColorRect
var _water_fx: ShaderMaterial
var _tub_bottom: TubBottom
var _floor: Node2D   # Things flat on the floor: always drawn under everything else
var _cam: Camera2D


## Builds the pieces where they are now (pushed or not). Call after the level is ready.
func setup(p_level: PictureLevel, p_this_scene: String) -> void:
	level = p_level
	this_scene = p_this_scene
	_player = level._player
	if Game.has_item(CROWBAR):  # Saves from before crowbar_taken existed
		Game.flags["crowbar_taken"] = true
	level.remove_solid(SOFA_SOLID)
	level.remove_solid(TABLE_SOLID)
	level.remove_look("sofa")
	level.remove_look("table")

	# Floor layer (trapdoor, rug): drawn right after the level's own picture and before anyone
	# standing on the floor. The level's own drawing is y-sorted along with its children (at
	# y = 0), so this layer sorts at a tiny y just after it and its contents are moved back.
	var sorter := Node2D.new()
	sorter.position.y = 0.01
	level.add_child(sorter)
	_floor = Node2D.new()
	_floor.position.y = -0.01
	sorter.add_child(_floor)

	_trapdoor = TrapDoor.new()
	_trapdoor.position = TRAPDOOR.position / ART_SCALE
	_trapdoor.size = TRAPDOOR.size / ART_SCALE
	_trapdoor.open = Game.flags.get("basement_open", false)
	_floor.add_child(_trapdoor)
	if Game.flags.get("basement_found", false):
		_add_trapdoor_look()
	if Game.flags.get("basement_open", false):
		_add_hole()

	_rug = Rug.new()
	_rug.texture = load(RUG_TEX)
	_rug.position = PIECES["rug"].position / ART_SCALE
	_rug.roll = 1.0 if Game.flags.get("basement_found", false) else 0.0
	_floor.add_child(_rug)

	var table_shift: Vector2 = TABLE_SHIFT if Game.flags.get("table_moved", false) else Vector2.ZERO
	_table = _make_piece(TABLE_TEX, "table", TABLE_SOLID, TABLE_LOOK, table_shift)
	var sofa_shift: Vector2 = SOFA_SHIFT if Game.flags.get("sofa_moved", false) else Vector2.ZERO
	_sofa = _make_piece(SOFA_TEX, "sofa", SOFA_SOLID, SOFA_LOOK, sofa_shift)
	_update_rug_look()

	if not Game.flags.get("crowbar_taken", false):
		_tub_bottom = TubBottom.new()
		_tub_bottom.position = TUB_WATER.position / ART_SCALE
		level.add_child(_tub_bottom)
	if not Game.flags.get("tub_drained", false):
		var holder := Node2D.new()  # Same sort spot as the tub bottom, added after: drawn over it
		holder.position = TUB_WATER.position / ART_SCALE
		level.add_child(holder)
		_water = ColorRect.new()
		_water.size = TUB_WATER.size / ART_SCALE
		_water.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_water_fx = ShaderMaterial.new()
		var shader := Shader.new()
		shader.code = WATER_SHADER
		_water_fx.shader = shader
		_water_fx.set_shader_parameter("cells", TUB_WATER.size / 3.0)
		# Set every value that gets tweened: a tween can't start from a shader parameter
		# that was never set (it reads back as null).
		_water_fx.set_shader_parameter("level", 1.0)
		_water_fx.set_shader_parameter("churn", 0.0)
		_water_fx.set_shader_parameter("swirl", 0.0)
		_water.material = _water_fx
		holder.add_child(_water)


## True if this script handles inspecting `id` right now.
func handles(id: String) -> bool:
	match id:
		"table":
			return not Game.flags.get("table_moved", false)
		"sofa":
			return not Game.flags.get("sofa_moved", false) and Game.flags.get("rug_noticed", false)
		"rug", "trapdoor":
			return true
		"tub":
			return not Game.flags.get("crowbar_taken", false)
	return false


func on_look(id: String) -> void:
	match id:
		"table":
			await _on_table()
		"sofa":
			await _on_sofa()
		"rug":
			await _on_rug()
		"trapdoor":
			await _on_trapdoor()
		"tub":
			await _on_tub()


# --- The basement ---

func _on_table() -> void:
	if not Game.flags.get("rug_noticed", false):
		await Game.say("ruin_table_rug")
		Game.flags["rug_noticed"] = true
	if await Game.choose("ดันโต๊ะออกไปไหม?", ["ดัน", "ยังก่อน"], 1) != 0:
		return
	await _push(_table, TABLE_PUSH_FROM, Vector2.RIGHT, TABLE_SHIFT)
	Game.flags["table_moved"] = true
	await _after_push("ruin_table_pushed")


func _on_sofa() -> void:
	if await Game.choose("ดันโซฟาออกไปไหม?", ["ดัน", "ยังก่อน"], 1) != 0:
		return
	await _push(_sofa, SOFA_PUSH_FROM, Vector2.LEFT, SOFA_SHIFT)
	Game.flags["sofa_moved"] = true
	await _after_push("ruin_sofa_pushed")


func _after_push(key: String) -> void:
	await Game.say(key)
	_update_rug_look()
	if Game.flags.get("table_moved", false) and Game.flags.get("sofa_moved", false):
		await Game.say("ruin_rug_clear")


## Cutscene: she pushes `piece` by `shift` (picture px) in a few hard shoves.
func _push(piece: Piece, from: Vector2, facing: Vector2, shift: Vector2) -> void:
	Game.lock()
	var size: Vector2 = piece.texture.get_size() / 2.0
	var middle := piece.position + Vector2(size.x / 2.0, -size.y / 2.0)
	await _cg_in(middle + shift / ART_SCALE / 2.0)
	await _player.walk_to(from / ART_SCALE, 60.0)
	_player.facing = facing
	await Game.say("ruin_push")
	var step := shift / ART_SCALE / PUSH_STEPS
	for i in PUSH_STEPS:
		var time := 0.6
		var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(piece, "position", piece.position + step, time)
		_player.walk_to(_player.position + step, step.length() / time)
		_player.facing = facing
		_dust(piece.position + Vector2(size.x / 2.0, 0), size.x)
		_shake(1.5)
		await tw.finished
		await _wait(0.35)
	# A step back so she's clear of it.
	await _player.walk_to(_player.position - facing * 10.0, 50.0)
	_player.facing = facing
	await _cg_out()
	Game.unlock()


func _on_rug() -> void:
	if Game.flags.get("basement_found", false):
		return
	if await Game.choose("ม้วนพรมขึ้นไหม?", ["ม้วน", "ยังก่อน"], 1) != 0:
		return
	Game.lock()
	var rug_rect: Rect2 = PIECES["rug"]
	await _cg_in(rug_rect.get_center() / ART_SCALE)
	await _player.walk_to(RUG_FROM / ART_SCALE, 60.0)
	_player.facing = Vector2.UP
	await Game.say("ruin_rug_roll")
	# The rug rolls up from her end; she follows the roll up as she pushes it.
	var top := rug_rect.position.y + 30.0
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_rug, "roll", 1.0, ROLL_TIME)
	tw.tween_property(_player, "position:y", top / ART_SCALE + 12.0, ROLL_TIME)
	_player.set_physics_process(false)
	_player.moving = true
	_dust(Vector2(rug_rect.get_center().x, rug_rect.end.y) / ART_SCALE, rug_rect.size.x / ART_SCALE)
	await tw.finished
	_player.moving = false
	_player.set_physics_process(true)
	_dust(Vector2(rug_rect.get_center().x, top) / ART_SCALE, rug_rect.size.x / ART_SCALE)
	Game.flags["basement_found"] = true
	_update_rug_look()
	_add_trapdoor_look()
	await _wait(0.4)
	# She turns round and steps back down to look at what was under it.
	await _player.walk_to(TRAPDOOR_FROM / ART_SCALE, 50.0)
	_player.facing = Vector2.UP
	await Game.say("ruin_trapdoor_found")
	await _cg_out()
	Game.unlock()


func _on_trapdoor() -> void:
	if Game.flags.get("basement_open", false):
		await Game.say("ruin_trapdoor")
		if await Game.choose("ลงไปข้างล่างไหม?", ["ลงไป", "ยังก่อน"], 1) == 0:
			level.go_to(BASEMENT_SCENE, "house_entry", "trapdoor")
		return
	await Game.say("ruin_trapdoor_stuck")
	# Use something from her items on it.
	var items: Array = Game.flags.get("items", [])
	if items.is_empty():
		return
	var options := items.duplicate()
	options.append("ไม่ใช้")
	var pick := await Game.choose("ใช้ไอเทมกับประตูไหม?", options, options.size() - 1)
	if pick < 0 or pick >= items.size():
		return
	if items[pick] != CROWBAR:
		await Game.say("ruin_item_wrong")
		return
	Game.lock()
	await _cg_in(TRAPDOOR.get_center() / ART_SCALE)
	await _player.walk_to(TRAPDOOR_FROM / ART_SCALE, 60.0)
	_player.facing = Vector2.UP
	await Game.say("ruin_trapdoor_pry")
	for i in 3:
		_shake(1.2 + i)
		await _wait(0.7)
	_shake(4.0)
	_dust(TRAPDOOR.get_center() / ART_SCALE, TRAPDOOR.size.x / ART_SCALE)
	_trapdoor.open = true
	Game.flags["basement_open"] = true
	_add_hole()
	await _wait(0.6)
	await Game.say("ruin_trapdoor_open")
	await _cg_out()
	Game.unlock()


func _make_piece(tex_path: String, id: String, solid: Rect2, look_rect: Rect2, shift: Vector2) -> Piece:
	var piece := Piece.new()
	piece.texture = load(tex_path)
	var r: Rect2 = PIECES[id]
	var bottom_left := Vector2(r.position.x, r.end.y)
	piece.position = (bottom_left + shift) / ART_SCALE
	level.add_child(piece)
	# Solid box and inspect spot, relative to the piece's bottom-left corner.
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = solid.size / ART_SCALE
	shape.shape = box
	shape.position = (solid.get_center() - bottom_left) / ART_SCALE
	body.add_child(shape)
	piece.add_child(body)
	var look := Interactable.new(id, Rect2((look_rect.position - bottom_left) / ART_SCALE, look_rect.size / ART_SCALE))
	look.interacted.connect(level._on_look)
	piece.add_child(look)
	return piece


## The rug can be rolled up once the sofa and the table are both off it.
func _update_rug_look() -> void:
	var can_roll: bool = Game.flags.get("table_moved", false) and Game.flags.get("sofa_moved", false) \
			and not Game.flags.get("basement_found", false)
	if can_roll and _rug_look == null:
		var r: Rect2 = PIECES["rug"]
		_rug_look = Interactable.new("rug", Rect2(r.position / ART_SCALE, r.size / ART_SCALE))
		_rug_look.interacted.connect(level._on_look)
		level.add_child(_rug_look)
	elif not can_roll and _rug_look != null:
		_rug_look.queue_free()
		_rug_look = null


func _add_trapdoor_look() -> void:
	if _trapdoor_look:
		return
	_trapdoor_look = Interactable.new("trapdoor", Rect2(TRAPDOOR.position / ART_SCALE, TRAPDOOR.size / ART_SCALE))
	_trapdoor_look.interacted.connect(level._on_look)
	level.add_child(_trapdoor_look)


## Once open, the hole can't be walked into.
func _add_hole() -> void:
	if _hole:
		return
	_hole = StaticBody2D.new()
	_hole.position = TRAPDOOR.get_center() / ART_SCALE
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = TRAPDOOR.size / ART_SCALE
	shape.shape = box
	_hole.add_child(shape)
	level.add_child(_hole)


# --- The tub ---

func _on_tub() -> void:
	if Game.flags.get("tub_drained", false):
		await _take_crowbar()
		return
	await Game.say("ruin_tub_water")
	if await Game.choose("ล้วงมือลงไปดึงจุกอ่างไหม?", ["ดึง", "ไม่ดีกว่า"], 1) != 0:
		return
	Game.lock()
	await _player.walk_to(TUB_FRONT / ART_SCALE, 50.0)
	_player.facing = Vector2.UP
	_player.set_physics_process(false)  # Moved by hand while she's pulled in
	await Game.say("ruin_tub_pull")
	_player.exclaim = true
	if await _tub_struggle():
		_player.exclaim = false
		_player.set_physics_process(true)
		await _player.walk_to(TUB_FRONT / ART_SCALE, 80.0)
		_player.facing = Vector2.UP
		await Game.say("ruin_tub_free")
		# The water swirls down the drain... and there's something at the bottom.
		var tw := create_tween().set_parallel()
		tw.tween_property(_water_fx, "shader_parameter/swirl", 1.0, 1.0)
		tw.tween_property(_water_fx, "shader_parameter/level", 0.0, DRAIN_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		await tw.finished
		_water.get_parent().queue_free()
		_water = null
		Game.flags["tub_drained"] = true
		await Game.say("ruin_tub_drained")
		Game.unlock()
	else:
		await Game.fade_out(0.5, DROWN_RED)
		await Game.say("ruin_tub_drown")
		Game.flags["house_entry"] = "tub"
		Game.game_over(this_scene, DROWN_RED)


## The empty tub: the crowbar at the bottom. Pick it up -> into her items.
func _take_crowbar() -> void:
	await Game.say("ruin_tub_crowbar_see")
	if await Game.choose("หยิบชะแลงไหม?", ["หยิบ", "ไม่หยิบ"], 1) != 0:
		return
	_tub_bottom.crowbar = false
	Game.flags["crowbar_taken"] = true
	Game.give_item(CROWBAR)
	await Game.say("ruin_tub_crowbar")


## Something pulls her hand down into the water; mash Space to break free.
## Returns true if she broke free, false if she was pulled under.
func _tub_struggle() -> bool:
	var layer := CanvasLayer.new()
	layer.layer = 85
	level.add_child(layer)
	var bar := StruggleBar.new()
	layer.add_child(bar)
	var grip := STRUGGLE_START
	var shake := 0.0
	while grip > 0.0 and grip < 1.0:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		grip -= STRUGGLE_PULL * delta
		if Input.is_action_just_pressed("struggle"):
			grip += STRUGGLE_PER_PRESS
			shake = 1.0
		shake = maxf(shake - delta * 6.0, 0.0)
		bar.value = grip
		_water_fx.set_shader_parameter("churn", 1.0 - grip * 0.6)
		# The weaker her grip, the closer she's dragged to the water.
		var at := TUB_PULLED.lerp(TUB_FRONT, clampf(grip, 0.0, 1.0)) / ART_SCALE
		_player.position = at + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake
	layer.queue_free()
	_water_fx.set_shader_parameter("churn", 0.0)
	return grip >= 1.0


## A bar at the bottom of the screen while she struggles: "กด SPACE รัว ๆ", and how free she is.
class StruggleBar extends Control:
	var value := 0.0

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var label := Game.make_label("กด SPACE รัว ๆ เพื่อขัดขืน!", 26, Color("#f4d0d4"))
		label.theme = Game.theme
		label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		label.offset_top = -125.0
		label.offset_bottom = -85.0
		add_child(label)

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var w := 360.0
		var r := Rect2(size.x / 2.0 - w / 2.0, size.y - 70.0, w, 18.0)
		draw_rect(r.grow(3.0), Color(0.85, 0.8, 0.9))
		draw_rect(r, Color(0.08, 0.0, 0.02))
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(value, 0.0, 1.0), r.size.y)), Color("#c83040"))


# --- Cutscene helpers ---

## The camera moves in close on `focus` (game pixels).
func _cg_in(focus: Vector2, zoom := 3.0) -> void:
	var main_cam: Camera2D = _player.camera
	_cam = Camera2D.new()
	_cam.limit_left = main_cam.limit_left
	_cam.limit_top = main_cam.limit_top
	_cam.limit_right = main_cam.limit_right
	_cam.limit_bottom = main_cam.limit_bottom
	_cam.zoom = main_cam.zoom
	_cam.position = main_cam.get_screen_center_position()
	level.add_child(_cam)
	_cam.make_current()
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_cam, "position", focus, 1.0)
	tw.tween_property(_cam, "zoom", Vector2(zoom, zoom), 1.0)
	await tw.finished


## Back to the normal camera on the heroine.
func _cg_out() -> void:
	var main_cam: Camera2D = _player.camera
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_cam, "position", main_cam.get_screen_center_position(), 0.8)
	tw.tween_property(_cam, "zoom", main_cam.zoom, 0.8)
	await tw.finished
	main_cam.make_current()
	main_cam.reset_smoothing()
	_cam.queue_free()
	_cam = null


func _shake(strength: float) -> void:
	if _cam == null:
		return
	var tw := create_tween()
	for i in 6:
		tw.tween_property(_cam, "offset", Vector2(randf_range(-1, 1), randf_range(-0.6, 0.6)) * strength, 0.03)
	tw.tween_property(_cam, "offset", Vector2.ZERO, 0.05)


## A puff of dust along a line `width` wide, centred on `at` (game pixels).
func _dust(at: Vector2, width: float) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.z_index = 1
	p.one_shot = true
	p.amount = 18
	p.lifetime = 0.9
	p.explosiveness = 0.85
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(width / 2.0, 1.5)
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 12.0
	p.gravity = Vector2(0, -4)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var fade := Gradient.new()
	fade.set_color(0, Color(0.75, 0.7, 0.62, 0.7))
	fade.set_color(1, Color(0.75, 0.7, 0.62, 0.0))
	p.color_ramp = fade
	level.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

class_name Actor
extends CharacterBody2D
## Base for every walking character (player and NPCs).
## Draws a placeholder girl in code so the demo runs without art.
## Swap _draw() for a Sprite2D / AnimatedSprite2D once real sprites exist.

var dress_color := Color("#5b7bd5")
var hair_color := Color("#3b2a22")
var skin_color := Color("#f1d2b6")
var eye_color := Color(0.12, 0.1, 0.12)
## Two-piece outfit (shirt + skirt). When false, the whole body uses dress_color.
var two_piece := false
var shirt_color := Color.WHITE
var skirt_color := Color("#b8323f")
## Socks on the lower legs. Alpha 0 = bare legs.
var sock_color := Color(0, 0, 0, 0)
## How far the long hair hangs down her back (pixels).
var hair_length := 12.0
## Real art, keyed by facing (Vector2.DOWN/UP/LEFT/RIGHT). When set, it replaces
## the code drawing in every pose.
var sprites: Dictionary[Vector2, Texture2D] = {}
## Front sprite with closed eyes (sleeping, blinking). Optional.
var sprite_eyes_closed: Texture2D
## World size the sprite is drawn at (textures are stored larger for sharpness).
var sprite_scale := 0.25
## Where her head (eye line) is in the sprite, as a fraction of its height from the top.
## In bed the node's origin is her head, so this lines the sprite up with it.
var sprite_head_y := 0.4

enum Pose { STAND, LIE, SIT }

var facing := Vector2.DOWN
var moving := false
## LIE and SIT are for cutscenes in bed. In those poses the node's origin is the
## center of her head (not her feet).
var pose := Pose.STAND
var eyes_closed := false
## Shows a "!" above her head (for surprise reactions in cutscenes).
var exclaim := false
var _anim := 0.0


func _init() -> void:
	collision_layer = 4  # Actors
	collision_mask = 1   # World
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, 8)
	shape.shape = rect
	shape.position = Vector2(0, -4)
	add_child(shape)


## Walks straight to `target` with the walk animation, ignoring walls (for cutscenes).
## Her own movement (player input, chasing, following) is paused until she gets there.
func walk_to(target: Vector2, speed := 70.0) -> void:
	var delta := target - position
	if delta.length() < 1.0:
		return
	var was_processing := is_physics_processing()
	set_physics_process(false)
	velocity = Vector2.ZERO
	facing = dir_to_facing(delta)
	moving = true
	var tw := create_tween()
	tw.tween_property(self, "position", target, delta.length() / speed)
	await tw.finished
	moving = false
	set_physics_process(was_processing)


func _process(delta: float) -> void:
	if moving:
		_anim += delta * 10.0
	else:
		_anim = 0.0
	queue_redraw()


## Turns any direction into one of the 4 facing directions.
static func dir_to_facing(v: Vector2) -> Vector2:
	if absf(v.x) > absf(v.y):
		return Vector2(signf(v.x), 0)
	if v.y != 0.0:
		return Vector2(0, signf(v.y))
	return Vector2.DOWN


func _draw() -> void:
	if not sprites.is_empty() and pose != Pose.STAND:
		_draw_sprite_in_bed()
		return
	match pose:
		Pose.LIE:
			_draw_lying()
			return
		Pose.SIT:
			_draw_sitting()
			return

	if sprites.has(facing):
		_draw_sprite(sprites[facing])
		return

	var step := sin(_anim)
	var bob := -absf(step) * 1.5 if moving else 0.0
	var lift := step * 2.0 if moving else 0.0
	var top := -26.0 + bob

	# Shadow
	draw_set_transform(Vector2(0, -1), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 8.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Legs
	var leg := skin_color.darkened(0.15)
	for l: Vector2 in [Vector2(-4, -7 - maxf(lift, 0.0)), Vector2(1, -7 - maxf(-lift, 0.0))]:
		draw_rect(Rect2(l, Vector2(3, 6)), leg)
		if sock_color.a > 0.0:
			draw_rect(Rect2(l + Vector2(0, 3), Vector2(3, 3)), sock_color)

	# Long hair hanging behind
	var hair_w: float = 14.0 if hair_length > 12.0 else 12.0
	draw_rect(Rect2(-hair_w / 2.0, top + 2, hair_w, hair_length), hair_color)

	# Body and arms
	if two_piece:
		draw_colored_polygon(PackedVector2Array([  # Shirt
			Vector2(-4, top + 9), Vector2(4, top + 9),
			Vector2(5, top + 15), Vector2(-5, top + 15),
		]), shirt_color)
		draw_colored_polygon(PackedVector2Array([  # Pleated skirt
			Vector2(-5, top + 15), Vector2(5, top + 15),
			Vector2(8, -5 + bob), Vector2(-8, -5 + bob),
		]), skirt_color)
		var pleat := skirt_color.darkened(0.3)
		for x: float in [-3.0, 0.0, 3.0]:
			draw_line(Vector2(x, top + 16), Vector2(x * 1.6, -5 + bob), pleat, 1.0)
		var sleeve := shirt_color.darkened(0.08)
		draw_rect(Rect2(-7, top + 10, 2, 4), sleeve)
		draw_rect(Rect2(5, top + 10, 2, 4), sleeve)
		draw_rect(Rect2(-7, top + 14, 2, 3), skin_color)  # Hands
		draw_rect(Rect2(5, top + 14, 2, 3), skin_color)
	else:
		draw_colored_polygon(PackedVector2Array([
			Vector2(-4, top + 9), Vector2(4, top + 9),
			Vector2(8, -5 + bob), Vector2(-8, -5 + bob),
		]), dress_color)
		draw_rect(Rect2(-7, top + 10, 2, 7), skin_color)
		draw_rect(Rect2(5, top + 10, 2, 7), skin_color)

	_draw_head(Vector2(0, top + 4))
	if exclaim:
		_draw_exclaim(Vector2(0, top - 6))


## Draws a standing sprite with its feet on the origin. There are no walk-cycle
## frames yet, so walking is faked with a small hop and a side-to-side sway.
func _draw_sprite(tex: Texture2D) -> void:
	var step := sin(_anim)
	var bob := -absf(step) * 2.0 if moving else 0.0
	var sway := step * 0.06 if moving else 0.0
	var size := tex.get_size() * sprite_scale

	# Shadow (shrinks a little while she is in the air)
	var shadow := 1.0 + bob * 0.05
	draw_set_transform(Vector2(0, -1), 0.0, Vector2(1.1 * shadow, 0.4 * shadow))
	draw_circle(Vector2.ZERO, 8.0, Color(0, 0, 0, 0.3))

	draw_set_transform(Vector2(0, bob), sway, Vector2.ONE)
	draw_texture_rect(tex, Rect2(Vector2(-size.x / 2.0, -size.y), size), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if exclaim:
		_draw_exclaim(Vector2(0, -size.y - 4 + bob))


## LIE / SIT with real art: the whole sprite on top of the bed, no covers.
## Lying always faces up (front sprite); sitting uses her current facing.
## Origin = center of her head (same as the code-drawn bed poses).
func _draw_sprite_in_bed() -> void:
	var dir := Vector2.DOWN if pose == Pose.LIE else facing
	var tex: Texture2D = sprites.get(dir, sprites.values()[0])
	if eyes_closed and dir == Vector2.DOWN and sprite_eyes_closed != null:
		tex = sprite_eyes_closed
	var size := tex.get_size() * sprite_scale
	draw_texture_rect(tex, Rect2(Vector2(-size.x / 2.0, -size.y * sprite_head_y), size), false)


## A small speech bubble with "!" in it, centered on `at`.
func _draw_exclaim(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-4, -8), Vector2(8, 11)), Color.WHITE)
	draw_rect(Rect2(at + Vector2(-4, -8), Vector2(8, 11)), Color(0.15, 0.1, 0.15), false, 1.0)
	draw_rect(Rect2(at + Vector2(-1, -6), Vector2(2, 5)), Color("#d23a3a"))
	draw_rect(Rect2(at + Vector2(-1, 0), Vector2(2, 2)), Color("#d23a3a"))


func _draw_head(head: Vector2) -> void:
	draw_circle(head, 6.5, hair_color)
	if facing == Vector2.UP:
		return
	draw_circle(head + Vector2(facing.x * 2.0, 1.5), 5.0, skin_color)
	var eyes: Array[float] = [-3.0, 1.5]
	if facing.x != 0.0:
		eyes = [facing.x * 3.0 - 0.75]
	for x: float in eyes:
		if eyes_closed:
			draw_rect(Rect2(head.x + x - 0.25, head.y + 2, 2, 1), eye_color)
		else:
			draw_rect(Rect2(head.x + x, head.y + 1, 1.5, 2), eye_color)
	draw_rect(Rect2(head.x - 6, head.y - 6, 12, 4), hair_color)  # Bangs


## Seen from above, lying on her back on top of the bed, arms at her sides.
func _draw_lying() -> void:
	draw_rect(Rect2(-8, 0, 16, 9), hair_color)  # Hair spread on the pillow
	if two_piece:
		draw_colored_polygon(PackedVector2Array([   # Shirt
			Vector2(-6, 6), Vector2(6, 6), Vector2(6, 17), Vector2(-6, 17),
		]), shirt_color)
		draw_colored_polygon(PackedVector2Array([   # Skirt
			Vector2(-6, 17), Vector2(6, 17), Vector2(8, 27), Vector2(-8, 27),
		]), skirt_color)
		var sleeve := shirt_color.darkened(0.08)
		draw_rect(Rect2(-9, 8, 3, 8), sleeve)
		draw_rect(Rect2(6, 8, 3, 8), sleeve)
		draw_rect(Rect2(-9, 16, 3, 6), skin_color)  # Hands
		draw_rect(Rect2(6, 16, 3, 6), skin_color)
	else:
		draw_colored_polygon(PackedVector2Array([   # Dress
			Vector2(-6, 6), Vector2(6, 6), Vector2(7, 27), Vector2(-7, 27),
		]), dress_color)
		draw_rect(Rect2(-9, 8, 3, 14), skin_color)  # Arms
		draw_rect(Rect2(6, 8, 3, 14), skin_color)
	_draw_legs(27.0, 13.0)
	_draw_head(Vector2.ZERO)


## Sitting up in bed, legs stretched out in front of her.
func _draw_sitting() -> void:
	draw_rect(Rect2(-6, -2, 12, 12), hair_color)
	var top_col: Color = shirt_color if two_piece else dress_color
	var lap_col: Color = skirt_color if two_piece else dress_color.darkened(0.1)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-4, 5), Vector2(4, 5), Vector2(8, 17), Vector2(-8, 17),
	]), top_col)
	draw_rect(Rect2(-8, 16, 16, 6), lap_col)  # Skirt over her lap
	_draw_legs(22.0, 11.0)
	if two_piece:
		draw_rect(Rect2(-7, 6, 2, 5), top_col.darkened(0.08))  # Sleeves
		draw_rect(Rect2(5, 6, 2, 5), top_col.darkened(0.08))
		draw_rect(Rect2(-7, 11, 2, 4), skin_color)
		draw_rect(Rect2(5, 11, 2, 4), skin_color)
	else:
		draw_rect(Rect2(-7, 6, 2, 9), skin_color)
		draw_rect(Rect2(5, 6, 2, 9), skin_color)
	_draw_head(Vector2.ZERO)


## Two legs pointing down the bed, starting at `top`.
func _draw_legs(top: float, length: float) -> void:
	draw_rect(Rect2(-5, top, 4, length), skin_color)
	draw_rect(Rect2(1, top, 4, length), skin_color)
	if sock_color.a > 0.0:
		draw_rect(Rect2(-5, top + length - 5, 4, 5), sock_color)  # Socks
		draw_rect(Rect2(1, top + length - 5, 4, 5), sock_color)
	else:
		draw_rect(Rect2(-5, top + length - 2, 4, 2), skin_color.darkened(0.15))  # Feet
		draw_rect(Rect2(1, top + length - 2, 4, 2), skin_color.darkened(0.15))

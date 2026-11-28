class_name Actor
extends CharacterBody2D
## Base for every walking character (player and NPCs).
## Draws a placeholder girl in code so the demo runs without art.
## Swap _draw() for a Sprite2D / AnimatedSprite2D once real sprites exist.

var dress_color := Color("#5b7bd5")
var hair_color := Color("#3b2a22")
var skin_color := Color("#f1d2b6")
var eye_color := Color(0.12, 0.1, 0.12)

enum Pose { STAND, LIE, SIT }

var facing := Vector2.DOWN
var moving := false
## LIE and SIT are for cutscenes in bed. In those poses the node's origin is the
## center of her head (not her feet), and a blanket covers her body.
var pose := Pose.STAND
var eyes_closed := false
var blanket_color := Color("#6c5a9c")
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
	match pose:
		Pose.LIE:
			_draw_lying()
			return
		Pose.SIT:
			_draw_sitting()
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
	draw_rect(Rect2(-4, -7 - maxf(lift, 0.0), 3, 6), leg)
	draw_rect(Rect2(1, -7 - maxf(-lift, 0.0), 3, 6), leg)

	# Long hair hanging behind
	draw_rect(Rect2(-6, top + 2, 12, 12), hair_color)

	# Dress and arms
	draw_colored_polygon(PackedVector2Array([
		Vector2(-4, top + 9), Vector2(4, top + 9),
		Vector2(8, -5 + bob), Vector2(-8, -5 + bob),
	]), dress_color)
	draw_rect(Rect2(-7, top + 10, 2, 7), skin_color)
	draw_rect(Rect2(5, top + 10, 2, 7), skin_color)

	_draw_head(Vector2(0, top + 4))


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


## Seen from above, lying on her back with the blanket pulled up to her shoulders.
func _draw_lying() -> void:
	draw_rect(Rect2(-8, 0, 16, 9), hair_color)  # Hair spread on the pillow
	_draw_blanket(7.0, 44.0)
	draw_rect(Rect2(-9, 9, 3, 6), skin_color)   # Hands resting on the blanket
	draw_rect(Rect2(6, 9, 3, 6), skin_color)
	_draw_head(Vector2.ZERO)


## Sitting up in bed, blanket over her legs.
func _draw_sitting() -> void:
	draw_rect(Rect2(-6, -2, 12, 12), hair_color)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-4, 5), Vector2(4, 5), Vector2(8, 17), Vector2(-8, 17),
	]), dress_color)
	_draw_blanket(15.0, 34.0)
	draw_rect(Rect2(-7, 6, 2, 9), skin_color)
	draw_rect(Rect2(5, 6, 2, 9), skin_color)
	_draw_head(Vector2.ZERO)


func _draw_blanket(top: float, length: float) -> void:
	draw_rect(Rect2(-11, top, 22, length), blanket_color.lightened(0.12))  # Body under the blanket
	draw_rect(Rect2(-11, top, 22, 3), Color("#e6dfd2"))                    # Folded sheet edge

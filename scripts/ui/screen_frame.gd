class_name ScreenFrame
extends Control
## Plain black side borders drawn over the game, like the framed screens of RPG Maker horror games.
##
## To use your own art instead, put a vertical strip image at assets/ui/frame_side.png:
## it is scaled to WIDTH, tiled downwards, and mirrored for the right side.

const WIDTH := 130.0
const TEXTURE_PATH := "res://assets/ui/frame_side.png"
const BG := Color.BLACK

var _texture: Texture2D


func _ready() -> void:
	resized.connect(queue_redraw)
	visibility_changed.connect(queue_redraw)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if ResourceLoader.exists(TEXTURE_PATH):
		_texture = load(TEXTURE_PATH) as Texture2D
	queue_redraw.call_deferred()


func _draw() -> void:
	if size.y < 8.0:
		return  # Not laid out yet
	_draw_side(Rect2(0, 0, WIDTH, size.y), false)
	_draw_side(Rect2(size.x - WIDTH, 0, WIDTH, size.y), true)


func _draw_side(r: Rect2, mirror: bool) -> void:
	draw_rect(r, BG)

	if _texture:
		var s := r.size.x / _texture.get_width()
		var origin := Vector2(r.end.x if mirror else r.position.x, 0)
		draw_set_transform(origin, 0.0, Vector2(-s if mirror else s, s))
		draw_texture_rect(_texture, Rect2(0, 0, _texture.get_width(), r.size.y / s), true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Soft shadow from the frame onto the game
	for i in 8:
		var x := r.end.x + i * 3.0 if not mirror else r.position.x - (i + 1) * 3.0
		draw_rect(Rect2(x, 0, 3, r.size.y), Color(BG, 0.8 - i * 0.1))

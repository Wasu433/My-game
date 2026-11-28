class_name Interactable
extends Area2D
## Something the player can inspect. It only emits `interacted(id)`;
## the level script decides what happens.

signal interacted(id: String)

var id := ""
var enabled := true


## `rect` is in the parent's coordinates.
func _init(p_id := "", rect := Rect2()) -> void:
	id = p_id
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	if rect.size != Vector2.ZERO:
		position = rect.get_center()
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = rect.size
		shape.shape = box
		add_child(shape)


func interact() -> void:
	interacted.emit(id)

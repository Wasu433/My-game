class_name Npc
extends Actor
## NPC that can walk to a point (for cutscenes) or chase a target.

signal caught_target

var chase_target: Node2D
var chase_speed := 125.0
## If the target gets this far away, the chaser speeds up so the pressure never drops.
var catch_up_distance := 320.0


func _physics_process(_delta: float) -> void:
	if chase_target == null:
		return
	var to := chase_target.global_position - global_position
	if to.length() < 14.0:
		stop_chase()
		caught_target.emit()
		return
	var speed := chase_speed * (1.6 if to.length() > catch_up_distance else 1.0)
	velocity = to.normalized() * speed
	move_and_slide()
	facing = dir_to_facing(to)
	moving = true


func stop_chase() -> void:
	chase_target = null
	moving = false
	velocity = Vector2.ZERO


## Walks straight to `target` (ignores walls; use it for cutscenes).
func walk_to(target: Vector2, speed := 70.0) -> void:
	var delta := target - position
	if delta.length() < 1.0:
		return
	facing = dir_to_facing(delta)
	moving = true
	var tw := create_tween()
	tw.tween_property(self, "position", target, delta.length() / speed)
	await tw.finished
	moving = false

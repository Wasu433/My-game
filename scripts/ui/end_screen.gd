extends Control
## "End of demo" screen. Press Z / Enter to go back to the title.

const TITLE_SCENE := "res://scenes/ui/title.tscn"

var _prompt: Label
var _can_continue := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Game.theme
	Game.frame.visible = false

	var bg := ColorRect.new()
	bg.color = Color("#08070a")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	box.add_child(Game.make_label("จบ Demo", 48, Color("#efe6f5")))
	box.add_child(Game.make_label("THE LAST CANVAS", 22, Color("#8f8299")))
	box.add_child(Control.new())
	box.add_child(Game.make_label("ขอบคุณที่เล่นนะ", 24, Color("#f0c8d0")))
	_prompt = Game.make_label("กด Z หรือ Enter เพื่อกลับหน้าแรก", 18, Color("#8f8299"))
	_prompt.modulate.a = 0.0
	box.add_child(_prompt)

	await Game.fade_in(1.5)
	await get_tree().create_timer(1.0).timeout
	_can_continue = true


func _process(_delta: float) -> void:
	if _can_continue:
		_prompt.modulate.a = 0.4 + 0.6 * absf(sin(Time.get_ticks_msec() / 500.0))


func _unhandled_input(event: InputEvent) -> void:
	if _can_continue and event.is_action_pressed("interact"):
		_can_continue = false
		Game.flags.clear()
		Game.change_scene(TITLE_SCENE, 1.0)

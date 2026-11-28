extends Control
## Title screen. Press Z / Enter to start.

const FIRST_SCENE := "res://scenes/bedroom/bedroom.tscn"

var _prompt: Label
var _started := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Game.theme
	Game.frame.visible = false

	var bg := ColorRect.new()
	bg.color = Color("#120e16")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	box.add_child(Game.make_label("THE LAST CANVAS", 56, Color("#efe6f5")))
	box.add_child(Game.make_label("Demo · Arc 1", 20, Color("#8f8299")))
	box.add_child(Control.new())
	_prompt = Game.make_label("กด Z หรือ Enter เพื่อเริ่ม", 22, Color("#f0c8d0"))
	box.add_child(_prompt)

	var controls := Game.make_label("ลูกศร / WASD = เดิน    Shift = วิ่ง    Z / Enter / Space = ตรวจสอบ, คุย", 16, Color("#6f6478"))
	controls.anchor_left = 0.0
	controls.anchor_right = 1.0
	controls.anchor_top = 1.0
	controls.anchor_bottom = 1.0
	controls.offset_top = -48
	controls.offset_bottom = -16
	add_child(controls)

	Game.fade_in(0.8)


func _process(_delta: float) -> void:
	_prompt.modulate.a = 0.4 + 0.6 * absf(sin(Time.get_ticks_msec() / 500.0))


func _unhandled_input(event: InputEvent) -> void:
	if _started or Game.busy:
		return
	if event.is_action_pressed("interact"):
		_started = true
		Game.flags.clear()
		Game.change_scene(FIRST_SCENE, 1.0)

extends Control
## Game over screen. "ลองอีกครั้ง" goes back to Game.flags["retry_scene"] (set by whatever killed
## her; Game.flags is kept as it was, so she starts that scene again). "กลับหน้าแรก" goes to the title.

const TITLE_SCENE := "res://scenes/ui/title.tscn"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Game.theme
	Game.frame.visible = false

	var bg := ColorRect.new()
	bg.color = Color("#0a0204")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	box.add_child(Game.make_label("GAME OVER", 52, Color("#b0202c")))
	box.add_child(Game.make_label("THE LAST CANVAS", 22, Color("#6a5a60")))

	await Game.fade_in(1.5)
	await get_tree().create_timer(0.8).timeout
	var retry := str(Game.flags.get("retry_scene", ""))
	var can_retry := retry != "" and ResourceLoader.exists(retry)
	var rows := [{"text": "ลองอีกครั้ง", "enabled": can_retry}, {"text": "กลับหน้าแรก", "enabled": true}]
	var pick := -1
	while pick < 0:  # X / Esc doesn't close it
		pick = await Game.menu("", rows, 0 if can_retry else 1)
	Game.flags.erase("retry_scene")
	if pick == 0 and can_retry:
		Game.change_scene(retry, 1.0)
	else:
		Game.flags.clear()
		Game.change_scene(TITLE_SCENE, 1.0)

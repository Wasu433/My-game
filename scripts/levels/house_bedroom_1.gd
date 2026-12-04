@tool
extends PictureLevel
## Upstairs in the wooden house: the big bedroom, on its own map. The way out is the gap in the
## bottom wall, back to the corridor (house_floor_2), in front of this room's door.
## The picture is drawn by assets/environments/house_interior/source/InteriorBuild.cs, which
## also prints SOLIDS and LOOKS below (paste them in again after changing the picture).
## Dialogue: data/dialogue/house.json ("home_" + id).

const BG := preload("res://assets/environments/house_interior/house_bedroom_1.png")
## The same place gone old and about to fall apart (after the tea party: Game.flags["house_ruined"]).
const BG_RUINED := preload("res://assets/environments/house_interior/house_bedroom_1_ruined.png")
const CORRIDOR_SCENE := "res://scenes/house/house_floor_2.tscn"

## Made by InteriorBuild.cs. Walls, the void and furniture, cut into boxes.
const SOLIDS := [
	Rect2(0, 0, 600, 120),  # Wall / furniture
	Rect2(0, 120, 72, 390),  # Wall / furniture (2)
	Rect2(90, 120, 120, 156),  # Wall / furniture (3)
	Rect2(216, 120, 36, 36),  # Wall / furniture (4)
	Rect2(384, 120, 102, 48),  # Wall / furniture (5)
	Rect2(528, 120, 72, 390),  # Wall / furniture (6)
	Rect2(372, 312, 138, 78),  # Wall / furniture (7)
	Rect2(72, 444, 192, 66),  # Wall / furniture (8)
	Rect2(336, 444, 192, 66),  # Wall / furniture (9)
]

const LOOKS := {
	"window_3": Rect2(162, 90, 84, 48),
	"frame_3": Rect2(270, 90, 48, 48),
	"bigbed": Rect2(84, 120, 132, 168),
	"nightstand": Rect2(210, 114, 48, 54),
	"wardrobe": Rect2(378, 114, 114, 66),
	"desk": Rect2(366, 300, 150, 96),
}

## Picture pixels.
const DOOR_X := Vector2(264, 336)    # Walking out of the bottom here = back to the corridor
const START := Vector2(300, 420)    # Where she comes in, facing up


func _texture() -> Texture2D:
	return BG_RUINED if not Engine.is_editor_hint() and Game.flags.get("house_ruined", false) else BG


func _solids() -> Array:
	return SOLIDS


func _looks() -> Dictionary:
	return LOOKS


func _dialogue_prefix() -> String:
	return "home_"


## In the ruined house, "ruin_" lines are used where they exist.
func _alt_prefix() -> String:
	return "ruin_" if Game.flags.get("house_ruined", false) else ""


func _start() -> Array:
	return [START, Vector2.UP]


func _check_exits(p: Vector2) -> void:
	if p.y > BG.get_height() - EXIT_MARGIN * ART_SCALE and p.x >= DOOR_X.x and p.x <= DOOR_X.y:
		go_to(CORRIDOR_SCENE, "house_entry", "bedroom_1")

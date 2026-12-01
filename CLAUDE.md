# THE LAST CANVAS

Godot 4.7 project (GL Compatibility renderer), written in GDScript.

An RPG Maker-style horror game: top-down 2D, 4-direction movement, exploration, dialogue and chase sequences. The heroine is an art student who feels nobody values her work. She gets pulled into places she once painted.

**Current scope: Demo (Arc 1) only.** It covers the bedroom, then the flower field, then meeting one NPC. The other scenes (sea, university, art gallery, train station) are not designed yet, so don't build them. Story and demo breakdown: [docs/story.md](docs/story.md).

## Folder structure

| Folder | What goes in it |
|---|---|
| `assets/characters/` | Character sprites and animations |
| `assets/environments/` | Backgrounds, tilesets and props |
| `assets/artworks/` | The in-game artworks and paintings |
| `assets/audio/` | Music and sound effects |
| `assets/ui/` | UI images, icons and fonts |
| `scenes/player/` | Player scene (`.tscn`) |
| `scenes/bedroom/` | Bedroom level |
| `scenes/flower_field/` | Flower field level |
| `scenes/flower_garden/` | Flower garden (after Maria: the field's right edge leads to the garden's left entrance. The bottom exit is closed for now) |
| `scenes/wooden_house/` | Yard with the wooden cabin (through the garden's top exit) |
| `scenes/house/` | Inside the cabin: `house_floor_1` (hall, living room, kitchen, bathroom), `house_floor_2` (upstairs corridor only) and its rooms, each on its own map: `house_bedroom_1`, `house_bathroom_2`, `house_bedroom_2` |
| `scenes/npcs/` | NPC scenes |
| `scenes/ui/` | Menus, HUD and dialogue box |
| `scripts/player/` | Player movement and control |
| `scripts/interaction/` | Interacting with objects and NPCs |
| `scripts/dialogue/` | Dialogue system |
| `scripts/systems/` | Global systems. `game.gd` is the `Game` autoload, which handles input, fades, scene changes, dialogue and flags |
| `scripts/levels/` | Level logic and events (`bedroom.gd`, `flower_field.gd`) |
| `scripts/npcs/` | NPC behavior, such as walking in cutscenes and chasing |
| `scripts/ui/` | Title screen and end screen |
| `data/dialogue/` | Dialogue the game reads, one file per location (`bedroom.json`, `flower_field.json`). The game loads every `.json` here, so keys must be unique across files |
| `data/items/` | Item data |
| `docs/` | Design docs and notes |

## How the demo is built

- **Art:** some art is real and the rest is still drawn in code with `_draw()`.
  - The heroine uses sprites from `assets/characters/heroine/` (4 directions, plus an eyes-closed front). NPCs are still drawn in code by `scripts/player/actor.gd`.
  - The bedroom is one picture (`assets/environments/bedroom/`) at 6.74 picture pixels per room pixel, with the floor's top-left corner at picture pixel (119, 420). The parts that change are drawn on top: the painting, the open window, and the floor without window light. The door recess is still drawn in code. The `FLOOR_ITEMS` / `WALL_ITEMS` rects in `bedroom.gd` must match the picture.
  - The flower field's ground is one pixel-art picture per area (`flower_field/area_<n>.png`, drawn by `flower_field/source/FieldBuild.cs`, which also prints `AREAS` for `flower_field.gd`). The blue flowers are drawn live by `flower_field.gd` so they can sway and wither.
  - The flower garden and the wooden-house yard are each one picture drawn at half size (`ART_SCALE` = 2). Both are pixel art drawn by C# generators (`source/GardenBuild.cs`, `source/HouseBuild.cs`), which share drawing helpers in `assets/environments/pixel_art/PixelArt.cs`. The garden's layout follows the user's reference picture (`flower_garden/source/flower_garden_reference.png`), but don't use that picture directly. Each generator prints the `SOLIDS` / `LOOKS` rects (picture pixels) for its level script. Paste them in after changing the picture.
  - The house interior is the same kind of picture (`house_interior/source/InteriorBuild.cs`, both floors). Its solids are worked out from the drawing: floors are walkable, everything else is solid. Its level scripts extend `scripts/levels/picture_level.gd` (`PictureLevel`), a base class for one-picture levels.
  - Tools that cut the art out live in each asset's `source/` folder. A `.gdignore` there keeps Godot from importing them.
  - Large textures are drawn scaled down, so turn on `mipmaps/generate` in their `.import` files.
- **Levels in code:** each `.tscn` file is just a root node with a script, and the script builds everything else (walls, objects, `Interactable`s, the player).
- **Dialogue:** use `await Game.say("key")`, which reads lines from the location's file in `data/dialogue/` (for example `bedroom.json`). A line written as `"ชื่อ: ข้อความ"` shows the speaker's name. A line without `: ` is narration.
- **Menus and saving:** `await Game.choose("question", ["a", "b"])` and `await Game.menu(...)` show a pop-up list (`scripts/ui/menu_window.gd`). Saves use `SaveGame` (`scripts/systems/save_game.gd`): 20 slots, stored as JSON in `user://saves/`. A save holds the scene to start, a place name, `Game.flags`, `Game.play_time` and the character sprite. The full-screen file list is `scripts/ui/save_screen.gd`. `await Game.offer_save(scene, place)` asks the player to save (the bedroom door calls it). Continue on the title screen opens the load list.
- **Pause menu:** Esc in a level opens `scripts/ui/pause_menu.gd` and pauses the tree (Items / Settings / back to title). Items are read from `Game.flags["items"]` (a list of names). Settings (volume, fullscreen) are saved to `user://settings.cfg`.
- **Party member:** after Maria joins (`Game.flags["maria_follows"]`), every level calls `Follower.add_maria(self, player)` (`scripts/npcs/follower.gd`) so she walks behind the heroine along her footsteps. Set `follower.following = false` to use her in a cutscene. `walk_to()` is on `Actor`, so the heroine can be walked in cutscenes too.
- **Locking:** `Game.lock()` and `Game.unlock()` stop the player during cutscenes. `Game.say` locks by itself.
- **Physics layers:** 1 = world, 2 = interactables, 4 = actors.
- **Running and testing:** Godot is at `C:/Users/admin/Downloads/Godot_v4.7.2-stable_win64.exe/`. After adding a `class_name`, run `--headless --import` once to rebuild the class cache.

## Conventions

- File and folder names use `snake_case` (for example `player.gd` or `flower_field.tscn`).
- Keep a scene and its main script under matching names, such as `scenes/player/player.tscn` and `scripts/player/player.gd`.
- Use static typing in GDScript (`var speed: float = 100.0`).
- Don't edit files in `.godot/`. Godot generates them.
- Godot creates `.uid` and `.import` files automatically. Keep them next to the files they belong to.

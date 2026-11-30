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

- **Placeholder art:** there is no art yet. Characters (`scripts/player/actor.gd`) and rooms are drawn in code with `_draw()`, and real sprites replace them later.
- **Levels in code:** each `.tscn` file is just a root node with a script, and the script builds everything else (walls, objects, `Interactable`s, the player).
- **Dialogue:** use `await Game.say("key")`, which reads lines from the location's file in `data/dialogue/` (for example `bedroom.json`). A line written as `"ชื่อ: ข้อความ"` shows the speaker's name. A line without `: ` is narration.
- **Locking:** `Game.lock()` and `Game.unlock()` stop the player during cutscenes. `Game.say` locks by itself.
- **Physics layers:** 1 = world, 2 = interactables, 4 = actors.
- **Running and testing:** Godot is at `C:/Users/admin/Downloads/Godot_v4.7.2-stable_win64.exe/`. After adding a `class_name`, run `--headless --import` once to rebuild the class cache.

## Conventions

- File and folder names use `snake_case` (for example `player.gd` or `flower_field.tscn`).
- Keep a scene and its main script under matching names, such as `scenes/player/player.tscn` and `scripts/player/player.gd`.
- Use static typing in GDScript (`var speed: float = 100.0`).
- Don't edit files in `.godot/`. Godot generates them.
- Godot creates `.uid` and `.import` files automatically. Keep them next to the files they belong to.

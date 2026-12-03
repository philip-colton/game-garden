# Game Garden

An original, modular collection of classic games and future adventures, built with Godot 4. The starter hub includes:

- **Hearts:** one human player against three bots; follow suit, avoid hearts and the queen of spades, and shoot the moon. The optional passing phase is not included yet.
- **Chess:** local two-player play with legal move checks, check, checkmate, stalemate, and automatic queen promotion. Castling and en passant are not implemented yet.
- **Emberhom:** a playable 30-minute-slice draft combining farming, a dragon companion, hillside adventure, and a branching village defense choice. Its procedural visuals include animated walking, a fluttering dragon, swaying crops, and cottage, forest, river, and mountain scenery.

The interface uses Godot controls and original colors/layouts; it does not depend on third-party art or game content.

## Run it

1. Install Godot 4.3 or newer from [godotengine.org](https://godotengine.org/download/).
2. Open `project.godot` in Godot, or run `godot --path .` from this folder.
3. Choose Hearts, Chess, or Emberhom from the Game Garden hub.

Run the headless rule and scene smoke tests with Godot 4.5.1 using `godot --headless --path . --script res://tests/rules_smoke.gd`. The smoke suite covers Hearts passing and Chess special-move legality.

## Project layout

- `scenes/main.tscn` and `scripts/game_hub.gd` — hub and scene navigation.
- `scenes/games/` and `scripts/*_screen.gd` — independent game screens.
- `scripts/hearts_game.gd` and `scripts/chess_game.gd` — game rules, separate from presentation.
- `tests/rules_smoke.gd` — headless Hearts, Chess, and scene smoke tests.

To add a game, create its own scene and rules/screen scripts, preload the scene in `game_hub.gd`, and add a hub card. This keeps future games independent of each other and the hub.

## Roadmap

- **Field Notes — cozy farming/life-sim RPG:** grow an original homestead, meet local characters, and experience seasonal routines. Build the first slice around one garden, a few crops, and a small set of meaningful relationships.
- **Emberbound — dragon-themed roguelike adventure novel:** combine branching prose choices with run-based exploration, evolving companions, and original dragon lore. Prototype one short route with distinct outcomes before expanding the story.

Both are high-level creative directions only; all future characters, art, writing, and world details will be original to Game Garden.

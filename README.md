# Game Garden

An original, modular collection of classic games and future adventures, built with Godot 4. The starter hub includes:

- **Hearts:** one human player against three bots; follow suit, avoid hearts and the queen of spades, and shoot the moon. The optional passing phase is not included yet.
- **Chess:** local two-player play with legal move checks, check, checkmate, stalemate, and automatic queen promotion. Castling and en passant are not implemented yet.
- **Emberhom:** a top-down farming and dragon adventure with a 32×24 scrolling map, cottage and animated bed, three crops, gathering, and continuous mouse or keyboard movement. Its original 2.5D treatment uses a seamless oblique landscape, depth-scaled characters and trees, layered shadows, and warm lighting; the satchel and settings include an adjustable procedural ambient score.

The interface uses Godot controls and original colors/layouts; it does not depend on third-party art or game content.

## Run it

1. Install Godot 4.3 or newer from [godotengine.org](https://godotengine.org/download/).
2. Open `project.godot` in Godot, or run `godot --path .` from this folder.
3. Choose Hearts, Chess, or Emberhom from the Game Garden hub.

Run the headless rule and scene smoke tests with Godot 4.5.1 using `godot --headless --path . --script res://tests/rules_smoke.gd`. The smoke suite covers the card and chess rules plus Emberhom movement, farming, inventory/settings, gathering, and sleep.

## Project layout

- `scenes/main.tscn` and `scripts/game_hub.gd` — hub and scene navigation.
- `scenes/games/` and `scripts/*_screen.gd` — independent game screens.
- `scripts/hearts_game.gd` and `scripts/chess_game.gd` — game rules, separate from presentation.
- `scripts/dragon_farm_game.gd` — Emberhom world, character, interactions, and presentation.
- `tests/rules_smoke.gd` — headless Hearts, Chess, and scene smoke tests.

To add a game, create its own scene and rules/screen scripts, preload the scene in `game_hub.gd`, and add a hub card. This keeps future games independent of each other and the hub.

## Emberhom roadmap

Grow the same world with seasonal routines, more neighbors, homestead upgrades, and new dragon abilities. All characters, art, writing, and world details are original to Game Garden.

# Bebocho

Bebocho is a small, full-screen keyboard-and-mouse toy made with **Godot 4.8** and GDScript. Press keys to fill the screen with colorful shapes and playful sounds, or move and click the mouse to interact with the friendly character.

> **Disclaimer:** This project was created as a test of a custom AIDLC framework. The code and assets in this project are AI-generated.

Development used the **`godot-mcp-plugin`** and **`aseprite-ai-artist`** MCP servers.

## Features

- Every distinct key press creates a randomly placed shape and plays a synthesized sound.
- Shapes fade away after a few seconds, with a limit on how many remain on screen.
- A friendly character follows the mouse and jumps or giggles when clicked.
- Held keys and automatic key repeats do not create extra shapes.
- Sounds are generated in GDScript; no external audio files are required.
- Closing the window does not immediately exit the game. To quit, hold **Escape for 3 seconds** until the ring around the character fills.

## Screenshots

![Bebocho gameplay showing the character and colorful pixel-art shapes](screenshots/Screenshot_20261229_000648.png)

## Requirements

- [Godot 4.8](https://godotengine.org/) or a compatible Godot 4.x release.
- Linux is required for the included `play.sh` launcher. Other platforms can run the project through the Godot editor.

## Run the project

### Godot editor

1. Open `project.godot` in Godot.
2. Allow Godot to import the assets.
3. Press **F5** to run the project.

### Linux launcher

The launcher looks for Godot in the default Steam installation location and imports the required assets before starting:

```sh
sh play.sh
```

If Godot is installed elsewhere, set the `GODOT` environment variable:

```sh
GODOT=/path/to/godot sh play.sh
```

## Controls

| Input | Action |
| --- | --- |
| Press a key | Create a shape and play a sound |
| Move the mouse | Make the character follow the pointer |
| Left, right, or middle click | Make the character jump or giggle |
| Hold Escape for 3 seconds | Exit the game |

The operating system may handle some keyboard shortcuts before the game receives them. See [SHORTCUTS.md](SHORTCUTS.md) for shortcuts tested on KDE Plasma and important notes about leaving the game.

## Run tests

The test suite runs without opening a game window and exits with a nonzero status if any check fails:

```sh
godot --headless --path . --script tests/run_tests.gd
```

If your Godot executable has a different name or location, replace `godot` with the appropriate command or path. The tests cover input rules, shape behavior, character reactions, sound generation and loudness, and the complete main scene.

## Project structure

```text
art/                 Character and shape artwork, including Aseprite sources
scripts/             Gameplay, input, animation, and sound code
tests/run_tests.gd   Headless test suite
main.tscn            Main game scene
project.godot        Godot project configuration
play.sh              Linux launcher
export_presets.cfg   Linux export preset
SHORTCUTS.md         Desktop shortcut notes and exit instructions
```

#!/bin/sh
# Starts the game. Hold Escape for 3 seconds to leave it.
# Set GODOT to use another Godot program.
cd "$(dirname "$0")" || exit 1

steam_godot="$HOME/.local/share/Steam/steamapps/common/Godot Engine/godot.x11.opt.tools.64"
godot="${GODOT:-$steam_godot}"
if [ ! -x "$godot" ]; then
	echo "Godot was not found at: $godot" >&2
	echo "Set GODOT to the Godot program and try again." >&2
	exit 1
fi

export GODOT_MCP_RUNTIME=off

# Godot has to convert the pictures once before the game can show them.
for picture in shapes character; do
	if ! ls .godot/imported/"$picture".png-*.ctex >/dev/null 2>&1; then
		"$godot" --headless --path . --import || exit 1
		break
	fi
done

exec "$godot" --path .

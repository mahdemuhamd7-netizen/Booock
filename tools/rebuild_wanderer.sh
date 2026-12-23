#!/bin/sh
# Redraw every Wanderer frame and rebuild its SpriteFrames. Run from the project folder.
set -e
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 -s tools/render_wanderer_frames.gd 2>&1 | grep "frames$"
godot --headless --path . --import >/dev/null 2>&1
godot --headless --path . -s tools/build_wanderer_frames.gd 2>&1 | grep saved
godot --headless --path . --import >/dev/null 2>&1

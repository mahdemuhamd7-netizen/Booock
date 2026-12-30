# Performance

What was measured, what was changed, and what new code must keep to. Measured on 2026-12-30.

**Honest limits.** There was no phone and no graphics card here: a four-core machine, drawing in software. Script times,
draw calls, texture memory and pictures are real measurements; frame rates on a phone are **not measured**. Nothing below
says "60 FPS on phone X". Settings › Graphics › "Show frames" tells it on the real device.

## The meter

`tools/bench.gd` stands the Wanderer at 160 places of the library and the eighteen books and writes a line for each.

```
godot --headless --fixed-fps 60 -s tools/bench.gd                                              # scripts, physics, loading
PART=0/4 godot --rendering-driver opengl3 --resolution 1600x720 --fixed-fps 60 -s tools/bench.gd   # draw calls, textures
```

Compare old and new alternated, twice each, on a quiet machine. The first run of each comparison below was taken on a
machine still busy with something else (its load was 7 of 4), so the second is the one quoted.

## Before and after

| Measured | Before | After |
|---|---|---|
| Scripts a frame, average of all worlds | 1.99 ms | 1.36 ms |
| Scripts a frame, The Last Light (worst) | 4.87 ms | 2.21 ms |
| Scripts a frame, library | 2.52 ms | 1.82 ms |
| Slow frames (95th percentile), average of all worlds | 2.56 ms | 1.78 ms |
| Texture memory, average world | 154 MB | 78 MB |
| Texture memory, library | 240 MB | 163 MB |
| Reading a world, average (no screen) | 295 ms | 98 ms |
| Reading the library (no screen) | 559 ms | 341 ms |
| Engine memory without a screen, average | 261 MB | 172 MB |
| Draw calls, average of each world's busiest place | 676 | 621 |
| Draw calls, library / Sleeping City / Last Light | 1515 / 910 / 833 | 1341 / 730 / 652 |

Part of the gain in reading is the Wanderer's sheets, now read once when the game starts instead of at every door.

## What was changed

- **The Wanderer's body** (in every world): resting positions worked out once a step, the cloak sent as one triangle
  array. A step went from 0.80 to 0.19 ms; over 6000 steps no joint moved more than 0.06 px.
- **His sheets** are kept compressed (BPTC on PC, ASTC on phones): 76 MB became 19.
- **The Last Light**: the uncovered discs and their dotted rims are one piece each.
- **The touch controls** are redrawn when they change, not every frame; the phone's safe area is asked for twice a second.
- **Still things are drawn once**: Yesterday's street and corridor, the library's carts, runner and candle stands. A
  wing's furnishings off the screen are not drawn.
- **Many dots as one piece** (`Painted.dots`): dust, motes, dream clouds, the index's sparks.
- **Chips and cracks** on every block of stone and wood go as one piece a block.
- **Worlds are read beside the game**, so the card between two worlds goes on moving.
- **Repaired on the way**: the thin mist, haze and window beams of books 1, 2, 3, the shadow town and the library had not
  been drawn at all since an earlier optimisation. They are back, and faint.

Every place that was redrawn differently was photographed old and new at the same moment and compared pixel by pixel. What
still differed were random things (glints, pages, flames) that differ between two runs of the old game as well.

Looked at and left alone: physics (the engine's own reading swings from 0.5 to 4 ms between two runs of the same code, so no
difference is claimed; on the quiet runs it was about 1 ms), particles (all `CPUParticles2D`, few), the
shaders (all small; the full-screen ones are hidden while unused).

## Keeping up: 60, and a steady 30

`systems/pace.gd` watches real frame times; `Settings` acts. On by default, "Automatic smoothness" in Settings › Graphics.

| Step | Sharpness | Finery | Frames |
|---|---|---|---|
| 0 | full | full | as the player chose |
| 1 | 80 % | full | " |
| 2 | 65 % | middling | " |
| 3 | full | full | 30 |
| 4 | 80 % | full | 30 |
| 5 | 65 % | middling | 30 |

A step down needs more than a quarter of the frames of four seconds to be late. Loads, pauses and an app in the background do
not count. It never gives more than the player chose, never asks for less than 30, remembers each world until the game is
closed, and tries a new world one step better. Physics stays at 60 ticks with interpolation, so nothing plays differently at 30.

## Touch, screens, memory

- Touches are read before every physics tick (`agile_event_flushing`), which matters most at 30 frames.
- A tap shorter than a frame still jumps. Leaving the app with a thumb down lets go of everything.
- `tests/test_ui.gd` works the interface on three screen shapes; the settings page and a lighter picture were also looked at
  on 20:9 and 4:3.
- Android tells Godot 4.5 nothing about low memory, so the game holds less instead: compressed sheets, and one world's
  pictures at a time. Progress is saved as it is made, so being closed by the phone loses nothing recorded.

## Rules for new code

1. `queue_redraw()` only when something shown has changed. What never moves gets its own node, drawn once.
2. In a drawing redone every frame: many circles go through `Painted.dots`, many shapes in one triangle array. Each polygon,
   circle, arc and polyline is otherwise a draw call with its own buffer.
3. A mesh drawn on a canvas must be kept in a member, or it is freed before it is seen.
4. Nothing asked of the system (safe area, screen size) every frame.
5. Run the meter before and after, and compare pictures.

## Still the heaviest

The library's round hall, at about 1340 draw calls: books, wood grain and glow alternate, and each change of picture is a new
call. Packing those pictures into one sheet is the next step if a real phone shows it is needed.

# Debugging pass, 30 December 2026

## What was looked at, and how

| Part | How |
|---|---|
| Every script, scene and resource | 384 loaded and, where they are scenes, built: none fails. Every written `res://` path and every sound asked for by name exists |
| The 18 books | a random player in the real game, 5 seeds over all the books: runs, jumps, slashes, uses, dashes, stops time, pauses, talks, is set down at any station; in two of the seeds each book twice, the second time half done and read back from the save file |
| Falls | set down over every pit of every book (141 places): he always comes back to firm floor |
| Doors between worlds | `tests/test_flow.gd`, through the opening scene as a player goes |
| Leaks | nodes left outside the tree, and node and resource counts, after every visit |
| Saves | cut short, wrong kinds of entries, a broken place, half-done books; layouts of older versions compared |
| The whole suite after the last fix | every part of every book, the menus, the library, layouts and saves: no failure |

## Found and fixed

Each was first made to happen, then fixed at its cause. All but the last are held by `tests/test_flow.gd`.

| # | Fault | Cause | Fix |
|---|---|---|---|
| 1 | A door between two worlds pressed twice opened two; the pause and the way out also worked while it opened | `SceneManager.goto` could be entered again while it waited | `SceneManager.moving`: one change of world at a time, and nothing else leaves meanwhile |
| 2 | An engine error every frame through all three endings | the pause mark asked for a Wanderer; an ending has none | the pause asks whether he is there; an ending cannot be paused |
| 3 | The dash was not given if he left its book by the title | abilities were handed out only on the book's own way out | the library hands them out, however he came to it |
| 4 | "Begin anew" pressed twice, or "go on" pressed while it loaded, broke the start | the title went on answering while the library was read | it waits for the library |
| 5 | The last seal's words replaced a talk already open; in the first book one talk replaced another | no waiting line | they wait their turn |
| 6 | A talk could begin behind the pause after the last fights and in book 2 | the pauses before the words ran on real time | they stop with the game |
| 7 | One to three small nodes stayed in memory after each visit to books 1 and 2 | `StrikeSpot` was a node never put in the tree | it is now counted by reference and goes by itself |
| 8 | A save whose library place is not two numbers stopped the library | used without a look | not used: he starts at the hall |
| 9 | One test run in many stopped with a crash in the engine's sound thread | Godot 4.5 frees a playing sound's settings two frames after they are replaced, though the sound thread may still be reading them; the game replaced them every frame | the level is set only when it changes |

## Limits

- Fault 9 is in the engine. It was seen once in that pass and, later the same day, twice more in the end-to-end tests, always at the same
  place. The tests run frames far faster than the clock, so the engine's two frames of grace are far shorter there than the 33 ms of play at 60 a second.
  The cause was read in the engine's
  source and from where it stopped; the fix makes it rarer, it does not remove it.
- The "still in use" lines the engine prints as a test quits were not traced one by one. They come at the end only: counts stay level while the game runs.
- The random player does not solve puzzles; the books' own tests do that.
- Nothing here was tried on a phone.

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
| 9 | One test run in many stopped with a crash in the engine's sound thread | Godot 4.5 frees a playing sound's settings two frames after they are replaced, though the sound thread may still be reading them; the game replaced them every frame | the level is set only when it changes, and each frame waits for the mix under way (`Sound._process`) |

## Limits

- Fault 9 is in the engine; see below for what the game does about it and what that does not cover.
- The "still in use" lines the engine prints as a test quits are pictures and scripts; in `test_sound_life` none is a sound. They come at the end only: counts stay level while the game runs.
- The random player does not solve puzzles; the books' own tests do that.
- Nothing here was tried on a phone.

## Fault 9 in full: the crash in the sound thread

**Where.** Two crashes kept from Godot 4.5.0 stop at the same instruction: `StringName`'s copy, called by `AudioServer::_mix_step`.
The code is the same in 4.5.0, 4.5.1 and 4.5.2, and the same few lines are still in the engine's master branch.

**Why.** `_mix_step` (sound thread) takes the address of a voice's settings, then copies them. When a level changes, or a sound with a
place in the world is panned, the main thread puts new settings in and hands the old ones to `AudioServer::update()`, which frees them two
frames on without asking whether the sound thread has finished. If that thread is held up between the two steps for two frames, it copies
freed memory. The game's sound files, their import settings and its players have no part in it.

**Brought on at will.** `python3 tests/crash_sound_thread.py <Godot 4.5.1 for Linux>` (needs gdb) makes the moment between the two steps longer
and leaves the rest alone, with the game's own `Sound` changing places:

| | crashed | frames |
|---|---|---|
| before | 6 of 6 | never past 22,000 |
| after | 0 of 6 | 830,000 to 870,000 each |

    CRASH SIGSEGV in the sound thread
    => 0x47ea6c8: mov (%rdx),%eax      StringName copy
    #1 0x38ff0a8                       AudioServer::_mix_step
    #2 0x4c5abf9  #3 0x3b11c07         the sound driver's thread

Without gdb it did not come in this pass: 56 runs, some 4.9 million frames, on a machine kept busy. It is that rare.

**The fix.** `Sound._process` asks `AudioServer.get_time_since_last_mix()`, which takes the driver's lock and so waits for the mix under way.
It comes between the settings being replaced and their being freed, so the thread cannot still hold them. Waiting costs 1 microsecond in the
middle frame, 0.45 ms in the worst of a hundred (this machine, no real sound card).

**Not covered.**

- The Godot editor itself, where `Sound` does not run. Four openings of the editor and three readings-in of all 139 sounds ran without a crash,
  so the editor crashing was not seen and nothing here is claimed to mend it.
- Real sound cards. The drivers of Windows and Android take the same lock around the mix (read in their source, not run). Android's gives out one silent
  piece if it finds the lock taken; the game holds it only while one number is read.
- Two other old crash logs in the main thread are not about sound: the game had been started where it could not make its save folder.

`tests/test_sound_life.gd` guards the fix (it fails without it), and also: every file opens and sounds, twelve worlds left while sounding, nothing left
in memory, 120 changes of music and air, no error or warning.

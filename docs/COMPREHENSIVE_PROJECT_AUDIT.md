# Audit of the whole project — 29 December 2026

> ⚠️ **تاريخي.** انكتب بـ29 كانون الأول 2026، گبل الأصوات والواجهة والأداء والإصدار. الأسطر اللي تغيّرت معلّمة. الحالة الحالية: `PROJECT_STATUS.md`.

Replaces the audit of 27 December, written when two books stood. All 18 books are built now.
Every number here was measured on a desktop without a graphics card. **Nothing has been tried on a phone,
and no player's time or difficulty has been measured.**

## What was looked at, and how

| Part | How |
|---|---|
| Scripts and scenes | every file of the game's systems, interface and Wanderer read; each book's main script read in part; a search for missing files, scripts nothing reaches, unused classes and left-over notes |
| 18 book worlds, the last boss, the library | loaded and measured at eight points each: time, nodes, draws, picture memory |
| Puzzles | the existing tests play each book's solutions, wrong answers, saving and side rooms. They were not solved again by hand for this audit |
| Text | 804 checks: every narrator line and guide note, in both languages, against its box: none too long |
| Menus | title, settings, library, pause, map, journal and book panel seen at 1600x720 in both languages and at 1024x768 in Arabic |
| Sounds | every sound named in the code exists, and every sound file is used |

## Found, in order of weight

| # | Weakness | Evidence | State |
|---|---|---|---|
| 1 | A full phone could destroy the save: a half-written file replaced the good one | read in the code; tried after the fix on a full 16 KB disk: the old save stays | **fixed** |
| 2 | A damaged save meant starting over, and one wrong entry could stop the game | `tests/test_resume.gd` | **fixed**: the last readable save, copied at each launch, is used |
| 3 | Leaving a long book halfway put the player back at its door | the entry code; test over all 18 books | **fixed**: he stands at the first place not yet settled |
| 4 | Pictures of every book visited stayed in memory | all 18 in one session: 447 MB before, 185 MB after | **fixed** |
| 5 | Three trial books stood in the player's library | seen in the library | **fixed**: only shown in the editor |
| 6 | The APK was built with the slow debug engine, and always called itself 0.1.0 | the build file | **changed**: release engine, same signing key, numbered name; to be tried on a phone |
| 7 | Descriptions of books 2 and 3 showed in Arabic in the English game | seen in the book panel | **fixed** |
| 8 | Wing names ran out of their shapes on the English map | seen | **fixed** |
| 9 | No music at all; every book sounds like its wing, and bosses have no sound of their own | `audio/music` was empty | **outdated: done on 30 December**, see `docs/AUDIO.md` |
| 10 | The library asks for the most drawing: about 1640 draws at its busiest, books 270 to 960 | measured | lowered to about 1340 on 30 December (`docs/PERFORMANCE.md`); still needs a phone |
| 11 | The world is read behind a still cover: 0.2 to 1.9 s on the desktop with four running together | measured | **outdated: improved on 30 December** (average reading 295 to 98 ms, the cover now moves); still needs a phone |
| 12 | Difficulty and the 40 minutes a book are the designer's estimate | never measured with a player | open: needs a player |
| 13 | No vibration, no gamepad | none in the project | **outdated in part**: vibration is in (`effects/fx.gd`); no gamepad yet |
| 14 | About 50 small pictures (1 MB) may be unused | search by name only, not proven | open, harmless |

The game opens in English on purpose (commit 2ae6686), so that is not counted a fault.

## Plan

1. **Done now**: 1 to 8, with tests.
2. *(done on 30 December)* **Next, sound**: music and an ambience for each book, then a voice for each boss.
3. **With a phone**: frame rate in the library and the heaviest books, time to open a book, button sizes. Then 10 and 11 if the numbers ask for it.
4. **With a player**: time and stuck points in each book, then tune the difficulty.
5. **Last**: vibration, gamepad, unused pictures.

## Known limits of the fixes

- Coming back to a book stands him at the start of a place, not at the exact step; a puzzle half done begins again, as before.
- The spare save is made once per launch, so falling back to it can lose what was done since the last launch.

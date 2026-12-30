# Sound

Every sound is made by `tools/make_sounds.py`, from noise and physics; no recordings. `make_sounds.py polish` makes
only the newest set (each group has its own random seed, so the rest stays the same to the byte).

## The mix

| Bus | Goes to | Holds |
|---|---|---|
| Master | - | limiter: +5 dB in, never past -1 dB out |
| SFX (+4 dB) | Master | menus, stings |
| World | SFX | what sounds from a point in the world, with the echo of the place (`Sound.ROOMS`) |
| Ambience | Master | air, the book's voice, music, a fight's heat |

The player's three sliders are unchanged: World follows effects, music follows ambience.

## Calls (`Sound`)

- `play(id, at, vary, db, reach)`: an effect. Numbered files are variants. Repeats are thinned (`GAP`, `SAME`).
- `ambience(place, book)`: the air, and the book's voice over it.
- `music(name)`: `title`, `end_author`, `end_library`, `end_page`, `epilogue`; an empty name lets it go.
- `heat(0..1)`: over a boss's air, in step with it. File `audio/heat/<place>.ogg`, as long as the air.
- `hush(secs)`: the air steps back 7 dB.
- `finished()`: a book is done. Called by the HUD's title "اكتمل الكتاب".
- `attach_loop(id, node, db, reach)`: something that stands and sounds.

## Levels (average, measured)

Air -25 to -36 dB; book voices -35 to -40; music -30 to -32. Peaks: steps -11 to -15, solve -9, finished -8, hurt -6.

## A new book

One loop in `books()` named like the book's scene file. If its floor is not stone, a line in `Sound.GROUND`; if it is a
large or bare place, a line in `Sound.ROOMS`.

## Not measured

How it sounds on a phone's own speaker, and by ear at all: levels, seams and fades were measured, not listened to.

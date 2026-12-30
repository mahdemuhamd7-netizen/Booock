# How the Wanderer answers the hand

Reworked 29 December 2026. Speeds, jump height, dash length, slash length and every puzzle's reach are as they were.
Each line below was first shown failing by `tests/test_feel.gd` on the game as it stood, unless marked otherwise.

| What was wrong | Now |
|---|---|
| A slash or a dash pressed a moment too soon was lost | it waits up to 0.15 s for its turn |
| A jump pressed during a dash was lost | it comes when the dash ends |
| Letting go of the jump button cut a bounce, a throw or a knock in half (88 px down to 45) | only his own jump is cut |
| Six pixels of a ceiling's corner stopped a jump (54 px instead of 106) | he slips round a corner up to 8 px over him |
| Dropping through one board could pass the next one below it as well | one board at a time |
| The view trailed behind him, so he saw less of what he ran toward (about 690 of 1280 on screen) | it runs ahead (about 600), stays when he stops, comes back for talks |
| A thumb pushed past the movement circle had to come all the way back to turn | the circle follows the thumb |
| A thumb could not slide from one button to another | it can, between jump, slash and dash |
| Entering a book took 3.05 s of page-turning, leaving it 2.1 s (read in the code) | 2.25 s and 1.6 s |
| A slash that met something gave no common sign (read in the code) | sparks, a small flash and a light shake |
| Nothing was felt in the hand (read in the code) | a short vibration with a strong shake; the "screen shake" setting turns both off |

## Not done, and why

- A dash off a ledge still gives no late jump: it would lengthen what he can cross, and the puzzles of books 13 to 18 are measured by it.
- No freezing of the world on a hit: the puzzles and the last boss run on exact time.
- No gamepad mapping yet.
- Not tried on a phone: the vibration, and how all of this feels under real thumbs.

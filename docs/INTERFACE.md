# Interface

One look for every panel: `Ink.frame` (dark boards, gold edge), `InkButton` (brush stroke under the choice at hand),
gold for titles, paper for words. Colours are in `ui/menu/ink.gd`.

| Screen | File | Keys | Touch |
|---|---|---|---|
| Title | `ui/menu/title_screen.gd` | arrows, Enter, Esc | the other language is one touch away, by its own name |
| Settings | `ui/menu/ink_panel.gd` | left and right change the row at hand | either arrow of a choice; anywhere on a slider |
| Pause, map, journal | `ui/menu/pause_menu.gd`, `library_map.gd`, `journal.gd` | Esc; M for the map | the mark in the corner, clear of a notch |
| A book | `ui/book_panel.gd` | left, right, Enter or E, Esc | two buttons 68 px tall |
| Talk | `ui/dialogue_box.gd` | E, Enter | anywhere |
| Place names, a finished book | `ui/hud.gd` | | |
| Between worlds | `systems/transition_manager.gd`, `card()` | | the name of where he is going |

## Rules

- Anything touched in a menu is at least 60 px tall on the 720 px screen.
- Sliders and the journey line fill the way the language is read; the "more" mark stands where a line ends.
- A game key puts the painted controls away and names the key for what is at hand; a finger brings them back, and that
  first touch counts (`TouchControls.by_keys`).
- The page of keys in the settings is not shown on a phone.
- The corner mark dims while he cannot pause.
- Every word has a row in `resources/i18n/text.csv`.

`tests/test_ui.gd` works every control with real touches and keys, in both languages and on three screen shapes.

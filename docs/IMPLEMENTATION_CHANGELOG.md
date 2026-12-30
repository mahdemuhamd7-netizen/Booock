# سجل التغييرات

الأقسام القديمة تگول شنو صار بوقتها. الحالة الحالية بـ`PROJECT_STATUS.md`. والتلميحات المذكورة بالنسخة 48 انلغت بـ28 كانون الأول.

## The game's own mark

The owner's logo, a book with a keyhole, is the icon on Windows and Android (`icon.svg`, and `icons/` for the phone's round and tinted ones).

## A release that can be trusted, all but its key

A tag `v1.2.3` now makes a real release: after every test has passed, a job of its own puts the maker's key on the very files that were tested,
asks of each what a player's file must be (`tools/make_release.sh`, `sign_release.sh`, `check_release.py`).
Every build rehearses it with a key made on the spot, and tries that a debug key, a wrong password, another key and no key are refused.
The signing key used to be handed to the step that builds the game; now nothing that builds ever meets it. Jobs may only read, and none publishes: the game goes out on the maker's own site.
What the build downloads is named by its fingerprint. Every build looks for keys and passwords in the whole history.
New: an update laid over an older build on the emulated phones and on Windows (`tools/try_update.sh`), and `tests/test_old_saves.gd` with
saves written by three earlier builds. The exported game is compared with the project file by file, not only by the values in its scenes.

## The crash in the sound thread, found and kept away

The rare crash in tests is a fault of the engine: it frees a voice's settings while its sound thread may be reading them. It can now be brought on at will
(`tests/crash_sound_thread.py`): 6 of 6 before, 0 of 6 after. `Sound` waits once a frame for the mix under way. New: `tests/test_sound_life.gd`.
Evidence and what it does not cover: `docs/DEBUGGING.md`, fault 9.

## Two fonts without a licence, replaced

`ASSET_LICENSE_AUDIT.md` gives every font, sound and picture its origin, licence and evidence, and what is still open.
Mj Yalda (the Arabic title) and e-Kalem Tezyinat (the how-to-play pages) carried no licence to sell a game with them. Reem Kufi and Aref Ruqaa, both SIL OFL, took their places.
New: `tests/test_fonts.gd`. A font without its licence beside it and in the credits fails the build, and so does a letter the title or a guide page needs and the font lacks.
The credits now name the Kotlin and C++ libraries of the Android build too.

## Every test found, run by itself, and believed only when it ran

`tests/run_all.py` finds the tests, runs each part apart, and fails one that errs, hangs, checks nothing or checks less than before.
Until now a test broken in the middle hung for hours, a script error gone over passed, and one failure hid all the tests after it.
Each of the 18 books is a job of its own; a last job puts every result in one table, and a test with none fails the build.
New: `tests/test_saves.gd` (save, progression, endings) and `tests/test_worlds.gd` (each book: puzzles kept, ways open, falls caught, doors).
Fixed on the way: on Windows, a game shut between the old save's going and the new one's naming lost the whole journey.

## Documents and project say the same

`PROJECT_STATUS.md` is the one place for what is built, tested and open. Old reports stay, marked where they no longer hold.
`tests/test_docs.gd` counts books, places, rooms, pages, sounds and tests in the game itself and fails a build whose documents disagree.
`test_look` and `test_rig` now run in every build too. Nothing of the game was changed.

## 0.9.0: prepared for release

The state of it, with evidence and what still blocks a store: `docs/RELEASE_CHECKLIST.md`.

- **Every phone build so far had lost 77 lists of words from its scenes** when they were turned to binary at export: sealed doors stood open,
  second puzzles and the Keeper's last fight were broken. Scenes are now exported as they are, and every build compares the exported
  computer and phone games with the project, value by value (`tests/dump_scenes.gd`).
- a computer game (`.exe`), full screen by default (F11), without the painted touch buttons
- a rights page in the settings: the engine, the fonts, the version
- the builds are played, not only made: the `.exe` on Windows, the phone game on emulated phones (`tools/try_on_phone.sh`)
- a store bundle (Android 16), signed with the owner's own key once it is in the repository's secrets

## The game met as if for the first time

Findings in `docs/PLAYTEST_FINDINGS.md` (a review and measurements: nobody has played it for this), and how to try it with real people
in `docs/PLAYTEST_PROTOCOL.md`. What changed:

- lit pages fly from the index to the next book, over the stairs one climbs (`worlds/library_heart/next_way.gd`): at the start the only
  open wing is a storey up, and both doors in sight are sealed;
- how to walk and jump is pinned up where he starts, not only in the first book; one who plays with the keys is told the keys;
- that page spoke of a button "with its name", but the buttons carry signs;
- a shut stone door says what it waits for, in every book, and a hidden page found is counted ("1 of 2");
- the game keeps the minutes of each book (journal) and of each puzzle (map, inside a book), in the save alone.

## The eighteen books tested from end to end

A report for each book in `docs/e2e/`. One critical fault found, reproduced and fixed: leaving book 6, or shutting the game, within
three seconds of touching its last picture left the book unfinished for good, and every later wing shut. Saves already caught by it
heal by themselves. `tests/test_journey.gd` walks the whole road through the library, shutting the game in the middle of every ending.
The tests of books 2 and 3 now run in every build too.

## A debugging pass over the whole game

Written up in `docs/DEBUGGING.md`. In short, found, reproduced and fixed:

- a door between two worlds pressed twice opened two worlds, and the pause or the way out worked while it opened;
- the endings raised an engine error every frame, because the pause mark looked for a Wanderer who is not there;
- finishing the book that gives the dash and leaving by the title left him without it;
- "begin anew" could be pressed twice, or gone past, while the library was being read;
- a talk could cut off another (the last seal, the first book), or begin behind the pause;
- a small piece of three books stayed in memory after each visit; a broken place in a save stopped the library;
- sound levels were set every frame though nothing changed, which feeds a rare crash in the engine's sound thread.

`tests/test_flow.gd` goes these ways through the real game and counts every engine error as a failure.

## Performance

Written up, with the numbers and their limits, in `docs/PERFORMANCE.md`. In short:

- Scripts a frame 1.99 to 1.36 ms on average (The Last Light 4.87 to 2.21), texture memory 154 to 78 MB, fewer draw calls everywhere, the same picture.
- **Automatic smoothness**: a device that misses 60 gets a softer picture, then a steady 30. It can be switched off.
- Touches are read before every physics tick; leaving the app lets go of held buttons.
- **Bug fixed**: the faint mist and window beams of five places were not being drawn at all.
- Not measured on a real phone. `tools/bench.gd` is the meter; `tests/test_menus.gd` and `tests/test_feel.gd` guard the new behaviour.

## Interface, all of it

Written up in `docs/INTERFACE.md`. In short:

- **One look**: the talk, the book, the place names and the corner mark now share the menus' frame, brush and discs.
- **Bugs fixed**: in English the sliders filled backwards and the arrow keys pushed them the wrong way; choices only stepped forward; the place name was unreadable over the wings' signs; the corner mark could sit under a notch; the logo asked for a letter of size zero.
- **Keys**: a page of them in the settings, M for the map, arrows between a book's two buttons, the key named for what is at hand.
- **Progress**: a finished book is told large with the count; the journal has the journey as a line of eighteen; the map says what its colours mean.
- **Loading** says where he is going, and the opening cover carries the book's own mark.
- Larger words in the journal, map, settings and book. `tests/test_ui.gd` guards all of this.

## Sound, all of it

Written up in `docs/AUDIO.md`. In short:

- **Clipping fixed.** The limiter on the main bus worked *before* a +5 dB lift, so loud moments came out at +4 dB and were cut off. The lift is now inside the limiter: measured, the loudest pile-up stops at -1 dB.
- **No spam.** The same sound asked for again within 45 ms is one sound; at most three of one kind together, each quieter.
- **Fades** are equal-power and pick up from where they are, so changing place half way neither dips nor jumps.
- **Eighteen books, eighteen sounds**, each laid over its wing's air; five short pieces of music for the title, the three endings and the epilogue; a layer that grows with the last two fights.
- **Steps** on glass, metal, grass and paper; a sound for a puzzle settled, a book finished and a blow taken; water, the last lamp and the index sound from where they stand; a room's echo on sounds in the world.
- The air steps back under words, a blow, held time and the menu.
- Existing sound files are untouched. `tests/test_sound.gd` guards all of this.

## فحص القصة (30 كانون الأول 2026)
- الحارس كلامه يتغير ويا الرحلة، والناسخة والبائع وحامل المصباح يحچون، والمقدمة والشق انضافوا. كلها من الرواية.
- لوحة الكتاب المكتمل تعرض دليله، والرفوف الباهتة ترجع ألوانها.
- أسماء إنجليزية موحدة، والجمل الطويلة ما تطلع من النافذة.
- التناقضات الأربعة تصلحت: خاتمة المكتبة الأبدية، ونص الغد، وأحداث الساعات الثلاثة (جرس ورسالة وباب)، والفارس صار درع بلا اسم.
- التفصيل: `docs/NARRATIVE_AUDIT.md`.

## المواجهتان: الحكاية المقطوعة وحارس الفهرس (29 كانون الأول 2026)
- القصة تسمي مواجهتين بس، وما انضاف زعيم.
- تصليح عدل: الكتاب ما يحصرك ويا الأرض البيضاء، والموجة ما تطلع لاصقة بيك، والعمود الناجي من المطر دايماً يابس كله.
- نفس اللاعب الآلي على 12 قتال: 10 ضربات قبل، و2 بعد (وبيهن هو ركض جوه الكتاب).
- حركة وصوت قبل كل ضربة، و10 أصوات جديدة وجوّين موسيقيين، كلها من `tools/make_sounds.py encounters`.
- الصعوبة تتدرج: الإنذار أطول بالبداية، وخط الحارس أبطأ بأول جولة إله.
- السقوط يوگف المشهد حتى تشوف شنو ضربك، وبعده تعتيم. والفوز ياخذ نفَس قبل الكلام.
- فحص جديد يلعب جولات الحارس الأربع والضربات شغالة.

## أجواء المكتبة المركزية (29 كانون الأول 2026)
- عمق مرسوم وراء القاعة والأرشيف والصخر بدل الأقواس السودة، ومكان خاص لكل جناح.
- ستة شبابيك مختلفة، تاج رفوف لكل جناح، وشجرة أحلام جديدة.
- عروق ذهب من الفهرس للأجنحة تضوي من ينفتح الجناح، ومصابيح فوق الأبواب للكتب المكتملة.
- انشالت الفقاعات الرمادية، والأعمدة السودة اللي تقطع الشاشة، وأشباح الناس بشباك الذاكرة.
- الصور الكبيرة بدقة 3 أضعاف.

## النسخة 48 (27 كانون الأول 2026): الفحص الشامل
- التلميحات صارت ثلاث مراحل: لمعة خفيفة، أثر يدل الطريق، بعدها الجواب. وصار اكو صف «التلميحات» بالإعدادات.
- تصليح: إشارة الحوار بالكتاب الأول ما تنربط مرتين.
- تصليح: صوت الورق برسالة بيت الأمس وبالسجل.
- الأزرار واسم المكان يبتعدون عن نتوء الكاميرا.
- الكاميرا تمشي ويا الفيزياء بكل المشاهد.
- انحذف سكربتين تسجيل فيديو يدورون على ألغاز انشالت.
- وثائق: التقرير الشامل، مراجعة الألغاز، جدول هوية الكتب، المستويات، التقني، والفحوص.

## النسخة 47 (26 كانون الأول 2026): التحسين الفني
- ضباب بالعمق، أشعة القمر والغروب، ضوء على حافة الرحّال، موجة ضوء لما ينحل لغز أو يوگف الزمن، إطار قريب، وضباب واطي.
- تصليح حبسة القناة بعد العبور.

## النسخة 46 (26 كانون الأول 2026)
- أربع ألغاز جديدة بدل المكررة: القناة الساكنة، باب البيت، غرفة الكسور، غرفة السجل.
- تصليح أماكن الأشياء بالكتابين والمكتبة، وتفاصيل وحركة أكثر.

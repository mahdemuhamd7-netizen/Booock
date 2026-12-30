# بنية المشروع

حالة كل شي (شنو مبني وشنو مفحوص) بـ`PROJECT_STATUS.md`. هذا الملف يگول وين تلگى الأشياء بس.

| المجلد | شنو بيه |
|---|---|
| `scenes/` | `boot.tscn` أول مشهد (العنوان ثم المكتبة)، و`main.tscn` المكتبة مباشرة، تستعمله الفحوص |
| `systems/` | المدراء المحمّلين دائماً: الحفظ `progress_manager.gd`، الكتب `book_manager.gd`، العوالم `world_manager.gd`، الصوت `sound_manager.gd`، الإعدادات `settings.gd`، القدرات `ability_manager.gd` |
| `systems/world/` | قطع مشتركة بين العوالم: رافعة، بوابة، صفحة تنجمع، صحة المواجهات |
| `systems/interaction/` | زر الاستعمال والكتاب الواقف بالمكتبة |
| `systems/art/` | الرسم من الكود (`painted.gd`) والأرض والحيطان (`strata.gd`) |
| `characters/` | `wanderer/` الرحّال، `keeper/` حارس الفهرس، `people/` أهل المكتبة |
| `worlds/library_heart/` | المكتبة وأجنحتها الستة |
| `worlds/books/` | مجلد لكل كتاب من الـ18، و`side/` الغرف الجانبية، و`severed_tale/` و`index_keeper/` المواجهتين والنهايات، و`test_book_1` إلى `test_book_3` للفحص بس |
| `ui/` | أزرار اللمس، الحوار، لوحة الكتاب، و`menu/` القوائم والخريطة والدفتر |
| `effects/` | الشرار والحبر والهوا والوهج |
| `shaders/` | الشادرات |
| `audio/` | `sfx/` مؤثرات، `ambience/` أجواء، `books/` صوت كل كتاب، `music/` موسيقى، `heat/` المواجهتين |
| `resources/` | `books/` بيانات الكتب، `dialogue/` الكلام، `i18n/text.csv` الترجمة، `library/` توزيع المكتبة، `fonts/` الخطوط ورخصها |
| `tests/` | `test_*.gd` الفحوص، `*_solver.py` حلالات الألغاز، والباقي تصوير وعرض |
| `tools/` | `make_sounds.py` الأصوات، `draw_art.py` الصور، `find_*` باحثات الألغاز، `bench.gd` قياس الأداء |
| `art_src/` | مصادر الرسم. ما تدخل باللعبة |
| `docs/` | الوثائق. خريطتها بآخر `PROJECT_STATUS.md` |

خريطة الأزرار بـ`project.godot`، ويكتبها `tools/write_input_map.gd`.

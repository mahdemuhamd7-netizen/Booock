# تقرير الكتاب 13: الحديقة الأخيرة

30 كانون الأول 2026. فحص آلي بالمحرك، بلا موبايل وبلا لاعب حقيقي.

**النتيجة:** ماكو عطل حرج ولا عالي. 64 فحص خاص بالكتاب و13 فحص لطريق الكتاب من المكتبة، ولا واحد فشل.

## شنو انفحص

| الجانب | الحالة | الدليل |
|---|---|---|
| الدخول | مثبت | ينفتح بدوره بعد اللي گبله, والجناح مقفول لحد ما يخلص الجناح السابق، يوگف عند بابه، الكلام الأول يخلص ويگدر يتحرك (`tests/test_journey.gd`) |
| الاستكشاف | مثبت | كل درجة وطلعة تنعبر بالاتجاهين (`tests/test_layout.gd`)، والأماكن الـ7 توصل بالمشي |
| الألغاز | مثبت | كل غرفة انحلت بالأزرار (`tests/test_book13.gd`)، و`tools/find_shy_garden` هو اللي حسب حلها |
| الأسرار | مثبت | صفحتان مخفيتان، والباب المختوم ما يفتح إلا بيها كلها، ووراه غرفة سر انحلت |
| لغز العالگ | مثبت | الباب الجانبي يودي للغز بديل، وحله يطلّعك ورا اللغز الصعب، واللغز الصعب يبقى غير محلول |
| التقدم | مثبت | ما يكتمل گبل نهايته، والأبواب تفتح بحل مكانها بس |
| القدرات | مثبت | كل قدرات اللاعب متوفرة، والمحاولات العشوائية استخدمتها |
| المخارج | مثبت | باب البداية وباب النهاية، والنهاية ترجّعه للمكتبة. والاختصار بعد الإكمال موجود |
| المكافأة | مثبت | يتسجل الكتاب مكتمل |
| الحفظ والتحميل | مثبت | ينسد بالنص ويرجع لأول مكان غير محلول (`tests/test_resume.gd`)، وينسد بنص النهاية ويظل يگدر يكمل |
| الرجوع بعد الإكمال | مثبت | ينفتح من جديد ويگدر يتحرك ويطلع |

## مكان مكان

| # | المكان | محاولات العبور بلا حل | عبر؟ |
|---|---|---|---|
| 1 | التفاتة | 34 | لا |
| 2 | أشجار من السلالم | 34 | لا |
| 3 | ما وراء ظهرك | 34 | لا |
| 4 | حلم يهرب | 34 | لا |
| 5 | بيت الزجاج | 34 | لا |
| 6 | حلم يكشف | 34 | لا |
| 7 | قلب الحديقة | 34 | لا |

## اللعب الغريب

- 238 محاولة عبور عشوائية باتجاه الباب، تبدأ من أماكن وصل إلها اللعب نفسه، ويه الاندفاع وإيقاف الزمن وين ما اللعبة تسمح: **ولا وحدة عبرت**.
- لاعب عشوائي (من مرحلة التصليح السابقة): يضرب ويوگف مؤقت ويطلع ويدخل بأي لحظة، وينرمى فوگ كل حفرة ويرجع لأرض ثابتة.
- تسد اللعبة بعد عُشر ثانية من لمس النهاية: يرجع ويكمل.
- الانحباس: `tools/find_shy_garden` ما يقبل غرفة ينحبس بيها اللاعب، ومراجعة الألغاز (29 كانون الأول) عادت حساب الغرف. ما انعاد الحساب اليوم، لأن الغرف ما تغيرت.

## الأعطال

ما لگينا.

## غير مثبت

- **غير مثبت:** اللعب على موبايل حقيقي: الأزرار، السرعة، الحرارة، الصوت
- **غير مثبت:** لاعب حقيقي يحل الألغاز لأول مرة: الفهم، والصعوبة، وهدف الـ40 دقيقة
- **غير مثبت:** لعب الكتاب ورا الكتب كلها بجلسة وحدة. فحص الطريق يعلّم الألغاز محلولة ويفحص الدخول والنهايات، والحل نفسه ينفحص بفحص الكتاب
- **غير مثبت:** الالتفات السريع بأزرار اللمس: ما انجرّب بالإصبع

## الفحوصات اللي نجحت، مثل ما انكتبت

**0**

- bed 0: with one bud left the way is shut
- bed 0: every bud opened, and it opens
- bed 0: it took 2 turns, as reckoned
- bed 0: and he goes on
- bed 0: still so after a new start

**1**

- bed 1: with one bud left the way is shut
- bed 1: every bud opened, and it opens
- bed 1: it took 4 turns, as reckoned
- bed 1: and he goes on
- bed 1: still so after a new start

**2**

- bed 2: with one bud left the way is shut
- bed 2: every bud opened, and it opens
- bed 2: it took 6 turns, as reckoned
- bed 2: and he goes on
- bed 2: still so after a new start

**3**

- bed 3: with one bud left the way is shut
- bed 3: every bud opened, and it opens
- bed 3: it took 7 turns, as reckoned
- bed 3: and he goes on
- bed 3: still so after a new start

**4**

- bed 4: with one bud left the way is shut
- bed 4: every bud opened, and it opens
- bed 4: it took 7 turns, as reckoned
- bed 4: and he goes on
- bed 4: still so after a new start

**5**

- bed 5: with one bud left the way is shut
- bed 5: every bud opened, and it opens
- bed 5: it took 8 turns, as reckoned
- bed 5: and he goes on
- bed 5: still so after a new start

**6**

- bed 6: with one bud left the way is shut
- bed 6: every bud opened, and it opens
- bed 6: it took 10 turns, as reckoned
- bed 6: and he goes on
- bed 6: still so after a new start

**ending**

- the page is not there yet
- as the things stand they do not agree with the marks
- each thing where it left its mark, and the page shows
- the page is read
- and that ends the book
- the way back to the library is beside it

**rules**

- no way past the bed along the ground
- what is a storey up is not reached by a jump from under it (0)
- three steps and a turn, what is behind him takes its step, and what is gold and before him (7)
- a turn made sooner changes nothing (7)
- the plant he stands by stays
- from its top it goes back to the soil, and its crown with it

**side**

- the door before the sixth bed leads to the garland, and its far door is shut
- out of their order they do not make it
- and it is set back as it was
- it never outgrows its string
- the seasons in their order, it comes out as drawn
- and its door comes out past the sixth bed
- the sealed door waits for its pages
- bed 2: once it is still he climbs to its page
- bed 6: once it is still he climbs to its page
- both pages found over the top, it opens
- and leads to the long garland
- it comes out as drawn too
- and the way to the page is free
- both stay settled after a new start

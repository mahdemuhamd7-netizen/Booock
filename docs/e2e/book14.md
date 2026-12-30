# تقرير الكتاب 14: الطفل الذي ينسى النوم

30 كانون الأول 2026. فحص آلي بالمحرك، بلا موبايل وبلا لاعب حقيقي.

**النتيجة:** ماكو عطل حرج ولا عالي. 60 فحص خاص بالكتاب و12 فحص لطريق الكتاب من المكتبة، ولا واحد فشل.

## شنو انفحص

| الجانب | الحالة | الدليل |
|---|---|---|
| الدخول | مثبت | ينفتح بدوره بعد اللي گبله، يوگف عند بابه، الكلام الأول يخلص ويگدر يتحرك (`tests/test_journey.gd`) |
| الاستكشاف | مثبت | كل درجة وطلعة تنعبر بالاتجاهين (`tests/test_layout.gd`)، والأماكن الـ7 توصل بالمشي |
| الألغاز | مثبت | كل غرفة انحلت بالأزرار (`tests/test_book14.gd`)، و`tools/find_told_room` هو اللي حسب حلها |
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
| 1 | آخر ما حُكي | 34 | لا |
| 2 | لعبة تحركت | 34 | لا |
| 3 | ما يخاف فقدانه | 34 | لا |
| 4 | الخزانة العالية | 34 | لا |
| 5 | تحت البطانية | 34 | لا |
| 6 | ليلة طويلة | 34 | لا |
| 7 | الحكاية كلها | 34 | لا |

## اللعب الغريب

- 238 محاولة عبور عشوائية باتجاه الباب، تبدأ من أماكن وصل إلها اللعب نفسه، ويه الاندفاع وإيقاف الزمن وين ما اللعبة تسمح: **ولا وحدة عبرت**.
- لاعب عشوائي (من مرحلة التصليح السابقة): يضرب ويوگف مؤقت ويطلع ويدخل بأي لحظة، وينرمى فوگ كل حفرة ويرجع لأرض ثابتة.
- تسد اللعبة بعد عُشر ثانية من لمس النهاية: يرجع ويكمل.
- الانحباس: `tools/find_told_room` ما يقبل غرفة ينحبس بيها اللاعب، ومراجعة الألغاز (29 كانون الأول) عادت حساب الغرف. ما انعاد الحساب اليوم، لأن الغرف ما تغيرت.

## الأعطال

ما لگينا.

## غير مثبت

- **غير مثبت:** اللعب على موبايل حقيقي: الأزرار، السرعة، الحرارة، الصوت
- **غير مثبت:** لاعب حقيقي يحل الألغاز لأول مرة: الفهم، والصعوبة، وهدف الـ40 دقيقة
- **غير مثبت:** لعب الكتاب ورا الكتب كلها بجلسة وحدة. فحص الطريق يعلّم الألغاز محلولة ويفحص الدخول والنهايات، والحل نفسه ينفحص بفحص الكتاب

## الفحوصات اللي نجحت، مثل ما انكتبت

**0**

- room 0: before the child is met for the last time the way is shut
- room 0: the child is met, and it opens
- room 0: it took 2 tellings, as reckoned
- room 0: and he goes on
- room 0: still so after a new start

**1**

- room 1: before the child is met for the last time the way is shut
- room 1: the child is met, and it opens
- room 1: it took 3 tellings, as reckoned
- room 1: and he goes on
- room 1: still so after a new start

**2**

- room 2: before the child is met for the last time the way is shut
- room 2: the child is met, and it opens
- room 2: it took 5 tellings, as reckoned
- room 2: and he goes on
- room 2: still so after a new start

**3**

- room 3: before the child is met for the last time the way is shut
- room 3: the child is met, and it opens
- room 3: it took 6 tellings, as reckoned
- room 3: and he goes on
- room 3: still so after a new start

**4**

- room 4: before the child is met for the last time the way is shut
- room 4: the child is met, and it opens
- room 4: it took 7 tellings, as reckoned
- room 4: and he goes on
- room 4: still so after a new start

**5**

- room 5: before the child is met for the last time the way is shut
- room 5: the child is met, and it opens
- room 5: it took 9 tellings, as reckoned
- room 5: and he goes on
- room 5: still so after a new start

**6**

- room 6: before the child is met for the last time the way is shut
- room 6: the child is met, and it opens
- room 6: it took 9 tellings, as reckoned
- room 6: and he goes on
- room 6: still so after a new start

**ending**

- the pictures do not lie as they did, and there is no tale to keep
- pulled in their order, they do
- the tale is kept
- and that ends the book
- the way back to the library is beside it

**rules**

- no way past the room along the ground
- what is a storey up is not reached by a jump from under it
- of pictures that overlap, the one told last is the one that is (10080 of 10080)
- telling alone opens no way
- the picture told last is not told again

**side**

- the door before the sixth room leads to the cube, and its far door is shut
- it is set back as it was
- however it is rolled, it lies on no square that would not take it
- rolled along its way, it lies as it should
- and its door comes out past the sixth room
- the sealed door waits for its pages
- room 2: once it is still he climbs to its page
- room 6: once it is still he climbs to its page
- both pages found over the top, it opens
- and leads to the harder cube
- it lies as it should too
- and the way to the page is free
- both stay settled after a new start

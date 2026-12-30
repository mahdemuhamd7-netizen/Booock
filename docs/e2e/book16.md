# تقرير الكتاب 16: الكاتب المجهول

30 كانون الأول 2026. فحص آلي بالمحرك، بلا موبايل وبلا لاعب حقيقي.

**النتيجة:** ماكو عطل حرج ولا عالي. 80 فحص خاص بالكتاب و12 فحص لطريق الكتاب من المكتبة، ولا واحد فشل.

## شنو انفحص

| الجانب | الحالة | الدليل |
|---|---|---|
| الدخول | مثبت | ينفتح بدوره بعد اللي گبله, والجناح مقفول لحد ما يخلص الجناح السابق، يوگف عند بابه، الكلام الأول يخلص ويگدر يتحرك (`tests/test_journey.gd`) |
| الاستكشاف | مثبت | كل درجة وطلعة تنعبر بالاتجاهين (`tests/test_layout.gd`)، والأماكن الـ8 توصل بالمشي |
| الألغاز | مثبت | كل غرفة انحلت بالأزرار (`tests/test_book16.gd`)، و`tools/find_laws` هو اللي حسب حلها |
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
| 1 | الباب والجسر | 34 | لا |
| 2 | كلمة لشيئين | 34 | لا |
| 3 | طابق أعلى | 34 | لا |
| 4 | الجهة الأخرى من السطر | 34 | لا |
| 5 | كلمة تقلب ما بعدها | 34 | لا |
| 6 | قانون عن الرحّال | 34 | لا |
| 7 | كلمة تحت البياض | 34 | لا |
| 8 | صفحة الكاتب | 34 | لا |

## اللعب الغريب

- 272 محاولة عبور عشوائية باتجاه الباب، تبدأ من أماكن وصل إلها اللعب نفسه، ويه الاندفاع وإيقاف الزمن وين ما اللعبة تسمح: **ولا وحدة عبرت**.
- لاعب عشوائي (من مرحلة التصليح السابقة): يضرب ويوگف مؤقت ويطلع ويدخل بأي لحظة، وينرمى فوگ كل حفرة ويرجع لأرض ثابتة.
- تسد اللعبة بعد عُشر ثانية من لمس النهاية: يرجع ويكمل.
- الانحباس: الكلمة تنشال وترجع، بس الأداة ما تطلع رقم للانحباس بهذا الكتاب. اللعب العشوائي رجع للباب من أغلب الأماكن.

## الأعطال

ما لگينا.

## غير مثبت

- **غير مثبت:** اللعب على موبايل حقيقي: الأزرار، السرعة، الحرارة، الصوت
- **غير مثبت:** لاعب حقيقي يحل الألغاز لأول مرة: الفهم، والصعوبة، وهدف الـ40 دقيقة
- **غير مثبت:** لعب الكتاب ورا الكتب كلها بجلسة وحدة. فحص الطريق يعلّم الألغاز محلولة ويفحص الدخول والنهايات، والحل نفسه ينفحص بفحص الكتاب
- **غير مثبت:** وضوح الجمل بالإنگليزي والعربي على شاشة صغيرة: ما انفحص هالمرة

## الفحوصات اللي نجحت، مثل ما انكتبت

**0**

- room 0: before the last word the door is shut
- room 0: the last word moved, it opens
- room 0: words handled 4 times, as reckoned
- room 0: and he goes on
- room 0: still so after a new start

**1**

- room 1: before the last word the door is shut
- room 1: the last word moved, it opens
- room 1: words handled 6 times, as reckoned
- room 1: and he goes on
- room 1: still so after a new start

**2**

- room 2: before the last word the door is shut
- room 2: the last word moved, it opens
- room 2: words handled 10 times, as reckoned
- room 2: and he goes on
- room 2: still so after a new start

**3**

- room 3: before the last word the door is shut
- room 3: the last word moved, it opens
- room 3: words handled 10 times, as reckoned
- room 3: and he goes on
- room 3: still so after a new start

**4**

- room 4: before the last word the door is shut
- room 4: the last word moved, it opens
- room 4: words handled 16 times, as reckoned
- room 4: and he goes on
- room 4: still so after a new start

**5**

- room 5: before the last word the door is shut
- room 5: the last word moved, it opens
- room 5: words handled 8 times, as reckoned
- room 5: and he goes on
- room 5: still so after a new start

**6**

- room 6: before the last word the door is shut
- room 6: the last word moved, it opens
- room 6: words handled 14 times, as reckoned
- room 6: and he goes on
- room 6: still so after a new start

**7**

- room 7: before the last word the door is shut
- room 7: the last word moved, it opens
- room 7: words handled 14 times, as reckoned
- room 7: and he goes on
- room 7: still so after a new start

**ending**

- what was gathered is read, and that ends the book
- and he may go
- the way back to the library is beside it

**rules**

- no way past the room along the ground
- room 0: the ink puts it back as it was
- room 1: the ink puts it back as it was
- room 2: the ink puts it back as it was
- room 3: the ink puts it back as it was
- room 4: the ink puts it back as it was
- room 5: the ink puts it back as it was
- room 6: the ink puts it back as it was
- room 7: the ink puts it back as it was
- the rooms are as their laws say, and no word is lost (4555 moves, 0 wrong, 0 lost)
- the door with word 0
- the door with word 0, not
- the door with word 1
- the door with word 1, not
- the door with word 2
- the door with word 2, not
- the door with word 3
- the door with word 3, not
- a word is in his hand
- out of the room, it is back in its place
- fourteen or fewer books finished, the white wall stands
- all fifteen, and it cracks

**side**

- the door before the fifth room leads to the shelf of sheets, and its far door is shut
- laid the other way about they do not
- each can be lifted off again
- laid in their order they give the drawing
- and its door comes out past the fifth room
- the sealed door waits for its pages
- room 2: once it is still he climbs to its page
- room 6: once it is still he climbs to its page
- both pages found over the top, it opens
- and leads to the seven sheets
- they give theirs too
- and the way to the page is free
- both stay settled after a new start

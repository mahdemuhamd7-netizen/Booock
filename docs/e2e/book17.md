# تقرير الكتاب 17: الصفحة البيضاء

30 كانون الأول 2026. فحص آلي بالمحرك، بلا موبايل وبلا لاعب حقيقي.

**النتيجة:** ماكو عطل حرج ولا عالي. 81 فحص خاص بالكتاب و12 فحص لطريق الكتاب من المكتبة، ولا واحد فشل.

## شنو انفحص

| الجانب | الحالة | الدليل |
|---|---|---|
| الدخول | مثبت | ينفتح بدوره بعد اللي گبله، يوگف عند بابه، الكلام الأول يخلص ويگدر يتحرك (`tests/test_journey.gd`) |
| الاستكشاف | مثبت | كل درجة وطلعة تنعبر بالاتجاهين (`tests/test_layout.gd`)، والأماكن الـ8 توصل بالمشي |
| الألغاز | مثبت | كل غرفة انحلت بالأزرار (`tests/test_book17.gd`)، و`tools/find_threads` هو اللي حسب حلها |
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
| 1 | عالمان | 34 | لا |
| 2 | خيط لا يقطع خيطاً | 34 | لا |
| 3 | ثلاثة عوالم | 34 | لا |
| 4 | أربعة عوالم | 34 | لا |
| 5 | أكثر من طريق | 34 | لا |
| 6 | البياض أقرب | 34 | لا |
| 7 | أطول الخيوط | 34 | لا |
| 8 | العوالم كلها | 34 | لا |

## اللعب الغريب

- 272 محاولة عبور عشوائية باتجاه الباب، تبدأ من أماكن وصل إلها اللعب نفسه، ويه الاندفاع وإيقاف الزمن وين ما اللعبة تسمح: **ولا وحدة عبرت**.
- لاعب عشوائي (من مرحلة التصليح السابقة): يضرب ويوگف مؤقت ويطلع ويدخل بأي لحظة، وينرمى فوگ كل حفرة ويرجع لأرض ثابتة.
- تسد اللعبة بعد عُشر ثانية من لمس النهاية: يرجع ويكمل.
- الانحباس: اكو ترتيب خيوط ما ينحل، بس الخيط ينشال واكو لافتة إعادة. الأماكن اللي بالشك انفحصت لوحدها ورجع منها كلها.

## الأعطال

| الدرجة | العطل | الحالة |
|---|---|---|
| منخفض | اكو ترتيب خيوط ما ينحل، بس الخيط ينشال واكو لافتة إعادة، فماكو انحباس | مفتوح |

## غير مثبت

- **غير مثبت:** اللعب على موبايل حقيقي: الأزرار، السرعة، الحرارة، الصوت
- **غير مثبت:** لاعب حقيقي يحل الألغاز لأول مرة: الفهم، والصعوبة، وهدف الـ40 دقيقة
- **غير مثبت:** لعب الكتاب ورا الكتب كلها بجلسة وحدة. فحص الطريق يعلّم الألغاز محلولة ويفحص الدخول والنهايات، والحل نفسه ينفحص بفحص الكتاب
- **غير مثبت:** ربط الخيوط باللمس: ما انجرّب بالإصبع

## الفحوصات اللي نجحت، مثل ما انكتبت

**0**

- room 0: one thread short, the door is shut
- room 0: all tied, it opens and the whiteness is gone
- room 0: as few threads as can be, and none over another
- room 0: and he goes on
- room 0: still so after a new start

**1**

- room 1: one thread short, the door is shut
- room 1: all tied, it opens and the whiteness is gone
- room 1: as few threads as can be, and none over another
- room 1: and he goes on
- room 1: still so after a new start

**2**

- room 2: one thread short, the door is shut
- room 2: all tied, it opens and the whiteness is gone
- room 2: as few threads as can be, and none over another
- room 2: and he goes on
- room 2: still so after a new start

**3**

- room 3: one thread short, the door is shut
- room 3: all tied, it opens and the whiteness is gone
- room 3: as few threads as can be, and none over another
- room 3: and he goes on
- room 3: still so after a new start

**4**

- room 4: one thread short, the door is shut
- room 4: all tied, it opens and the whiteness is gone
- room 4: as few threads as can be, and none over another
- room 4: and he goes on
- room 4: still so after a new start

**5**

- room 5: one thread short, the door is shut
- room 5: all tied, it opens and the whiteness is gone
- room 5: as few threads as can be, and none over another
- room 5: and he goes on
- room 5: still so after a new start

**6**

- room 6: one thread short, the door is shut
- room 6: all tied, it opens and the whiteness is gone
- room 6: as few threads as can be, and none over another
- room 6: and he goes on
- room 6: still so after a new start

**7**

- room 7: one thread short, the door is shut
- room 7: all tied, it opens and the whiteness is gone
- room 7: as few threads as can be, and none over another
- room 7: and he goes on
- room 7: still so after a new start

**ending**

- the page is read, and that ends the book
- and he may go
- the way back to the library is beside it

**rules**

- no way past the room along the ground
- room 0: begun again, all is as it was
- room 1: begun again, all is as it was
- room 2: begun again, all is as it was
- room 3: begun again, all is as it was
- room 4: begun again, all is as it was
- room 5: begun again, all is as it was
- room 6: begun again, all is as it was
- room 7: begun again, all is as it was
- no thread over another nor between two worlds, and the whiteness comes on as told (3189 touches, 0 wrong)
- standing still, it does not come on
- it has him: the room is white again and he stands before it
- gone from the room, it begins anew

**side**

- the door before the fifth room leads to the names, and its far door is shut
- begun again, all are white
- before name 0 they are not all there
- before name 1 they are not all there
- before name 2 they are not all there
- before name 3 they are not all there
- before name 4 they are not all there
- each touched as often as it asks, all are plain at once
- and its door comes out past the fifth room
- the sealed door waits for its pages
- room 1: once it is joined he climbs to its page
- room 5: once it is joined he climbs to its page
- both pages found over the top, it opens
- and leads to the seven names
- before name 5 they are not all there
- before name 6 they are not all there
- and the way to the page is free
- both stay settled after a new start

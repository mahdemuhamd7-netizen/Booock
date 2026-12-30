# تقرير الكتاب 12: البحر المقلوب

30 كانون الأول 2026. فحص آلي بالمحرك، بلا موبايل وبلا لاعب حقيقي.

**النتيجة:** ماكو عطل حرج ولا عالي. 63 فحص خاص بالكتاب و12 فحص لطريق الكتاب من المكتبة، ولا واحد فشل.

## شنو انفحص

| الجانب | الحالة | الدليل |
|---|---|---|
| الدخول | مثبت | ينفتح بدوره بعد اللي گبله، يوگف عند بابه، الكلام الأول يخلص ويگدر يتحرك (`tests/test_journey.gd`) |
| الاستكشاف | مثبت | كل درجة وطلعة تنعبر بالاتجاهين (`tests/test_layout.gd`)، والأماكن الـ7 توصل بالمشي |
| الألغاز | مثبت | كل غرفة انحلت بالأزرار (`tests/test_book12.gd`)، و`tools/find_turned_sea` هو اللي حسب حلها |
| الأسرار | مثبت | صفحتان مخفيتان، والباب المختوم ما يفتح إلا بيها كلها، ووراه غرفة سر انحلت |
| لغز العالگ | مثبت | الباب الجانبي يودي للغز بديل، وحله يطلّعك ورا اللغز الصعب، واللغز الصعب يبقى غير محلول |
| التقدم | مثبت | ما يكتمل گبل نهايته، والأبواب تفتح بحل مكانها بس |
| القدرات | مثبت | ينكسب بنهاية هذا الكتاب. مثبت إنه مو موجود گبله، وموجود بعده |
| المخارج | مثبت | باب البداية وباب النهاية، والنهاية ترجّعه للمكتبة. والاختصار بعد الإكمال موجود |
| المكافأة | مثبت | يتسجل الكتاب مكتمل، ويفتح الجناح التالي، ومعاه الاندفاع |
| الحفظ والتحميل | مثبت | ينسد بالنص ويرجع لأول مكان غير محلول (`tests/test_resume.gd`)، وينسد بنص النهاية ويظل يگدر يكمل |
| الرجوع بعد الإكمال | مثبت | ينفتح من جديد ويگدر يتحرك ويطلع |

## مكان مكان

| # | المكان | محاولات العبور بلا حل | عبر؟ |
|---|---|---|---|
| 1 | أول غطسة | 34 | لا |
| 2 | حوضان | 34 | لا |
| 3 | ماء واحد لا يزيد | 34 | لا |
| 4 | ثلاثة أحواض | 34 | لا |
| 5 | تيارات الماء والضوء | 34 | لا |
| 6 | الجزر المعلقة | 34 | لا |
| 7 | المنارة المقلوبة | 34 | لا |

## اللعب الغريب

- 238 محاولة عبور عشوائية باتجاه الباب، تبدأ من أماكن وصل إلها اللعب نفسه، ويه الاندفاع وإيقاف الزمن وين ما اللعبة تسمح: **ولا وحدة عبرت**.
- لاعب عشوائي (من مرحلة التصليح السابقة): يضرب ويوگف مؤقت ويطلع ويدخل بأي لحظة، وينرمى فوگ كل حفرة ويرجع لأرض ثابتة.
- تسد اللعبة بعد عُشر ثانية من لمس النهاية: يرجع ويكمل.
- الانحباس: `tools/find_turned_sea` ما يقبل غرفة ينحبس بيها اللاعب، ومراجعة الألغاز (29 كانون الأول) عادت حساب الغرف. ما انعاد الحساب اليوم، لأن الغرف ما تغيرت.

## الأعطال

ما لگينا.

## غير مثبت

- **غير مثبت:** اللعب على موبايل حقيقي: الأزرار، السرعة، الحرارة، الصوت
- **غير مثبت:** لاعب حقيقي يحل الألغاز لأول مرة: الفهم، والصعوبة، وهدف الـ40 دقيقة
- **غير مثبت:** لعب الكتاب ورا الكتب كلها بجلسة وحدة. فحص الطريق يعلّم الألغاز محلولة ويفحص الدخول والنهايات، والحل نفسه ينفحص بفحص الكتاب
- **غير مثبت:** السباحة بالمقلوب بأزرار اللمس: ما انجرّبت بالإصبع

## الفحوصات اللي نجحت، مثل ما انكتبت

**0**

- harbour 0: with one light left the way is shut
- harbour 0: every light lit, and it opens
- harbour 0: it took 3 pours, as reckoned
- harbour 0: and he goes on
- harbour 0: still so after a new start

**1**

- harbour 1: with one light left the way is shut
- harbour 1: every light lit, and it opens
- harbour 1: it took 5 pours, as reckoned
- harbour 1: and he goes on
- harbour 1: still so after a new start

**2**

- harbour 2: with one light left the way is shut
- harbour 2: every light lit, and it opens
- harbour 2: it took 7 pours, as reckoned
- harbour 2: and he goes on
- harbour 2: still so after a new start

**3**

- harbour 3: with one light left the way is shut
- harbour 3: every light lit, and it opens
- harbour 3: it took 9 pours, as reckoned
- harbour 3: and he goes on
- harbour 3: still so after a new start

**4**

- harbour 4: with one light left the way is shut
- harbour 4: every light lit, and it opens
- harbour 4: it took 10 pours, as reckoned
- harbour 4: and he goes on
- harbour 4: still so after a new start

**5**

- harbour 5: with one light left the way is shut
- harbour 5: every light lit, and it opens
- harbour 5: it took 14 pours, as reckoned
- harbour 5: and he goes on
- harbour 5: still so after a new start

**6**

- harbour 6: with one light left the way is shut
- harbour 6: every light lit, and it opens
- harbour 6: it took 16 pours, as reckoned
- harbour 6: and he goes on
- harbour 6: still so after a new start

**ending**

- the record is found
- and that ends the book
- the way back to the library is beside it

**rules**

- no way past the harbour along the ground
- in the water he falls up, in the air down (36 of 36)
- and jumps from under a floor as he does from one
- a dry basin has nothing to pour
- a tap takes one row here and puts it there
- turned over, his feet are above him
- and turned back he is as he was
- the dash is not for these halls, on a second reading either
- a gate on a float is shut while its basin's water stands at its row (10 of 10)
- a new start sets him on his feet

**side**

- the door before the sixth harbour leads to the box, and its far door is shut
- they move when it is tipped
- and are set back as they lay
- tipped as reckoned, all lie where they should
- and its door comes out past the sixth harbour
- the sealed door waits for its pages
- harbour 2: with the sea drawn back he climbs to its page
- harbour 6: with the sea drawn back he climbs to its page
- both pages found under the sea's bed, it opens
- and leads to the bed of the sea
- the greater box is settled
- and the way to the page is free
- both stay settled after a new start

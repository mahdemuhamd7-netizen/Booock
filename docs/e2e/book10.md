# تقرير الكتاب 10: المملكة الزجاجية

30 كانون الأول 2026. فحص آلي بالمحرك، بلا موبايل وبلا لاعب حقيقي.

**النتيجة:** ماكو عطل حرج ولا عالي. 56 فحص خاص بالكتاب و13 فحص لطريق الكتاب من المكتبة، ولا واحد فشل.

## شنو انفحص

| الجانب | الحالة | الدليل |
|---|---|---|
| الدخول | مثبت | ينفتح بدوره بعد اللي گبله, والجناح مقفول لحد ما يخلص الجناح السابق، يوگف عند بابه، الكلام الأول يخلص ويگدر يتحرك (`tests/test_journey.gd`) |
| الاستكشاف | مثبت | كل درجة وطلعة تنعبر بالاتجاهين (`tests/test_layout.gd`)، والأماكن الـ7 توصل بالمشي |
| الألغاز | مثبت | كل غرفة انحلت بالأزرار (`tests/test_book10.gd`)، و`tools/find_glass_hall` هو اللي حسب حلها |
| الأسرار | مثبت | صفحتان مخفيتان، والباب المختوم ما يفتح إلا بيها كلها، ووراه غرفة سر انحلت |
| لغز العالگ | مثبت | الباب الجانبي يودي للغز بديل، وحله يطلّعك ورا اللغز الصعب، واللغز الصعب يبقى غير محلول |
| التقدم | مثبت | ما يكتمل گبل نهايته، والأبواب تفتح بحل مكانها بس |
| القدرات | مثبت | إيقاف الزمن موجود. الاندفاع مو موجود بعد (ينكسب بالكتاب 12) |
| المخارج | مثبت | باب البداية وباب النهاية، والنهاية ترجّعه للمكتبة. والاختصار بعد الإكمال موجود |
| المكافأة | مثبت | يتسجل الكتاب مكتمل |
| الحفظ والتحميل | مثبت | ينسد بالنص ويرجع لأول مكان غير محلول (`tests/test_resume.gd`)، وينسد بنص النهاية ويظل يگدر يكمل |
| الرجوع بعد الإكمال | مثبت | ينفتح من جديد ويگدر يتحرك ويطلع |

## مكان مكان

| # | المكان | محاولات العبور بلا حل | عبر؟ |
|---|---|---|---|
| 1 | ضوء واحد | 34 | لا |
| 2 | ضوءان | 34 | لا |
| 3 | حاجز من ضوء | 34 | لا |
| 4 | لون من لونين | 34 | لا |
| 5 | زجاج تحت زجاج | 34 | لا |
| 6 | السجلات | 34 | لا |
| 7 | قاعة العرش | 34 | لا |

## اللعب الغريب

- 238 محاولة عبور عشوائية باتجاه الباب، تبدأ من أماكن وصل إلها اللعب نفسه، ويه الاندفاع وإيقاف الزمن وين ما اللعبة تسمح: **ولا وحدة عبرت**.
- لاعب عشوائي (من مرحلة التصليح السابقة): يضرب ويوگف مؤقت ويطلع ويدخل بأي لحظة، وينرمى فوگ كل حفرة ويرجع لأرض ثابتة.
- تسد اللعبة بعد عُشر ثانية من لمس النهاية: يرجع ويكمل.
- الانحباس: `tools/find_glass_hall` ما يقبل غرفة ينحبس بيها اللاعب، ومراجعة الألغاز (29 كانون الأول) عادت حساب الغرف. ما انعاد الحساب اليوم، لأن الغرف ما تغيرت.

## الأعطال

ما لگينا.

## غير مثبت

- **غير مثبت:** اللعب على موبايل حقيقي: الأزرار، السرعة، الحرارة، الصوت
- **غير مثبت:** لاعب حقيقي يحل الألغاز لأول مرة: الفهم، والصعوبة، وهدف الـ40 دقيقة
- **غير مثبت:** لعب الكتاب ورا الكتب كلها بجلسة وحدة. فحص الطريق يعلّم الألغاز محلولة ويفحص الدخول والنهايات، والحل نفسه ينفحص بفحص الكتاب
- **غير مثبت:** تمييز ألوان الضوء لواحد عنده عمى ألوان: الأشكال مختلفة، بس ما انجرّب ويه شخص

## الفحوصات اللي نجحت، مثل ما انكتبت

**0**

- hall 0: with one record left the way is shut
- hall 0: every record read, and it opens
- hall 0: it took 3 turns, as reckoned
- hall 0: and he goes on
- hall 0: still so after a new start

**1**

- hall 1: with one record left the way is shut
- hall 1: every record read, and it opens
- hall 1: it took 6 turns, as reckoned
- hall 1: and he goes on
- hall 1: still so after a new start

**2**

- hall 2: with one record left the way is shut
- hall 2: every record read, and it opens
- hall 2: it took 8 turns, as reckoned
- hall 2: and he goes on
- hall 2: still so after a new start

**3**

- hall 3: with one record left the way is shut
- hall 3: every record read, and it opens
- hall 3: it took 9 turns, as reckoned
- hall 3: and he goes on
- hall 3: still so after a new start

**4**

- hall 4: with one record left the way is shut
- hall 4: every record read, and it opens
- hall 4: it took 10 turns, as reckoned
- hall 4: and he goes on
- hall 4: still so after a new start

**5**

- hall 5: with one record left the way is shut
- hall 5: every record read, and it opens
- hall 5: it took 13 turns, as reckoned
- hall 5: and he goes on
- hall 5: still so after a new start

**6**

- hall 6: with one record left the way is shut
- hall 6: every record read, and it opens
- hall 6: it took 17 turns, as reckoned
- hall 6: and he goes on
- hall 6: still so after a new start

**ending**

- the records are read
- and that ends the book
- the way back to the library is beside it

**rules**

- no way past the hall along the ground
- glass bears him in its light and lets him fall without it (39 of 39)
- red and green meet as yellow, and red glass lets only red through
- beneath a pane only its own colour is left, beside it all of them
- dark glass fades in any light, and the light goes on through it
- one colour is enough to fade it
- and with no light at all it is there

**side**

- the door before the sixth hall leads to the rose, and its far door is shut
- the discs turned as asked, it is settled
- and its door comes out past the sixth hall
- the sealed door waits for its pages
- hall 2: there is glass under its hidden page
- hall 6: there is glass under its hidden page
- both pages found over the highest boards, it opens
- and leads to the crown's shadow
- turned until its shadow is the one shown, it is settled
- and the way to the page is free
- both stay settled after a new start

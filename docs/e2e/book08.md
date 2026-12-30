# تقرير الكتاب 8: المدينة النائمة

30 كانون الأول 2026. فحص آلي بالمحرك، بلا موبايل وبلا لاعب حقيقي.

**النتيجة:** ماكو عطل حرج ولا عالي. 62 فحص خاص بالكتاب و12 فحص لطريق الكتاب من المكتبة، ولا واحد فشل.

## شنو انفحص

| الجانب | الحالة | الدليل |
|---|---|---|
| الدخول | مثبت | ينفتح بدوره بعد اللي گبله، يوگف عند بابه، الكلام الأول يخلص ويگدر يتحرك (`tests/test_journey.gd`) |
| الاستكشاف | مثبت | كل درجة وطلعة تنعبر بالاتجاهين (`tests/test_layout.gd`)، والأماكن الـ7 توصل بالمشي |
| الألغاز | مثبت | كل غرفة انحلت بالأزرار (`tests/test_book8.gd`)، و`tools/find_sleeping_street` هو اللي حسب حلها |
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
| 1 | نهار عادي | 34 | لا |
| 2 | على رؤوس الأصابع | 34 | لا |
| 3 | شموع | 34 | لا |
| 4 | الصحوة تنتقل | 34 | لا |
| 5 | التهويدة | 34 | لا |
| 6 | نوافذ | 34 | لا |
| 7 | المدينة كلها | 34 | لا |

## اللعب الغريب

- 238 محاولة عبور عشوائية باتجاه الباب، تبدأ من أماكن وصل إلها اللعب نفسه، ويه الاندفاع وإيقاف الزمن وين ما اللعبة تسمح: **ولا وحدة عبرت**.
- لاعب عشوائي (من مرحلة التصليح السابقة): يضرب ويوگف مؤقت ويطلع ويدخل بأي لحظة، وينرمى فوگ كل حفرة ويرجع لأرض ثابتة.
- تسد اللعبة بعد عُشر ثانية من لمس النهاية: يرجع ويكمل.
- الانحباس: `tools/find_sleeping_street` ما يقبل غرفة ينحبس بيها اللاعب، ومراجعة الألغاز (29 كانون الأول) عادت حساب الغرف. ما انعاد الحساب اليوم، لأن الغرف ما تغيرت.

## الأعطال

ما لگينا.

## غير مثبت

- **غير مثبت:** اللعب على موبايل حقيقي: الأزرار، السرعة، الحرارة، الصوت
- **غير مثبت:** لاعب حقيقي يحل الألغاز لأول مرة: الفهم، والصعوبة، وهدف الـ40 دقيقة
- **غير مثبت:** لعب الكتاب ورا الكتب كلها بجلسة وحدة. فحص الطريق يعلّم الألغاز محلولة ويفحص الدخول والنهايات، والحل نفسه ينفحص بفحص الكتاب
- **غير مثبت:** الأصوات اللي تنسمع جوّه الجرس: انفحص إنها تشتغل بوقتها، مو إنها تنسمع زين

## الفحوصات اللي نجحت، مثل ما انكتبت

**0**

- street 0: with one window left the gate is shut
- street 0: every window looked through, and it opens
- street 0: it took 2 noises, as reckoned
- street 0: and he goes on along the street
- street 0: still so after a new start

**1**

- street 1: with one window left the gate is shut
- street 1: every window looked through, and it opens
- street 1: it took 6 noises, as reckoned
- street 1: and he goes on along the street
- street 1: still so after a new start

**2**

- street 2: with one window left the gate is shut
- street 2: every window looked through, and it opens
- street 2: it took 8 noises, as reckoned
- street 2: and he goes on along the street
- street 2: still so after a new start

**3**

- street 3: with one window left the gate is shut
- street 3: every window looked through, and it opens
- street 3: it took 8 noises, as reckoned
- street 3: and he goes on along the street
- street 3: still so after a new start

**4**

- street 4: with one window left the gate is shut
- street 4: every window looked through, and it opens
- street 4: it took 9 noises, as reckoned
- street 4: and he goes on along the street
- street 4: still so after a new start

**5**

- street 5: with one window left the gate is shut
- street 5: every window looked through, and it opens
- street 5: it took 12 noises, as reckoned
- street 5: and he goes on along the street
- street 5: still so after a new start

**6**

- street 6: with one window left the gate is shut
- street 6: every window looked through, and it opens
- street 6: it took 15 noises, as reckoned
- street 6: and he goes on along the street
- street 6: still so after a new start

**ending**

- the proof is read
- and that ends the book
- the way back to the library is beside it

**rules**

- a house startled awake wakes the one it calls to
- a noise burns one candle of each house it does not reach
- a house already awake calls to nobody
- the lullaby puts to sleep, and is no noise
- jumped over, the boards say nothing
- trodden on, they wake their house
- standing still, nothing changes however long he waits
- left alone, the street sleeps again
- dreams bear and let go, and windows of a waking house are closed (27 of 27)
- no way past the gate along the ground

**side**

- the door before the street of windows leads under the bell
- along the ground there is no way out of it
- run without listening, it wakes and lets him fall
- walked while the bell sounds, it carries him over
- and its door comes out past the street of windows
- the sealed door waits for its pages
- CandlesPage: there is a board under it
- LastPage: there is a board under it
- both pages found over the highest boards, it opens
- and leads to the eight bells
- rung one after another as they stand, the city goes back to sleep
- rung in an order that fits, the whole city is awake at once
- and the way to the page is free
- both stay settled after a new start

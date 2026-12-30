# تقرير الكتاب 4: الظل الحي

30 كانون الأول 2026. فحص آلي بالمحرك، بلا موبايل وبلا لاعب حقيقي.

**النتيجة:** ماكو عطل حرج ولا عالي. 78 فحص خاص بالكتاب و13 فحص لطريق الكتاب من المكتبة، ولا واحد فشل.

## شنو انفحص

| الجانب | الحالة | الدليل |
|---|---|---|
| الدخول | مثبت | ينفتح بدوره بعد اللي گبله, والجناح مقفول لحد ما يخلص الجناح السابق، يوگف عند بابه، الكلام الأول يخلص ويگدر يتحرك (`tests/test_journey.gd`) |
| الاستكشاف | مثبت | كل درجة وطلعة تنعبر بالاتجاهين (`tests/test_layout.gd`)، والأماكن الـ9 توصل بالمشي |
| الألغاز | مثبت | انلعبت كلها بالأزرار من الأول للأخير (`tests/test_book4.gd`) |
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
| 1 | باب المدينة | 34 | لا |
| 2 | جسر من ظل | 34 | لا |
| 3 | البابان | 34 | لا |
| 4 | الظل الكبير | 34 | لا |
| 5 | بلا ضوء | 34 | لا |
| 6 | درج النفس | 34 | لا |
| 7 | ظلال أطول من البيوت | 34 | لا |
| 8 | ظل بلا صاحب | 34 | لا |
| 9 | الشيء المفقود | 34 | لا |

## اللعب الغريب

- 306 محاولة عبور عشوائية باتجاه الباب، تبدأ من أماكن وصل إلها اللعب نفسه، ويه الاندفاع وإيقاف الزمن وين ما اللعبة تسمح: **ولا وحدة عبرت**.
- لاعب عشوائي (من مرحلة التصليح السابقة): يضرب ويوگف مؤقت ويطلع ويدخل بأي لحظة، وينرمى فوگ كل حفرة ويرجع لأرض ثابتة.
- تسد اللعبة بعد عُشر ثانية من لمس النهاية: يرجع ويكمل.
- الانحباس: ماكو حساب شامل لكل الوضعيات بهذا الكتاب. اللعب العشوائي رجع للباب من أغلب الأماكن، وما ثبت أي انحباس.

## الأعطال

ما لگينا.

## غير مثبت

- **غير مثبت:** اللعب على موبايل حقيقي: الأزرار، السرعة، الحرارة، الصوت
- **غير مثبت:** لاعب حقيقي يحل الألغاز لأول مرة: الفهم، والصعوبة، وهدف الـ40 دقيقة
- **غير مثبت:** لعب الكتاب ورا الكتب كلها بجلسة وحدة. فحص الطريق يعلّم الألغاز محلولة ويفحص الدخول والنهايات، والحل نفسه ينفحص بفحص الكتاب
- **غير مثبت:** سرعة الظل ورا اللاعب: مثبتة بالأرقام، بس ما أعرف إذا تحسها عادلة

## الفحوصات اللي نجحت، مثل ما انكتبت

**all**

- no shadow of his own before a lamp is lit
- the far door is shut without a shadow
- a lamp lit, his shadow rises
- the shadow comes to the stone after him
- through the door it holds open
- and he can always go back through it
- the dark takes him back: 1896
- the two-second lamp leaves no time
- with the six-second lamp, across both: 2631
- the bars stop him
- the shadow walks on past the bars, over a shadow, to the stone
- the bridge holds while he crosses: 973
- the first gap is behind him
- the lamp at 150: the shadow does not get across
- the lamp at 650: the shadow does not get across
- the shadow stands at the end of the pillar's shadow: 181
- it leaps the break and reaches the stone
- over the second gap: 2401
- the one-second lamp: the shadow is not through
- the bars in the floor drop the shadow to the street below
- he goes back to the stone in time and the shadow is through its door
- his door, held by the shadow kept behind its own: 1003, shadow 919
- through the second door: 1763, shadow 1806
- close to the lamp the shadow is a giant
- it leaps to the high shelf and its stone gives
- through the first gate
- the lamp left behind: it passes the arch, too small for the shelf
- drawn along too soon: too great for the arch
- drawn along between the two: small, then great
- through the second gate: 2143
- without the lamp the dark takes him back
- by the light the door is shut
- the lamp out: no shadow, and the door opens
- lit in the doorway: it cannot close on him
- walked straight out, the shadow walks out after him
- a few steps in and back: the door shuts it in on the stone
- up the step
- over the roof before the shadow leaves: 867
- a fall ends the walk for both: 210
- the shadow is in the street below
- running straight on does not do: 17 15
- one way walked, right for both: 19.20 17.72
- and the gate is open
- leaping by where the light is now fails
- leaping by where it will be in three seconds: up both shadows
- up the longer row by where the light is now: fails
- four shadows up, four seconds ahead
- through the second gate: 2312
- alone, or left at the start, it only begins again
- kept company from the first step to the last, it stays
- his shadow is below, beside it: 1602
- walking along with it, his shadow comes three seconds late
- the walk known by heart and begun before it does
- the way is open
- one cord, two shadows
- leaning on the bars alone does nothing
- the cord calls both back to him
- three stones at once: [574, 698, 1216]
- a thing with a shadow of its own is not the one
- the one that casts none is given back
- the archive, and the book is done
- its lines have gone out before him
- what was opened is open when he comes back
- the far door is shut at first
- in at the chess room
- the pale piece moves at once, the dark one not yet
- the pieces set back
- nineteen moves bring both home
- out behind the stair, which it does not solve
- the view is the book's again
- a page hidden in a wall of shadow
- a page the dark covers
- both pages open the sealed door
- one cord, three shadows
- four stones at once: [344, 639, 996, 1246]
- and back to the book

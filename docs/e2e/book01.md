# تقرير الكتاب 1: الساعات المتوقفة

30 كانون الأول 2026. فحص آلي بالمحرك، بلا موبايل وبلا لاعب حقيقي.

**النتيجة:** ماكو عطل حرج ولا عالي. 141 فحص خاص بالكتاب و13 فحص لطريق الكتاب من المكتبة، ولا واحد فشل.

## شنو انفحص

| الجانب | الحالة | الدليل |
|---|---|---|
| الدخول | مثبت | يفتح من أول اللعبة، يوگف عند بابه، الكلام الأول يخلص ويگدر يتحرك (`tests/test_journey.gd`) |
| الاستكشاف | مثبت | كل درجة وطلعة تنعبر بالاتجاهين (`tests/test_layout.gd`)، والأماكن الـ12 توصل بالمشي |
| الألغاز | مثبت | انلعبت كلها بالأزرار من الأول للأخير (`tests/test_book1.gd`) |
| الأسرار | مثبت | 5 صفحات مخفية، والباب المختوم ما يفتح إلا بيها كلها، ووراه غرفة سر انحلت |
| لغز العالگ | مثبت | الباب الجانبي يودي للغز بديل، وحله يطلّعك ورا اللغز الصعب، واللغز الصعب يبقى غير محلول |
| التقدم | مثبت | ما يكتمل گبل نهايته، والأبواب تفتح بحل مكانها بس |
| القدرات | مثبت | ينكسب بهذا الكتاب، وفحص الكتاب يستخدمه بألغازه |
| المخارج | مثبت | باب البداية وباب النهاية، والنهاية ترجّعه للمكتبة. والاختصار بعد الإكمال موجود |
| المكافأة | مثبت | يتسجل الكتاب مكتمل، ومعاه إيقاف الزمن |
| الحفظ والتحميل | مثبت | ينسد بالنص ويرجع لأول مكان غير محلول (`tests/test_resume.gd`)، وينسد بنص النهاية ويظل يگدر يكمل |
| الرجوع بعد الإكمال | مثبت | ينفتح من جديد ويگدر يتحرك ويطلع |

## مكان مكان

| # | المكان | محاولات العبور بلا حل | عبر؟ |
|---|---|---|---|
| 1 | بوابة المدينة | 34 | لا |
| 2 | ساحة الظل | 34 | لا |
| 3 | غرف الرمل | 34 | لا |
| 4 | ساحة اللحظة | 34 | لا |
| 5 | القناة الساكنة | 34 | لا |
| 6 | جدار العتبات | 34 | لا |
| 7 | ساحة البرج | 34 | لا |
| 8 | برج الأجراس | 34 | لا |
| 9 | قاعة الرقّاص | 34 | لا |
| 10 | غرفة التروس | 34 | لا |
| 11 | غرفة ضوء القمر | 34 | لا |
| 12 | وجه الساعة | 34 | لا |

## اللعب الغريب

- 408 محاولة عبور عشوائية باتجاه الباب، تبدأ من أماكن وصل إلها اللعب نفسه، ويه الاندفاع وإيقاف الزمن وين ما اللعبة تسمح: **ولا وحدة عبرت**.
- لاعب عشوائي (من مرحلة التصليح السابقة): يضرب ويوگف مؤقت ويطلع ويدخل بأي لحظة، وينرمى فوگ كل حفرة ويرجع لأرض ثابتة.
- تسد اللعبة بعد عُشر ثانية من لمس النهاية: يرجع ويكمل.
- الانحباس: ماكو حساب شامل لكل الوضعيات بهذا الكتاب. اللعب العشوائي رجع للباب من أغلب الأماكن، وما ثبت أي انحباس.

## الأعطال

ما لگينا.

## غير مثبت

- **غير مثبت:** اللعب على موبايل حقيقي: الأزرار، السرعة، الحرارة، الصوت
- **غير مثبت:** لاعب حقيقي يحل الألغاز لأول مرة: الفهم، والصعوبة، وهدف الـ40 دقيقة
- **غير مثبت:** لعب الكتاب ورا الكتب كلها بجلسة وحدة. فحص الطريق يعلّم الألغاز محلولة ويفحص الدخول والنهايات، والحل نفسه ينفحص بفحص الكتاب
- **غير مثبت:** ضربة النزول على الأجراس والطيور: اللعب الآلي يسويها، بس الإحساس بيها بالإصبع ما انجرّب

## الفحوصات اللي نجحت، مثل ما انكتبت

**all**

- the first real book can be entered from the start
- the broken bridge drops him in the pit
- and the far side is out of reach
- steps bring him back up (824.0747, 599.9252)
- the lever starts the first quarter
- the second is still asleep
- the whole bridge bears him across
- the ground wheel sets the hours: 4
- up the first ledge (1935.102, 509.9252)
- the second (1815.102, 419.9252)
- and the balcony (1927.925, 329.9252)
- a wrong time does nothing
- passing over the right time is not enough
- the balcony wheel sets the minutes: 14
- the gate waits for the hands to rest
- ten past four: the court wakes and the gate opens
- through the gate
- the first chamber stands full of sand (3490.999, 599.9914)
- the wheel runs the sand to the other side
- the rising sand carries him up (3602.926, 259.924)
- a page is hidden behind the wall up there
- over the wall, down and out (4709.816, 599.9252)
- up the second pair, even from its doorway (4791.0, 259.9252)
- down into the fourth chamber (5384.787, 599.9708)
- and up to the terrace (5910.79, 259.9252)
- its lever wakes the third quarter
- the fourth chamber's sand ran home by itself behind him
- with the clock right, the sand he turns up stays (5358.779, 259.9979)
- back out of the second pair (4677.976, 599.9252)
- through the sand gate and down (6142.252, 599.9393)
- the story's opening is told among the townsfolk
- and he can move again
- the way on is shut until he has noticed them
- looked at on an ordinary beat, nothing is different
- noticed on their odd beat, all three show their moment
- and the story goes on
- the way to the tower opens
- into the still water: he is set back on the near bank (7190.0, 600.0)
- a slash into the still water leaves a frozen crown (7369.724, 671.9518)
- and he lands on it (7369.724, 671.9518)
- three crowns across the canal [139.72412109375, 297.44580078125, 459.08447265625] (7689.084, 671.9901)
- and he steps up onto the far bank (7804.752, 599.9252)
- the canal's way is set for good
- a fall into the canal never leaves him stuck below (7190.0, 600.0)
- and the crowns still carry him over (7804.113, 599.9252)
- two knocks are not its knock: the house knocks its own way back
- and its knock shows on the lintel: short, long, short
- knocked back the same, the door is opened from inside
- inside lies a page
- up on the step (7850.343, 499.9252)
- and onto the roof (7959.953, 395.9252)
- no stopping of time yet
- the pocket watch on the roof gives the stopping of time
- and its button goes with it
- a page of how to play tells what the watch does
- down past the house (8164.009, 599.965)
- the wall stands in the way
- time holds
- and the ledges hold with it
- up onto the ledge at 500 (8422.718, 499.9927)
- up onto the ledge at 405 (8422.107, 404.9961)
- up onto the ledge at 310 (8421.496, 309.9961)
- up onto the ledge at 215 (8450.998, 214.9961)
- on top of the wall (8475.593, 139.9801)
- time runs again, and the ledges now stay out
- down the far side (8593.649, 599.9351)
- the terrace stands in the way
- held, the drops are glass
- onto drop 0 (9168.968, 510.7328)
- onto drop 1 (9238.69, 434.2869)
- onto drop 2 (9308.412, 357.8424)
- onto drop 3 (9378.134, 281.3979)
- up on the terrace (9459.855, 259.9797)
- time runs again, and the water keeps its stair
- down the terrace's far side (9613.91, 599.9756)
- on to the bell tower (9891.912, 599.9252)
- the tower plays 3 notes
- a wrong bell only plays it again
- the tower plays 4 notes
- after the tune the tower falls silent and waits for the times
- out of the times' order, the round starts again
- rung in the order of the times: the last gate opens
- and back at the city gate, a page now lies where nothing was
- and lets him through
- the lock holds the last stair shut
- the star dial set to 11
- the moon dial set to 4
- the sun dial set to 8
- three hours right: the lock gives
- the moon street clock tells its dial's hour
- the sun street clock tells its dial's hour
- the star street clock tells its dial's hour
- the gallery's wall stands in the way
- on the ledge (11773.01, 509.9252)
- a slash on the held bob and up onto the gallery (11871.9, 349.9252)
- down into the clockwork (12053.95, 599.9756)
- the clockwork door holds
- four pinnings of 256 reach the ledge, one but for two idle holes: [146, 178, 210, 242]
- on the upper step of the way in (11980.0, 419.9835)
- the screen stops the leap (12139.79, 599.9252)
- round once, and it stops
- pinned [false, true, false, false, true, false, false, true], 16
- the chain sets it going
- up the columns in one turn, onto the ledge (12738.93, 119.9759)
- and the door winds up
- the light falls nowhere at first
- the eye's door holds
- mirror 0 turned (12886.93, 599.9435)
- mirror 1 turned (13104.93, 599.9435)
- mirror 5 turned (12996.93, 599.9252)
- the light reaches the eye
- and the stair to the dial opens
- the dial's door holds
- turned to [10, 0] from [1, 0], he on 0 (244.9951, -0.074829)
- turned to [7, 0] from [10, 0], he on 0 (270.9971, -0.074829)
- wound, and waiting for time
- turned to [10, 0] from [7, 0], he on 1 (-166.5195, -320.0113)
- turned to [2, 0] from [10, 0], he on 1 (162.5703, -320.0113)
- turned to [5, 0] from [2, 0], he on 0 (340.5723, -0.074829)
- turned to [3, 10] from [5, 0], he on 1 (189.1924, -225.011)
- turned to [6, 10] from [3, 10], he on 0 (339.1943, -0.074829)
- turned to [10, 1] from [6, 10], he on 1 (-167.3242, -320.0074)
- turned to [2, 1] from [10, 1], he on 1 (161.7656, -320.0074)
- turned to [0, 3] from [2, 1], he on 1 (9.220703, -415.0748)
- turned to [0, 0] from [0, 3], he on 0 (10.94238, -300.0672)
- both hands at midnight
- up to the page
- the book is not finished before the page is read
- the torn page is read: the book is finished
- and he is free to go back
- everything stays mended on a later visit
- time still runs, and the wheels rest
- the canal's crowns and the door stay set
- the late page is found where the walk began
- slashing down from bird to bird, he reaches the roof and its page (6811.925, 299.9252)
- GuideGate says how to play
- GuidePuzzles says how to play
- GuideSlash says how to play
- every line of how to play has its English
- every bell of the moments carries a townsperson's sign

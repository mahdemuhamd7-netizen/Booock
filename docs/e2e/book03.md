# تقرير الكتاب 3: الغد

30 كانون الأول 2026. فحص آلي بالمحرك، بلا موبايل وبلا لاعب حقيقي.

**النتيجة:** ماكو عطل حرج ولا عالي. 59 فحص خاص بالكتاب و12 فحص لطريق الكتاب من المكتبة، ولا واحد فشل.

## شنو انفحص

| الجانب | الحالة | الدليل |
|---|---|---|
| الدخول | مثبت | ينفتح بدوره بعد اللي گبله، يوگف عند بابه، الكلام الأول يخلص ويگدر يتحرك (`tests/test_journey.gd`) |
| الاستكشاف | مثبت | كل درجة وطلعة تنعبر بالاتجاهين (`tests/test_layout.gd`)، والأماكن الـ8 توصل بالمشي |
| الألغاز | مثبت | انلعبت كلها بالأزرار من الأول للأخير (`tests/test_book3.gd`) |
| الأسرار | مثبت | صفحتان مخفيتان، والباب المختوم ما يفتح إلا بيها كلها، ووراه غرفة سر انحلت |
| لغز العالگ | مثبت | الباب الجانبي يودي للغز بديل، وحله يطلّعك ورا اللغز الصعب، واللغز الصعب يبقى غير محلول |
| التقدم | مثبت | ما يكتمل گبل نهايته، والأبواب تفتح بحل مكانها بس |
| القدرات | مثبت | إيقاف الزمن موجود. الاندفاع مو موجود بعد (ينكسب بالكتاب 12) |
| المخارج | مثبت | باب البداية وباب النهاية، والنهاية ترجّعه للمكتبة. والاختصار بعد الإكمال موجود |
| المكافأة | مثبت | يتسجل الكتاب مكتمل، ويفتح الجناح التالي |
| الحفظ والتحميل | مثبت | ينسد بالنص ويرجع لأول مكان غير محلول (`tests/test_resume.gd`)، وينسد بنص النهاية ويظل يگدر يكمل |
| الرجوع بعد الإكمال | مثبت | ينفتح من جديد ويگدر يتحرك ويطلع |

## مكان مكان

| # | المكان | محاولات العبور بلا حل | عبر؟ |
|---|---|---|---|
| 1 | باب الغد | 34 | لا |
| 2 | المفترق | 34 | لا |
| 3 | ورشة البنّاء | 34 | لا |
| 4 | ممر الخطر | 34 | لا |
| 5 | ساحة العربات | 34 | لا |
| 6 | ساعة الفجر | 34 | لا |
| 7 | ثلاث صباحات | 34 | لا |
| 8 | الغرفة الأخيرة | 34 | لا |

## اللعب الغريب

- 272 محاولة عبور عشوائية باتجاه الباب، تبدأ من أماكن وصل إلها اللعب نفسه، ويه الاندفاع وإيقاف الزمن وين ما اللعبة تسمح: **ولا وحدة عبرت**. بمكانين انحل اللغز بالصدفة أثناء العشوائي (5 مرات): هذا حل، مو عبور.
- لاعب عشوائي (من مرحلة التصليح السابقة): يضرب ويوگف مؤقت ويطلع ويدخل بأي لحظة، وينرمى فوگ كل حفرة ويرجع لأرض ثابتة.
- تسد اللعبة بعد عُشر ثانية من لمس النهاية: يرجع ويكمل.
- الانحباس: ماكو حساب شامل لكل الوضعيات بهذا الكتاب. اللعب العشوائي رجع للباب من أغلب الأماكن، وما ثبت أي انحباس.

## الأعطال

ما لگينا.

## غير مثبت

- **غير مثبت:** اللعب على موبايل حقيقي: الأزرار، السرعة، الحرارة، الصوت
- **غير مثبت:** لاعب حقيقي يحل الألغاز لأول مرة: الفهم، والصعوبة، وهدف الـ40 دقيقة
- **غير مثبت:** لعب الكتاب ورا الكتب كلها بجلسة وحدة. فحص الطريق يعلّم الألغاز محلولة ويفحص الدخول والنهايات، والحل نفسه ينفحص بفحص الكتاب
- **غير مثبت:** اللغز اللي يحتاج يومين أو ثلاثة: مثبت حله، بس ما أعرف إذا اللاعب يفهم الفكرة لوحده

## الفحوصات اللي نجحت، مثل ما انكتبت

**all**

- the book begins today
- the seedling is watered
- through the dawn arch into tomorrow
- up the tree's branches: (662.002, 317.9955)
- a hidden page in the tree's top
- on top of the cliff
- back to today to choose
- the lamp is lit
- tomorrow's city is full of life
- he has seen the city empty and thriving
- over the bridge built by tomorrow
- the living city's crowd holds the gate
- the sluice opened from the far bank
- back over the boat, the bridge drawn up (1300.0, 600.0)
- the lamp put out
- over the empty city's floating timbers (1753.165, 599.9683)
- through the empty city's open gate
- one way of twelve serves both days: [[2, true, true]]
- wall and boards by tomorrow: 1 true false
- up on the ledge (3449.62, 399.9252)
- one day further
- the plaster never dried behind the shut window
- back to today
- the window open, and the bricks hold the ladder's foot
- through the dry door the day after: (3651.165, 399.9252)
- today in the corridor
- the loose post knocked upright under the beam
- the valve shut
- tomorrow: the beam holds and the floor is dry
- out through the door the keeper opened
- the market bell rung
- tomorrow is a market day
- over the held carts and out by the lowered gate: (6220.916, 599.9252)
- today at the clock
- two ways of 27 lift the float and clear the doorway: 2
- one and two drops lift the float, and leave the bar down
- four in the tower and two in the small basin: 3 2
- the float carries him up into tomorrow: (6839.021, 260.0)
- through the doorway his shape stood in
- one decision of 27 serves all three mornings: [[1, 1, 1]]
- the first arch leads to the still morning
- from the barge at the first ring the still morning's bolt is drawn (8000.797, 554.9252)
- the ring changed today, tomorrow is another and the bolt shoots back
- a stone aboard and the sail at its first notch
- morning 0
- its bolt is drawn from the barge (778.5581, -0.074829)
- morning 1
- its bolt is drawn from the barge (829.8052, -0.074829)
- morning 2
- three bolts drawn in one tomorrow: the door opens
- over the basin and through the door (1412.002, -0.074829)
- the loose leaves gathered today
- the three pages read: the book is complete
- the way out is there
- all eight places settled
- the tree stands today too, once climbed
- the bridge and the open gate stay
- the page over the square is reached from its ground

# تقرير الكتاب 2: أمس

30 كانون الأول 2026. فحص آلي بالمحرك، بلا موبايل وبلا لاعب حقيقي.

**النتيجة:** ماكو عطل حرج ولا عالي. 87 فحص خاص بالكتاب و12 فحص لطريق الكتاب من المكتبة، ولا واحد فشل.

## شنو انفحص

| الجانب | الحالة | الدليل |
|---|---|---|
| الدخول | مثبت | ينفتح بدوره بعد اللي گبله، يوگف عند بابه، الكلام الأول يخلص ويگدر يتحرك (`tests/test_journey.gd`) |
| الاستكشاف | مثبت | كل درجة وطلعة تنعبر بالاتجاهين (`tests/test_layout.gd`)، والأماكن الـ7 توصل بالمشي |
| الألغاز | مثبت | انلعبت كلها بالأزرار من الأول للأخير (`tests/test_book2.gd`) |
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
| 1 | باب الوصول | 34 | لا |
| 2 | ساحة الغبار | 34 | لا |
| 3 | بيت الرسالة | 34 | لا |
| 4 | سوق الأمس | 34 | لا |
| 5 | ممر الآثار | 34 | لا |
| 6 | غرفة الكسور | 34 | لا |
| 7 | غرفة السجل | 34 | لا |

## اللعب الغريب

- 238 محاولة عبور عشوائية باتجاه الباب، تبدأ من أماكن وصل إلها اللعب نفسه، ويه الاندفاع وإيقاف الزمن وين ما اللعبة تسمح: **ولا وحدة عبرت**.
- لاعب عشوائي (من مرحلة التصليح السابقة): يضرب ويوگف مؤقت ويطلع ويدخل بأي لحظة، وينرمى فوگ كل حفرة ويرجع لأرض ثابتة.
- تسد اللعبة بعد عُشر ثانية من لمس النهاية: يرجع ويكمل.
- الانحباس: ماكو حساب شامل لكل الوضعيات بهذا الكتاب. اللعب العشوائي رجع للباب من أغلب الأماكن، وما ثبت أي انحباس.

## الأعطال

| الدرجة | العطل | الحالة |
|---|---|---|
| منخفض | سلّم أمس فوگ الحفرة يسدها من فوگ. ما لگينا طريقة يصير بيها اللاعب جوّه والسلّم فوگه، فما انحسب عطل | مفتوح |

## غير مثبت

- **غير مثبت:** اللعب على موبايل حقيقي: الأزرار، السرعة، الحرارة، الصوت
- **غير مثبت:** لاعب حقيقي يحل الألغاز لأول مرة: الفهم، والصعوبة، وهدف الـ40 دقيقة
- **غير مثبت:** لعب الكتاب ورا الكتب كلها بجلسة وحدة. فحص الطريق يعلّم الألغاز محلولة ويفحص الدخول والنهايات، والحل نفسه ينفحص بفحص الكتاب
- **غير مثبت:** سوق الأمس: الحساب گال اكو اختصار بإيقاف الزمن، وانسد بمراجعة الألغاز. ما رجعت حسبته هالمرة، بس اللعب الآلي ما لگه

## الفحوصات اللي نجحت، مثل ما انكتبت

**all**

- the arrival line is the story's own first sentence
- the broken door blocks the way (870.9997, 599.9914)
- a touch sends the door back to yesterday, whole and open
- through the doorway
- and only then the sound of its breaking reaches him
- the boards on their bracket are out of a jump's reach from the street
- the ladder goes back across the pit
- up on the broken cart, past the pit (1604.707, 519.9968)
- the cart goes back, and the ladder comes home to today
- the cart carried him back over the pit with it (1239.707, 519.9968)
- from it, the window's ledge and the hidden page (1313.508, 429.9252)
- and back on it (1231.786, 519.9719)
- from the cart the boards are in reach: they lean where they leaned
- and the cart going home bears him over the pit again (1596.786, 519.9719)
- up the plank to the high street (1973.024, 349.9252)
- the letter is read before its writer wrote it
- the mantel's order is the letter's own, less the two that leaked in
- picked up jug
- picked up cup
- picked up candle
- picked up vase
- the mantel stands as the letter tells it: ["jug", "cup", "candle", "vase"]
- the back door lets him through
- with the shutter up the crate slides back into the pit, to be tried again
- a plate by the pit's edge
- sinks the shutter in the crate's way
- the gate's plate gives a little under him, and no more: it waits for his trace
- his footprints keep the walk, with both the places he stood
- the shutter stands again when he leaves
- his trace from yesterday goes to the pit's plate first and keeps the shutter down
- one plate is not enough
- time held at the pit's edge
- a way of ink over the pit, kept wet while time stands
- the heavy plate does not go down for a person
- the crate goes back up the way it fell, onto the heavy plate
- and his trace, its first errand done, has gone back to hold the gate's plate
- both plates down: the gate lets him on
- the wet trail was a memory from elsewhere: back to the start
- up on the first ledge (4884.898, 509.9252)
- the cane on the wrong side is another man's walk
- up on the second ledge (4951.73, 419.9252)
- his own walk goes through the first wall (5114.0, 600.0)
- carrying the box, deep steps and no cane: through the second (5484.0, 600.0)
- the dust remembers a doorway in the last wall
- and through it (5854.0, 600.0)
- a foot where no print is: back to the first step (5956.01, 599.9252)
- over the gap in the prints (6094.065, 599.9947)
- he stood there a while; leaving that out is another walk
- stood, and turned back (6253.754, 599.9252)
- up on the ledge (6207.408, 509.9252)
- across to the other ledge (6353.129, 509.9948)
- the walk and its trace are one: the door stands open (6503.713, 599.9252)
- and he goes through it (6601.681, 599.9252)
- a cracked tile bears him (6791.701, 599.9252)
- and falls behind him
- over the edge: the room goes back to how it stood (6590.0, 600.0)
- over the first onto the sand-cracked one (6846.35, 599.9252)
- from the tile's edge he looks to the second one on: 4
- one fallen tile stands as yesterday
- tile 3 left whole for the way back (7112.922, 599.9252)
- sending another back, the first falls again
- the key, with a way back left standing (7461.392, 599.9252)
- back over the gap (7233.045, 599.9252)
- looking back to the second one on: 5
- not before the lock is turned (6677.576, 599.9252)
- the key turns, and every tile stands for good
- at the far end the floor's own crack gives way
- down into the passage (7439.331, 899.9252)
- up the shaft to the record room (8155.147, 599.9759)
- the key whole again as yesterday: the third piece was never part of it
- but by the sun alone its shadow hangs small and low
- the candle burns, and the key is broken again: one thing at a time
- the bow in his hand
- on the last peg the sun lands it in place, but too small
- nearer the flame its shadow fills the outline
- the stray piece's shadow has teeth the lock does not know
- the ledgers piled as yesterday, and the candle out
- up on the pile (8195.761, 499.9839)
- up on the shelf (8128.52, 409.9252)
- the true bit in his hand
- changed for the stray one, and the bow waits for its light
- the candle burning again: two shadows, one key, and the lock turns
- the record ends the book
- the way out is there
- all seven places settled
- the door, the ladder and the plank stay as yesterday
- the doors and the case stay open

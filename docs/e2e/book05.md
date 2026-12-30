# تقرير الكتاب 5: الضوء الأخير

30 كانون الأول 2026. فحص آلي بالمحرك، بلا موبايل وبلا لاعب حقيقي.

**النتيجة:** ماكو عطل حرج ولا عالي. 86 فحص خاص بالكتاب (چان مكتوب 102، لأن أول 16 بالقائمة جوّه مكررة) و12 فحص لطريق الكتاب من المكتبة، ولا واحد فشل.

## شنو انفحص

| الجانب | الحالة | الدليل |
|---|---|---|
| الدخول | مثبت | ينفتح بدوره بعد اللي گبله، يوگف عند بابه، الكلام الأول يخلص ويگدر يتحرك (`tests/test_journey.gd`) |
| الاستكشاف | مثبت | كل درجة وطلعة تنعبر بالاتجاهين (`tests/test_layout.gd`)، والأماكن الـ7 توصل بالمشي |
| الألغاز | مثبت | كل غرفة انحلت بالأزرار (`tests/test_book5.gd`)، و`tools/find_light` هو اللي حسب حلها |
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
| 1 | أول شعلة | 34 | لا |
| 2 | شعلتان | 34 | لا |
| 3 | الجدار الكذاب | 34 | لا |
| 4 | الثلج والحبل | 34 | لا |
| 5 | الصحن النحاس | 34 | لا |
| 6 | الذي يمشي في الظلام | 34 | لا |
| 7 | المنارة الأخيرة | 34 | لا |

## اللعب الغريب

- 238 محاولة عبور عشوائية باتجاه الباب، تبدأ من أماكن وصل إلها اللعب نفسه، ويه الاندفاع وإيقاف الزمن وين ما اللعبة تسمح: **ولا وحدة عبرت**.
- لاعب عشوائي (من مرحلة التصليح السابقة): يضرب ويوگف مؤقت ويطلع ويدخل بأي لحظة، وينرمى فوگ كل حفرة ويرجع لأرض ثابتة.
- تسد اللعبة بعد عُشر ثانية من لمس النهاية: يرجع ويكمل.
- الانحباس: `tools/find_light` ما يقبل غرفة ينحبس بيها اللاعب، ومراجعة الألغاز (29 كانون الأول) عادت حساب الغرف. ما انعاد الحساب اليوم، لأن الغرف ما تغيرت.

## الأعطال

ما لگينا.

## غير مثبت

- **غير مثبت:** اللعب على موبايل حقيقي: الأزرار، السرعة، الحرارة، الصوت
- **غير مثبت:** لاعب حقيقي يحل الألغاز لأول مرة: الفهم، والصعوبة، وهدف الـ40 دقيقة
- **غير مثبت:** لعب الكتاب ورا الكتب كلها بجلسة وحدة. فحص الطريق يعلّم الألغاز محلولة ويفحص الدخول والنهايات، والحل نفسه ينفحص بفحص الكتاب
- **غير مثبت:** هل الظلمة واضحة على شاشة موبايل بالشمس: ما انفحص

## الفحوصات اللي نجحت، مثل ما انكتبت

****

- the stones by a burning holder are there
- the stones no flame reaches are not
- the moment it is taken, they are gone
- with one in his hand he cannot take another
- a fall takes him back to the holder he last touched, the flame still his
- a flame carried off its floor goes back to its holder
- a wall stands only while it is lit
- one lantern of two does not open the door
- floor 0 opens by its answer, on foot (33 s)
- floor 0: once open, every stone stays and every wall is gone
- floor 0: he walks out through the door
- floor 0: the stair takes him to the next
- floor 1 opens by its answer, on foot (69 s)
- floor 1: once open, every stone stays and every wall is gone
- floor 1: he walks out through the door
- floor 1: the stair takes him to the next

**0**

- floor 0 opens by its answer, on foot (33 s)
- floor 0: once open, every stone stays and every wall is gone
- floor 0: he walks out through the door
- floor 0: the stair takes him to the next
- floor 0: still open after a new start
- floor 0: and its holders ask for nothing

**1**

- floor 1 opens by its answer, on foot (69 s)
- floor 1: once open, every stone stays and every wall is gone
- floor 1: he walks out through the door
- floor 1: the stair takes him to the next
- floor 1: still open after a new start
- floor 1: and its holders ask for nothing

**2**

- floor 2 opens by its answer, on foot (81 s)
- floor 2: once open, every stone stays and every wall is gone
- floor 2: he walks out through the door
- floor 2: the stair takes him to the next
- floor 2: still open after a new start
- floor 2: and its holders ask for nothing

**3**

- floor 3 opens by its answer, on foot (54 s)
- floor 3: once open, every stone stays and every wall is gone
- floor 3: he walks out through the door
- floor 3: the stair takes him to the next
- floor 3: still open after a new start
- floor 3: and its holders ask for nothing

**4**

- floor 4 opens by its answer, on foot (67 s)
- floor 4: once open, every stone stays and every wall is gone
- floor 4: he walks out through the door
- floor 4: the stair takes him to the next
- floor 4: still open after a new start
- floor 4: and its holders ask for nothing

**5**

- floor 5 opens by its answer, on foot (90 s)
- floor 5: once open, every stone stays and every wall is gone
- floor 5: he walks out through the door
- floor 5: the stair takes him to the next
- floor 5: still open after a new start
- floor 5: and its holders ask for nothing

**6**

- floor 6 opens by its answer, on foot (206 s)
- floor 6: once open, every stone stays and every wall is gone
- floor 6: he walks out through the door
- floor 6: still open after a new start
- floor 6: and its holders ask for nothing
- the book is not over before its scrap is read
- the scrap can be read
- read, it ends the book, and he can go on
- the way back to the library is beside the lamp

**rules**

- the stones by a burning holder are there
- the stones no flame reaches are not
- the moment it is taken, they are gone
- with one in his hand he cannot take another
- a fall takes him back to the holder he last touched, the flame still his
- a flame carried off its floor goes back to its holder
- a wall stands only while it is lit
- one lantern of two does not open the door
- the ice is whole and the load hangs until he comes
- a flame beside ice melts it
- and it does not come back when the flame is taken
- the load comes down when its rope is burnt, and stays
- a dish by a burning holder is lit, and throws nothing where it does not face
- one turn sends its light to the other level
- the next sends it to the other side
- and with no light on it, it throws none
- in the dark it walks, and the gates stay shut
- lit off its stone it stops, and opens nothing
- lit on its stone it opens the gates
- and they shut when the light goes
- no drawing can be read in the dark
- both lanterns burning do not light it while a drawing is unread
- nor with three of the four
- nor with all four and one lantern
- what was read stays read after a new start, and the flames are back where they began

**side**

- the door by the statue's floor leads to the mirrors
- whose far door is shut
- from each of its 2046 boards the beam can still be brought home
- in 13 turns at the fewest
- turned with the buttons, the beam comes to the lighthouse
- and its door comes out behind the statue's gate, whose floor still waits
- the sealed door waits for its pages
- WallPage can be walked to
- TowerPage can be walked to
- both found, it opens
- and leads to the secret room
- with a lamp burning the stones hold nobody
- one lamp puts out the other
- and can be put out itself
- in the dark, by heart, he comes across
- both rooms stay settled after a new start

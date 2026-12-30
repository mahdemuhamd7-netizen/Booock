# تقرير الكتاب 6: المرايا السوداء

30 كانون الأول 2026. فحص آلي بالمحرك، بلا موبايل وبلا لاعب حقيقي.

**النتيجة:** لگينا عطل حرج وتصلّح. 61 فحص خاص بالكتاب و12 فحص لطريق الكتاب من المكتبة، ولا واحد فشل.

## شنو انفحص

| الجانب | الحالة | الدليل |
|---|---|---|
| الدخول | مثبت | ينفتح بدوره بعد اللي گبله، يوگف عند بابه، الكلام الأول يخلص ويگدر يتحرك (`tests/test_journey.gd`) |
| الاستكشاف | مثبت | كل درجة وطلعة تنعبر بالاتجاهين (`tests/test_layout.gd`)، والأماكن الـ7 توصل بالمشي |
| الألغاز | مثبت | كل غرفة انحلت بالأزرار (`tests/test_book6.gd`)، و`tools/find_mirror_hall` هو اللي حسب حلها |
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
| 1 | ما أمام المرآة | 34 | لا |
| 2 | وجه المرآة | 34 | لا |
| 3 | مرآتان | 34 | لا |
| 4 | الطريق الآخر | 34 | لا |
| 5 | المرآة النائمة | 34 | لا |
| 6 | المرآة الفارغة | 34 | لا |
| 7 | الصورة الواحدة | 34 | لا |

## اللعب الغريب

- 238 محاولة عبور عشوائية باتجاه الباب، تبدأ من أماكن وصل إلها اللعب نفسه، ويه الاندفاع وإيقاف الزمن وين ما اللعبة تسمح: **ولا وحدة عبرت**.
- لاعب عشوائي (من مرحلة التصليح السابقة): يضرب ويوگف مؤقت ويطلع ويدخل بأي لحظة، وينرمى فوگ كل حفرة ويرجع لأرض ثابتة.
- تسد اللعبة بعد عُشر ثانية من لمس النهاية: يرجع ويكمل.
- الانحباس: `tools/find_mirror_hall` ما يقبل غرفة ينحبس بيها اللاعب، ومراجعة الألغاز (29 كانون الأول) عادت حساب الغرف. ما انعاد الحساب اليوم، لأن الغرف ما تغيرت.

## الأعطال

| الدرجة | العطل | الحالة |
|---|---|---|
| حرج | تلمس الصورة الأخيرة، وإذا طلعت أو انسدت اللعبة خلال 3 ثواني: الكتاب ما يكتمل أبداً، والكتب من 7 إلى 18 تبقى مقفولة | تصلّح: تصلّح. والحفظ القديم اللي صار بيه هالشي هم يرجع يشتغل. `tests/test_journey.gd` يحرسه |

## غير مثبت

- **غير مثبت:** اللعب على موبايل حقيقي: الأزرار، السرعة، الحرارة، الصوت
- **غير مثبت:** لاعب حقيقي يحل الألغاز لأول مرة: الفهم، والصعوبة، وهدف الـ40 دقيقة
- **غير مثبت:** لعب الكتاب ورا الكتب كلها بجلسة وحدة. فحص الطريق يعلّم الألغاز محلولة ويفحص الدخول والنهايات، والحل نفسه ينفحص بفحص الكتاب

## الفحوصات اللي نجحت، مثل ما انكتبت

**0**

- hall 0 opens by its answer, on foot (26 s)
- hall 0: once open, he can walk to its end
- hall 0: and out through the gate
- hall 0: still open after a new start

**1**

- hall 1 opens by its answer, on foot (44 s)
- hall 1: once open, he can walk to its end
- hall 1: and out through the gate
- hall 1: still open after a new start

**2**

- hall 2 opens by its answer, on foot (53 s)
- hall 2: once open, he can walk to its end
- hall 2: and out through the gate
- hall 2: still open after a new start

**3**

- hall 3 opens by its answer, on foot (69 s)
- hall 3: once open, he can walk to its end
- hall 3: and out through the gate
- hall 3: still open after a new start

**4**

- hall 4 opens by its answer, on foot (74 s)
- hall 4: once open, he can walk to its end
- hall 4: and out through the gate
- hall 4: still open after a new start

**5**

- hall 5 opens by its answer, on foot (72 s)
- hall 5: once open, he can walk to its end
- hall 5: and out through the gate
- hall 5: still open after a new start

**6**

- hall 6 opens by its answer, on foot (103 s)
- hall 6: once open, he can walk to its end
- hall 6: and out through the gate
- hall 6: still open after a new start
- no shards, no picture
- with the last hall settled the picture can be put together
- it turns, and there is a name behind it
- and that ends the book
- the way back to the library is beside it

**rules**

- hall 0: its answer finds every shard where the mirrors put it
- hall 1: its answer finds every shard where the mirrors put it
- hall 2: its answer finds every shard where the mirrors put it
- hall 3: its answer finds every shard where the mirrors put it
- hall 4: its answer finds every shard where the mirrors put it
- hall 5: its answer finds every shard where the mirrors put it
- hall 6: its answer finds every shard where the mirrors put it
- a mirror in his hand shows nothing: the hall is only what it is
- carried out of its hall, it is back on its stand
- a fall takes him back to the last stand, the mirror still with him
- nothing on the second stand yet
- set down by one who faces left, it looks right
- and by one who faces right, left
- behind the empty mirror nothing is left
- a hall left half done begins again after a new start

**side**

- the door by the hall of the empty mirror leads to the picture
- whole again in 8 turns at the fewest
- turned with the posts, the picture is whole
- and its door comes out behind the empty mirror's gate, whose hall still waits
- the sealed door waits for its pages
- FacePage can be walked to once its hall is settled
- PicturePage can be walked to once its hall is settled
- both found, it opens
- and leads to the secret room
- the reflection begins where it should
- turning back eight times, both stand on their stones
- and the way to the page is open
- both rooms stay settled after a new start

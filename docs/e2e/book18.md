# تقرير الكتاب 18: بذرة الحبر

30 كانون الأول 2026. فحص آلي بالمحرك، بلا موبايل وبلا لاعب حقيقي.

**النتيجة:** ماكو عطل حرج ولا عالي. 143 فحص خاص بالكتاب و12 فحص لطريق الكتاب من المكتبة، ولا واحد فشل.

## شنو انفحص

| الجانب | الحالة | الدليل |
|---|---|---|
| الدخول | مثبت | ينفتح بدوره بعد اللي گبله، يوگف عند بابه، الكلام الأول يخلص ويگدر يتحرك (`tests/test_journey.gd`) |
| الاستكشاف | مثبت | كل درجة وطلعة تنعبر بالاتجاهين (`tests/test_layout.gd`)، والأماكن الـ8 توصل بالمشي |
| الألغاز | مثبت | كل غرفة انحلت بالأزرار (`tests/test_book18.gd`)، و`tools/find_seeds` هو اللي حسب حلها |
| الأسرار | مثبت | صفحتان مخفيتان، والباب المختوم ما يفتح إلا بيها كلها، ووراه غرفة سر انحلت |
| لغز العالگ | مثبت | الباب الجانبي يودي للغز بديل، وحله يطلّعك ورا اللغز الصعب، واللغز الصعب يبقى غير محلول |
| التقدم | مثبت | ما يكتمل گبل نهايته، والأبواب تفتح بحل مكانها بس |
| القدرات | مثبت | كل قدرات اللاعب متوفرة، والمحاولات العشوائية استخدمتها |
| المخارج | مثبت | باب البداية وباب النهاية، والنهاية ترجّعه للمكتبة. والاختصار بعد الإكمال موجود |
| المكافأة | مثبت | يتسجل الكتاب مكتمل، والنهايات الثلاث تنحفظ |
| الحفظ والتحميل | مثبت | ينسد بالنص ويرجع لأول مكان غير محلول (`tests/test_resume.gd`)، وينسد بنص النهاية ويظل يگدر يكمل |
| الرجوع بعد الإكمال | مثبت | ينفتح من جديد ويگدر يتحرك ويطلع |
| الزعيم: أمين الفهرس | مثبت آلياً | أربع جولات، الخسارة ترجع للجولة الأولى مثل ما اتفقنا، ولعب آلي فاز بالأربع |

## مكان مكان

| # | المكان | محاولات العبور بلا حل | عبر؟ |
|---|---|---|---|
| 1 | مرآة وبحر | 34 | لا |
| 2 | الظل يحمل | 34 | لا |
| 3 | الرسالة المطوية | 34 | لا |
| 4 | ثلاث خطوات | 34 | لا |
| 5 | ما ينبت فوقه | 34 | لا |
| 6 | كما كانت بالأمس | 34 | لا |
| 7 | المدينة تغوص | 34 | لا |
| 8 | أصل الكتابة | 34 | لا |

## اللعب الغريب

- 272 محاولة عبور عشوائية باتجاه الباب، تبدأ من أماكن وصل إلها اللعب نفسه، ويه الاندفاع وإيقاف الزمن وين ما اللعبة تسمح: **ولا وحدة عبرت**.
- لاعب عشوائي (من مرحلة التصليح السابقة): يضرب ويوگف مؤقت ويطلع ويدخل بأي لحظة، وينرمى فوگ كل حفرة ويرجع لأرض ثابتة.
- تسد اللعبة بعد عُشر ثانية من لمس النهاية: يرجع ويكمل.
- الانحباس: البذرة تنشال وترجع. مراجعة الألغاز (29 كانون الأول) حسبت وما لگت انحباس، وما انعاد الحساب اليوم. والأماكن اللي بالشك انفحصت لوحدها ورجع منها كلها.

## الأعطال

| الدرجة | العطل | الحالة |
|---|---|---|
| منخفض | الغرفة 2: قفزة صعبة توفّر بذرة وحدة من ثنتين. قرار قديم، بقى | مفتوح |

## غير مثبت

- **غير مثبت:** اللعب على موبايل حقيقي: الأزرار، السرعة، الحرارة، الصوت
- **غير مثبت:** لاعب حقيقي يحل الألغاز لأول مرة: الفهم، والصعوبة، وهدف الـ40 دقيقة
- **غير مثبت:** لعب الكتاب ورا الكتب كلها بجلسة وحدة. فحص الطريق يعلّم الألغاز محلولة ويفحص الدخول والنهايات، والحل نفسه ينفحص بفحص الكتاب
- **غير مثبت:** صعوبة أمين الفهرس على لاعب حقيقي: فاز لعب آلي بالجولات الأربع، هذا مو لاعب
- **غير مثبت:** الكتاب ينفتح حسب بذور كل الكتب. انفحص بحالات مجهزة، مو بلعب 17 كتاب ورا بعض من الصفر

## الفحوصات اللي نجحت، مثل ما انكتبت

**0**

- room 0: its seed is his
- room 0: one bud short, the door is shut
- room 0: all in bloom, it opens
- room 0: and he goes on
- room 0: still so after a new start

**1**

- room 1: its seed is his
- room 1: one bud short, the door is shut
- room 1: all in bloom, it opens
- room 1: and he goes on
- room 1: still so after a new start

**2**

- room 2: its seed is his
- room 2: one bud short, the door is shut
- room 2: all in bloom, it opens
- room 2: and he goes on
- room 2: still so after a new start

**3**

- room 3: its seed is his
- room 3: one bud short, the door is shut
- room 3: all in bloom, it opens
- room 3: and he goes on
- room 3: still so after a new start

**4**

- room 4: its seed is his
- room 4: one bud short, the door is shut
- room 4: all in bloom, it opens
- room 4: and he goes on
- room 4: still so after a new start

**5**

- room 5: its seed is his
- room 5: one bud short, the door is shut
- room 5: all in bloom, it opens
- room 5: and he goes on
- room 5: still so after a new start

**6**

- room 6: its seed is his
- room 6: one bud short, the door is shut
- room 6: all in bloom, it opens
- room 6: and he goes on
- room 6: still so after a new start

**7**

- room 7: its seed is his
- room 7: one bud short, the door is shut
- room 7: all in bloom, it opens
- room 7: and he goes on
- room 7: still so after a new start

**blows**

- a drawer is shown for a second and more before it falls
- standing still, it strikes
- one step aside, it does not
- under a ledge, it does not
- on top of that ledge, it does
- a line strikes who stands on its storey
- leapt, it does not
- nor on the storey above
- the pouch open, all stands still
- his strength gone, it begins again from the first round
- round 1: his blows come
- round 2: his blows come
- round 3: his blows come
- round 4: his blows come

**ending**

- at the garden's end stands the way to the heart of the library
- and there is somewhere behind it
- the way back to the library is beside it

**fight0**

- round 1 is won at the first try with his blows falling, by getting out of their way: 5 of 5 left

**fight1**

- round 2 is won at the first try with his blows falling, by getting out of their way: 5 of 5 left

**fight2**

- round 3 is won at the first try with his blows falling, by getting out of their way: 5 of 5 left

**fight3**

- round 4 is won at the first try with his blows falling, by getting out of their way: 2 of 5 left

**heart**

- place 1: its price comes first
- place 1: told, and nothing planted yet
- place 1: he may still go away
- place 2: its price comes first
- place 2: told, and nothing planted yet
- place 2: he may still go away
- place 3: its price comes first
- place 3: told, and nothing planted yet
- place 3: he may still go away
- ending 1 is told to its end
- ending 1: the heart of the library is changed by it
- ending 2 is told to its end
- ending 2: the heart of the library is changed by it
- ending 3 is told to its end
- ending 3: the heart of the library is changed by it

**keeper**

- he lays a law first, and that seed is his
- no way past him along the ground
- round 1 begins bare
- round 2 begins bare
- round 3 begins bare
- round 4 begins bare
- after the fourth he is calm, and the way is open
- and he goes past
- still so after a new start
- the book now opens at its last door

**planted**

- planted in place 3, its ending comes and the book is done
- and after it he is in the heart of the library
- planted in place 1, its ending comes and the book is done
- both endings are kept

**rules**

- he comes with no seeds
- no way past the room along the ground
- the first two are his as he goes in
- room 0: begun again, all is as it was
- room 1: begun again, all is as it was
- room 2: begun again, all is as it was
- room 3: begun again, all is as it was
- room 4: begun again, all is as it was
- room 5: begun again, all is as it was
- room 6: begun again, all is as it was
- room 7: begun again, all is as it was
- the rooms are as the laws make them, in their order (2400 plantings, 0 wrong)
- a bud under a ledge stays shut
- one in the moon's light opens
- and shuts when a seed goes in
- the ledge gone over to the other side, the first opens
- the pouch opens with the seeds he still has
- a tap shows what one does
- a second plants it
- it can be taken up again
- a tap beside it shuts it, and nothing is planted
- gone from the room, his seeds are with him

**side**

- the door before the fifth room leads to the shards, and its far door is shut
- begun again, all are out of the pans
- before shard 0 they are not even
- before shard 1 they are not even
- before shard 2 they are not even
- before shard 3 they are not even
- before shard 4 they are not even
- before shard 5 they are not even
- before shard 6 they are not even
- all in, the three weigh the same
- and its door comes out past the fifth room
- the sealed door waits for its pages
- room 2: once it is joined he climbs to its page
- room 6: once it is joined he climbs to its page
- both pages found over the top, it opens
- and leads to the ten shards
- before shard 7 they are not even
- before shard 8 they are not even
- before shard 9 they are not even
- and the way to the page is free
- both stay settled after a new start

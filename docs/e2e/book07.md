# تقرير الكتاب 7: الأسماء المفقودة

30 كانون الأول 2026. فحص آلي بالمحرك، بلا موبايل وبلا لاعب حقيقي.

**النتيجة:** ماكو عطل حرج ولا عالي. 62 فحص خاص بالكتاب و13 فحص لطريق الكتاب من المكتبة، ولا واحد فشل.

## شنو انفحص

| الجانب | الحالة | الدليل |
|---|---|---|
| الدخول | مثبت | ينفتح بدوره بعد اللي گبله, والجناح مقفول لحد ما يخلص الجناح السابق، يوگف عند بابه، الكلام الأول يخلص ويگدر يتحرك (`tests/test_journey.gd`) |
| الاستكشاف | مثبت | كل درجة وطلعة تنعبر بالاتجاهين (`tests/test_layout.gd`)، والأماكن الـ7 توصل بالمشي |
| الألغاز | مثبت | كل غرفة انحلت بالأزرار (`tests/test_book7.gd`)، و`tools/find_records` هو اللي حسب حلها |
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
| 1 | رف صغير | 34 | لا |
| 2 | لكل اسم صوت | 34 | لا |
| 3 | فوق وتحت | 34 | لا |
| 4 | سجلان | 34 | لا |
| 5 | الرف الفارغ | 34 | لا |
| 6 | البياض | 34 | لا |
| 7 | كل الأسماء | 34 | لا |

## اللعب الغريب

- 238 محاولة عبور عشوائية باتجاه الباب، تبدأ من أماكن وصل إلها اللعب نفسه، ويه الاندفاع وإيقاف الزمن وين ما اللعبة تسمح: **ولا وحدة عبرت**.
- لاعب عشوائي (من مرحلة التصليح السابقة): يضرب ويوگف مؤقت ويطلع ويدخل بأي لحظة، وينرمى فوگ كل حفرة ويرجع لأرض ثابتة.
- تسد اللعبة بعد عُشر ثانية من لمس النهاية: يرجع ويكمل.
- الانحباس: القاعات تمتحن قراءة السجل، والأسماء تنشال وترجع بأي وقت.

## الأعطال

ما لگينا.

## غير مثبت

- **غير مثبت:** اللعب على موبايل حقيقي: الأزرار، السرعة، الحرارة، الصوت
- **غير مثبت:** لاعب حقيقي يحل الألغاز لأول مرة: الفهم، والصعوبة، وهدف الـ40 دقيقة
- **غير مثبت:** لعب الكتاب ورا الكتب كلها بجلسة وحدة. فحص الطريق يعلّم الألغاز محلولة ويفحص الدخول والنهايات، والحل نفسه ينفحص بفحص الكتاب
- **غير مثبت:** تمييز أصوات الأسماء بسماعة الموبايل: ما انفحص (إلها علامات مرسومة هم)

## الفحوصات اللي نجحت، مثل ما انكتبت

**0**

- hall 0: two names the wrong way round, and the gate stays shut
- hall 0: every name with its owner, and it opens
- hall 0: and he goes on
- hall 0: still so after a new start

**1**

- hall 1: two names the wrong way round, and the gate stays shut
- hall 1: every name with its owner, and it opens
- hall 1: and he goes on
- hall 1: still so after a new start

**2**

- hall 2: two names the wrong way round, and the gate stays shut
- hall 2: every name with its owner, and it opens
- hall 2: and he goes on
- hall 2: still so after a new start

**3**

- hall 3: two names the wrong way round, and the gate stays shut
- hall 3: every name with its owner, and it opens
- hall 3: and he goes on
- hall 3: still so after a new start

**4**

- hall 4: two names the wrong way round, and the gate stays shut
- hall 4: every name with its owner, and it opens
- hall 4: and he goes on
- hall 4: still so after a new start

**5**

- hall 5: two names the wrong way round, and the gate stays shut
- hall 5: every name with its owner, and it opens
- hall 5: and he goes on
- hall 5: still so after a new start

**6**

- hall 6: two names the wrong way round, and the gate stays shut
- hall 6: every name with its owner, and it opens
- hall 6: and he goes on
- hall 6: still so after a new start

**ending**

- the page is read
- and that ends the book
- the way back to the library is beside it

**rules**

- hall 0: its record is true of the answer, by the game's own reading
- hall 1: its record is true of the answer, by the game's own reading
- hall 2: its record is true of the answer, by the game's own reading
- hall 3: one record true in every line, the other false in every line
- hall 4: its record is true of the answer, by the game's own reading
- hall 5: its record is true of the answer, by the game's own reading
- hall 6: one record true in every line, the other false in every line
- hall 7: its record is true of the answer, by the game's own reading
- hall 0: of every way to give the names, one alone fits the record
- hall 1: of every way to give the names, one alone fits the record
- hall 2: of every way to give the names, one alone fits the record
- hall 3: of every way to give the names, one alone fits the record
- an owner is heard by whoever stands there
- a name is taken from the shelf
- carried out of its hall, it is back on the shelf
- in the white hall a name set wipes a line
- and taken back, the line is there again
- a hall left half done begins again

**side**

- the door before the white hall leads to the calling
- it is found by thinking within its eight calls (6)
- eight calls wasted, and it begins anew
- called from the stones, it gives its name
- and its door comes out past the white hall
- the sealed door waits for its pages
- both pages found on their high boards, it opens
- and leads to the hall without his name
- every name is back, and still it is shut
- standing where he does not belong opens nothing
- standing where the record says, it opens
- and the way to the page is free
- both stay settled after a new start

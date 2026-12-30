# تقرير الكتاب 15: الأبواب السبعة

30 كانون الأول 2026. فحص آلي بالمحرك، بلا موبايل وبلا لاعب حقيقي.

**النتيجة:** ماكو عطل حرج ولا عالي. 130 فحص خاص بالكتاب و12 فحص لطريق الكتاب من المكتبة، ولا واحد فشل.

## شنو انفحص

| الجانب | الحالة | الدليل |
|---|---|---|
| الدخول | مثبت | ينفتح بدوره بعد اللي گبله، يوگف عند بابه، الكلام الأول يخلص ويگدر يتحرك (`tests/test_journey.gd`) |
| الاستكشاف | مثبت | كل درجة وطلعة تنعبر بالاتجاهين (`tests/test_layout.gd`)، والأماكن الـ7 توصل بالمشي |
| الألغاز | مثبت | كل غرفة انحلت بالأزرار (`tests/test_book15.gd`)، و`tools/find_accounts` هو اللي حسب حلها |
| الأسرار | مثبت | صفحتان مخفيتان، والباب المختوم ما يفتح إلا بيها كلها، ووراه غرفة سر انحلت |
| لغز العالگ | مثبت | الباب الجانبي يودي للغز بديل، وحله يطلّعك ورا اللغز الصعب، واللغز الصعب يبقى غير محلول |
| التقدم | مثبت | ما يكتمل گبل نهايته، والأبواب تفتح بحل مكانها بس |
| القدرات | مثبت | كل قدرات اللاعب متوفرة، والمحاولات العشوائية استخدمتها |
| المخارج | مثبت | باب البداية وباب النهاية، والنهاية ترجّعه للمكتبة. والاختصار بعد الإكمال موجود |
| المكافأة | مثبت | يتسجل الكتاب مكتمل، ويفتح الجناح التالي |
| الحفظ والتحميل | مثبت | ينسد بالنص ويرجع لأول مكان غير محلول (`tests/test_resume.gd`)، وينسد بنص النهاية ويظل يگدر يكمل |
| الرجوع بعد الإكمال | مثبت | ينفتح من جديد ويگدر يتحرك ويطلع |
| الزعيم: الحكاية المقطوعة | مثبت آلياً | كل ضربة تنتبه لها گبل ما تصيب، والخسارة تعيد نفس الجزء، ولعب آلي حذر فاز (`tests/test_boss.gd`) |

## مكان مكان

| # | المكان | محاولات العبور بلا حل | عبر؟ |
|---|---|---|---|
| 1 | بابان | 34 | لا |
| 2 | من الجهة المقابلة | 34 | لا |
| 3 | ذاكرة تبدأ من غير مكانها | 34 | لا |
| 4 | تحت الغطاء | 34 | لا |
| 5 | كلام كثير | 34 | لا |
| 6 | خيط الحبر | 34 | لا |
| 7 | مقارنة الأدلة | 34 | لا |

## اللعب الغريب

- 238 محاولة عبور عشوائية باتجاه الباب، تبدأ من أماكن وصل إلها اللعب نفسه، ويه الاندفاع وإيقاف الزمن وين ما اللعبة تسمح: **ولا وحدة عبرت**.
- لاعب عشوائي (من مرحلة التصليح السابقة): يضرب ويوگف مؤقت ويطلع ويدخل بأي لحظة، وينرمى فوگ كل حفرة ويرجع لأرض ثابتة.
- تسد اللعبة بعد عُشر ثانية من لمس النهاية: يرجع ويكمل.
- الانحباس: `tools/find_seven_ways` ما يقبل غرفة إلا إذا كل نسخة منها توصلها من أي مكان. ما انعاد الحساب اليوم، لأن الغرف ما تغيرت.

## الأعطال

ما لگينا.

## غير مثبت

- **غير مثبت:** اللعب على موبايل حقيقي: الأزرار، السرعة، الحرارة، الصوت
- **غير مثبت:** لاعب حقيقي يحل الألغاز لأول مرة: الفهم، والصعوبة، وهدف الـ40 دقيقة
- **غير مثبت:** لعب الكتاب ورا الكتب كلها بجلسة وحدة. فحص الطريق يعلّم الألغاز محلولة ويفحص الدخول والنهايات، والحل نفسه ينفحص بفحص الكتاب
- **غير مثبت:** صعوبة الزعيم «الحكاية المقطوعة» على لاعب حقيقي: فاز بيها لعب آلي حذر، هذا مو لاعب

## الفحوصات اللي نجحت، مثل ما انكتبت

**0**

- room 0: every telling can be come to, and he is back (2 of 2)
- room 0: through 4 doors, as reckoned
- room 0: one colour wrong, and the lock is barred
- room 0: what he has set stays
- room 0: a door gone through frees the lock
- room 0: set as it was, it opens
- room 0: and he goes on
- room 0: still so after a new start

**1**

- room 1: every telling can be come to, and he is back (3 of 3)
- room 1: through 6 doors, as reckoned
- room 1: one colour wrong, and the lock is barred
- room 1: what he has set stays
- room 1: a door gone through frees the lock
- room 1: set as it was, it opens
- room 1: and he goes on
- room 1: still so after a new start

**2**

- room 2: every telling can be come to, and he is back (4 of 4)
- room 2: through 8 doors, as reckoned
- room 2: one colour wrong, and the lock is barred
- room 2: what he has set stays
- room 2: a door gone through frees the lock
- room 2: set as it was, it opens
- room 2: and he goes on
- room 2: still so after a new start

**3**

- room 3: every telling can be come to, and he is back (4 of 4)
- room 3: through 9 doors, as reckoned
- room 3: one colour wrong, and the lock is barred
- room 3: what he has set stays
- room 3: a door gone through frees the lock
- room 3: set as it was, it opens
- room 3: and he goes on
- room 3: still so after a new start

**4**

- room 4: every telling can be come to, and he is back (5 of 5)
- room 4: through 12 doors, as reckoned
- room 4: one colour wrong, and the lock is barred
- room 4: what he has set stays
- room 4: a door gone through frees the lock
- room 4: set as it was, it opens
- room 4: and he goes on
- room 4: still so after a new start

**5**

- room 5: every telling can be come to, and he is back (6 of 6)
- room 5: through 14 doors, as reckoned
- room 5: one colour wrong, and the lock is barred
- room 5: what he has set stays
- room 5: a door gone through frees the lock
- room 5: set as it was, it opens
- room 5: and he goes on
- room 5: still so after a new start

**6**

- room 6: every telling can be come to, and he is back (7 of 7)
- room 6: through 17 doors, as reckoned
- room 6: one colour wrong, and the lock is barred
- room 6: what he has set stays
- room 6: a door gone through frees the lock
- room 6: set as it was, it opens
- room 6: and he goes on
- room 6: still so after a new start

**ending**

- the last door is shut until the manuscript is read
- the manuscript is read
- it opens the last door, and the book is not done yet
- and a short way from the entrance leads to it
- behind it waits the Severed Tale
- still in the same book
- when it is calm, the book is done
- and he may go

**rules**

- no way past the room along the ground
- room 0 has its doors
- room 0: inside a telling nothing is set and no lock tried
- room 0: untouched, it does not open
- room 1 has its doors
- room 1: inside a telling nothing is set and no lock tried
- room 1: untouched, it does not open
- room 2 has its doors
- room 2: inside a telling nothing is set and no lock tried
- room 2: untouched, it does not open
- room 3 has its doors
- room 3: inside a telling nothing is set and no lock tried
- room 3: untouched, it does not open
- room 4 has its doors
- room 4: inside a telling nothing is set and no lock tried
- room 4: untouched, it does not open
- room 5 has its doors
- room 5: inside a telling nothing is set and no lock tried
- room 5: untouched, it does not open
- room 6 has its doors
- room 6: inside a telling nothing is set and no lock tried
- room 6: untouched, it does not open
- each telling bends the truth only as its door does (31 of 31)
- in each telling only its own boards are (1691 looked at)
- nobody leaves the room still inside a telling
- the ledger opens
- and closes as he leaves it

**side**

- the door before the sixth room leads to the keys, and its far door is shut
- it is set back as it was
- no key turns while the lock it hangs behind is shut
- turned in their order, all are open
- and its door comes out past the sixth room
- the sealed door waits for its pages
- room 2: once it is still he climbs to its page
- room 6: once it is still he climbs to its page
- both pages found over the top, it opens
- and leads to the longer row
- all are open there too
- and the way to the page is free
- both stay settled after a new start

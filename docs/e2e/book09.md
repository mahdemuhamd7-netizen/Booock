# تقرير الكتاب 9: الرسالة الأخيرة

30 كانون الأول 2026. فحص آلي بالمحرك، بلا موبايل وبلا لاعب حقيقي.

**النتيجة:** ماكو عطل حرج ولا عالي. 56 فحص خاص بالكتاب و12 فحص لطريق الكتاب من المكتبة، ولا واحد فشل.

## شنو انفحص

| الجانب | الحالة | الدليل |
|---|---|---|
| الدخول | مثبت | ينفتح بدوره بعد اللي گبله، يوگف عند بابه، الكلام الأول يخلص ويگدر يتحرك (`tests/test_journey.gd`) |
| الاستكشاف | مثبت | كل درجة وطلعة تنعبر بالاتجاهين (`tests/test_layout.gd`)، والأماكن الـ7 توصل بالمشي |
| الألغاز | مثبت | كل غرفة انحلت بالأزرار (`tests/test_book9.gd`)، و`tools/find_folded_letter` هو اللي حسب حلها |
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
| 1 | طية واحدة | 34 | لا |
| 2 | طيتان | 34 | لا |
| 3 | السطر الناقص | 34 | لا |
| 4 | الحبر الرطب | 34 | لا |
| 5 | الظرف | 34 | لا |
| 6 | طيات متزاحمة | 34 | لا |
| 7 | الرسالة كاملة | 34 | لا |

## اللعب الغريب

- 238 محاولة عبور عشوائية باتجاه الباب، تبدأ من أماكن وصل إلها اللعب نفسه، ويه الاندفاع وإيقاف الزمن وين ما اللعبة تسمح: **ولا وحدة عبرت**.
- لاعب عشوائي (من مرحلة التصليح السابقة): يضرب ويوگف مؤقت ويطلع ويدخل بأي لحظة، وينرمى فوگ كل حفرة ويرجع لأرض ثابتة.
- تسد اللعبة بعد عُشر ثانية من لمس النهاية: يرجع ويكمل.
- الانحباس: `tools/find_folded_letter` ما يقبل غرفة ينحبس بيها اللاعب، ومراجعة الألغاز (29 كانون الأول) عادت حساب الغرف. ما انعاد الحساب اليوم، لأن الغرف ما تغيرت.

## الأعطال

ما لگينا.

## غير مثبت

- **غير مثبت:** اللعب على موبايل حقيقي: الأزرار، السرعة، الحرارة، الصوت
- **غير مثبت:** لاعب حقيقي يحل الألغاز لأول مرة: الفهم، والصعوبة، وهدف الـ40 دقيقة
- **غير مثبت:** لعب الكتاب ورا الكتب كلها بجلسة وحدة. فحص الطريق يعلّم الألغاز محلولة ويفحص الدخول والنهايات، والحل نفسه ينفحص بفحص الكتاب

## الفحوصات اللي نجحت، مثل ما انكتبت

**0**

- sheet 0: with one line left the way is shut
- sheet 0: every line read, and it opens
- sheet 0: it took 1 folds, as reckoned
- sheet 0: and he goes on
- sheet 0: still so after a new start

**1**

- sheet 1: with one line left the way is shut
- sheet 1: every line read, and it opens
- sheet 1: it took 5 folds, as reckoned
- sheet 1: and he goes on
- sheet 1: still so after a new start

**2**

- sheet 2: with one line left the way is shut
- sheet 2: every line read, and it opens
- sheet 2: it took 6 folds, as reckoned
- sheet 2: and he goes on
- sheet 2: still so after a new start

**3**

- sheet 3: with one line left the way is shut
- sheet 3: every line read, and it opens
- sheet 3: it took 7 folds, as reckoned
- sheet 3: and he goes on
- sheet 3: still so after a new start

**4**

- sheet 4: with one line left the way is shut
- sheet 4: every line read, and it opens
- sheet 4: it took 5 folds, as reckoned
- sheet 4: and he goes on
- sheet 4: still so after a new start

**5**

- sheet 5: with one line left the way is shut
- sheet 5: every line read, and it opens
- sheet 5: it took 7 folds, as reckoned
- sheet 5: and he goes on
- sheet 5: still so after a new start

**6**

- sheet 6: with one line left the way is shut
- sheet 6: every line read, and it opens
- sheet 6: it took 7 folds, as reckoned
- sheet 6: and he goes on
- sheet 6: still so after a new start

**ending**

- the letter is read
- and that ends the book
- the way back to the library is beside it

**rules**

- no way past the sheet along the ground
- ribbons fold what they should, and he keeps his place (47 of 47)
- wet ink prints itself across its pleat, and bears him there (2 places)

**side**

- the door before the sixth sheet leads to the strip, and its far door is shut
- two holes in the open strip are not enough
- and it is whole again
- one hole left to make
- folded and pierced as asked, it is settled
- and its door comes out past the sixth sheet
- the sealed door waits for its pages
- sheet 2: there is a board under its hidden page
- sheet 6: there is a board under its hidden page
- both pages found over the highest boards, it opens
- and leads to the letter to be folded small
- folded down any way at all, the pile is wrong
- folded the one way there is, the pile is as asked
- and the way to the page is free
- both stay settled after a new start

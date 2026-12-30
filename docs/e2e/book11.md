# تقرير الكتاب 11: المدينة الميكانيكية

30 كانون الأول 2026. فحص آلي بالمحرك، بلا موبايل وبلا لاعب حقيقي.

**النتيجة:** ماكو عطل حرج ولا عالي. 58 فحص خاص بالكتاب و12 فحص لطريق الكتاب من المكتبة، ولا واحد فشل.

## شنو انفحص

| الجانب | الحالة | الدليل |
|---|---|---|
| الدخول | مثبت | ينفتح بدوره بعد اللي گبله، يوگف عند بابه، الكلام الأول يخلص ويگدر يتحرك (`tests/test_journey.gd`) |
| الاستكشاف | مثبت | كل درجة وطلعة تنعبر بالاتجاهين (`tests/test_layout.gd`)، والأماكن الـ7 توصل بالمشي |
| الألغاز | مثبت | كل غرفة انحلت بالأزرار (`tests/test_book11.gd`)، و`tools/find_geared_shop` هو اللي حسب حلها |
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
| 1 | مصعد واحد | 34 | لا |
| 2 | عكس بعض | 34 | لا |
| 3 | الفاصل | 34 | لا |
| 4 | باب من تروس | 34 | لا |
| 5 | ورشة مهجورة | 34 | لا |
| 6 | ترتيب لا قوة | 34 | لا |
| 7 | قلب المدينة | 34 | لا |

## اللعب الغريب

- 238 محاولة عبور عشوائية باتجاه الباب، تبدأ من أماكن وصل إلها اللعب نفسه، ويه الاندفاع وإيقاف الزمن وين ما اللعبة تسمح: **ولا وحدة عبرت**.
- لاعب عشوائي (من مرحلة التصليح السابقة): يضرب ويوگف مؤقت ويطلع ويدخل بأي لحظة، وينرمى فوگ كل حفرة ويرجع لأرض ثابتة.
- تسد اللعبة بعد عُشر ثانية من لمس النهاية: يرجع ويكمل.
- الانحباس: `tools/find_geared_shop` ما يقبل غرفة ينحبس بيها اللاعب، ومراجعة الألغاز (29 كانون الأول) عادت حساب الغرف. ما انعاد الحساب اليوم، لأن الغرف ما تغيرت.

## الأعطال

ما لگينا.

## غير مثبت

- **غير مثبت:** اللعب على موبايل حقيقي: الأزرار، السرعة، الحرارة، الصوت
- **غير مثبت:** لاعب حقيقي يحل الألغاز لأول مرة: الفهم، والصعوبة، وهدف الـ40 دقيقة
- **غير مثبت:** لعب الكتاب ورا الكتب كلها بجلسة وحدة. فحص الطريق يعلّم الألغاز محلولة ويفحص الدخول والنهايات، والحل نفسه ينفحص بفحص الكتاب

## الفحوصات اللي نجحت، مثل ما انكتبت

**0**

- workshop 0: with one note left the way is shut
- workshop 0: every note read, and it opens
- workshop 0: it took 3 pulls, as reckoned
- workshop 0: and he goes on
- workshop 0: still so after a new start

**1**

- workshop 1: with one note left the way is shut
- workshop 1: every note read, and it opens
- workshop 1: it took 4 pulls, as reckoned
- workshop 1: and he goes on
- workshop 1: still so after a new start

**2**

- workshop 2: with one note left the way is shut
- workshop 2: every note read, and it opens
- workshop 2: it took 8 pulls, as reckoned
- workshop 2: and he goes on
- workshop 2: still so after a new start

**3**

- workshop 3: with one note left the way is shut
- workshop 3: every note read, and it opens
- workshop 3: it took 10 pulls, as reckoned
- workshop 3: and he goes on
- workshop 3: still so after a new start

**4**

- workshop 4: with one note left the way is shut
- workshop 4: every note read, and it opens
- workshop 4: it took 12 pulls, as reckoned
- workshop 4: and he goes on
- workshop 4: still so after a new start

**5**

- workshop 5: with one note left the way is shut
- workshop 5: every note read, and it opens
- workshop 5: it took 15 pulls, as reckoned
- workshop 5: and he goes on
- workshop 5: still so after a new start

**6**

- workshop 6: with one note left the way is shut
- workshop 6: every note read, and it opens
- workshop 6: it took 16 pulls, as reckoned
- workshop 6: and he goes on
- workshop 6: still so after a new start

**ending**

- the proof is found
- and that ends the book
- the way back to the library is beside it

**rules**

- no way past the workshop along the ground
- each goes up a row at a time, and at its end the bar jams; a ring has no end
- and a lift carries him (45)
- one at its end holds back all the others
- taken off the bar it stays, and the others go

**side**

- the door before the sixth workshop leads to the drum, and its far door is shut
- as they lie at first they draw something else
- the plates change places
- the plates in order, it is settled
- and its door comes out past the sixth hall
- the sealed door waits for its pages
- workshop 2: there is a walk under its hidden page
- workshop 6: there is a walk under its hidden page
- both pages found over the highest boards, it opens
- and leads to the lifted pen
- the pen lifted where it must be, it is settled
- and the way to the page is free
- both stay settled after a new start

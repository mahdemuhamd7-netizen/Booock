"""Builds the artist brief: books_*.txt + the shared chapters below -> brief.html, prompts.txt. Run: python3 build.py"""
import html, re, pathlib
D = pathlib.Path(__file__).parent
e = html.escape
STYLE = ("Hand-painted 2D side-view game art for an original story-driven puzzle platformer about a forgotten library. "
 "Inked silhouettes with confident tapered lines, layered painterly shading, one clear light direction from the upper left, "
 "restrained palette, strong atmospheric depth, elegant and melancholic. Walkable surfaces have a clean, brighter top edge. ")
AVOID = "No text, no letters, no numbers, no logos, no watermark, no UI. Original designs only, not resembling any existing game. "
books = []
for f in ("books_01_09.txt", "books_10_18.txt"):
    for part in (D / f).read_text().split("@@ ")[1:]:
        lines = part.strip().splitlines()
        n, ar, en, wing, st = lines[0].split("|")
        b = dict(n=int(n), ar=ar, en=en, wing=wing, st=st, rooms=[])
        for l in lines[1:]:
            if l.startswith("- "):
                b["rooms"].append([x.strip() for x in l[2:].split(" | ")])
            else:
                k, v = l.split("|", 1); b[k] = v
        assert all(len(r) == 3 for r in b["rooms"]), (n, [r for r in b["rooms"] if len(r) != 3])
        books.append(b)
assert [b["n"] for b in books] == list(range(1, 19))

def table(head, rows, cls=""):
    return f'<table class="{cls}"><thead><tr>' + "".join(f"<th>{h}</th>" for h in head) + "</tr></thead><tbody>" + \
        "".join("<tr>" + "".join(f"<td>{c}</td>" for c in r) + "</tr>" for r in rows) + "</tbody></table>"
def prompts(b):
    pal = ", ".join(b["لون"].split())
    return [("المشهد الرئيسي", f"{STYLE}Wide environment key art, 20:9 landscape, side view, eye level, a small hooded traveller standing on the ground for scale. {b['صورة']} Palette: {pal}. {AVOID}"),
            ("ورقة القطع", f"{STYLE}Game asset sheet for the region \"{b['en']}\": separate objects, side view, evenly spaced with clear gaps, plain flat background, same scale and same light, each state of an object drawn beside it. Objects: {b['قطع']}. Palette: {pal}. {AVOID}")]
SHARED = [
 ("الرحّال (تصميم الشخصية)", f"{STYLE}Character turnaround sheet: a silent hooded traveller, slim, long worn ink-dark cloak that hides the arms, pale warm edge light, face lost in shadow with two small warm eyes, simple readable silhouette at tiny size. Front, side and back view plus idle, run, jump, fall, ink-brush strike and dash poses. Plain background. {AVOID}"),
 ("ناس المكتبة", f"{STYLE}Character line-up on one ground line, plain background, each with a completely different silhouette: an old index keeper with a huge ledger and keys; a woman memory scribe with scrolls and a long quill; a page merchant under a towering backpack of loose pages; a tall lantern bearer whose lamp is the only light. {AVOID}"),
 ("الزعيم: الحكاية المقطوعة (ثلاث أفكار)", f"{STYLE}Three different concept designs of a boss called The Severed Tale: a story whose ending was cut away, a towering figure made of torn pages, broken book spines and hanging binding thread, one side unfinished and fading to blank white, sorrowful rather than monstrous, about four times the traveller's height. Plain background. {AVOID}"),
 ("قاعة المكتبة", f"{STYLE}Wide environment key art, 20:9 landscape: the great hall of an endless forgotten library, shelves rising out of sight, bridges over an abyss, staircases winding around stone pillars like giant tree roots, three slowly turning golden rings with a floating open book at the centre, tall amber windows, dust in shafts of light. {AVOID}"),
]
SCALE = '''<svg viewBox="18 5 404 232" class="scale"><rect x="20" y="10" width="400" height="180" fill="#1c1a22"/><rect x="60" y="10" width="320" height="180" fill="#2b2733" stroke="#d9a24c" stroke-dasharray="4 3"/>
<rect x="20" y="150" width="200" height="40" fill="#5b4a3a"/><rect x="267" y="150" width="153" height="40" fill="#5b4a3a"/><rect x="60" y="150" width="160" height="2" fill="#f2cf86"/><rect x="267" y="150" width="113" height="2" fill="#f2cf86"/>
<rect x="110" y="133.3" width="8" height="16.7" rx="3" fill="#f3ead8"/><rect x="150" y="123.5" width="50" height="6" fill="#8a6b4a"/><rect x="300" y="70" width="35" height="80" fill="#17141c" stroke="#d9a24c"/>
<g fill="#f3ead8" font-size="11" font-family="Amiri" text-anchor="middle"><text x="114" y="128">67</text><text x="175" y="120">106</text><text x="243" y="146">188</text><text x="317" y="64">140×320</text></g>
<g font-size="11" font-family="Amiri" fill="#333" text-anchor="middle"><text x="220" y="203">الكامل للموبايلات الطويلة 1600 × 720، والأساسي داخل الخط المتقطع 1280 × 720</text></g>
<g font-size="11" font-family="Amiri" fill="#333" text-anchor="middle"><text x="220" y="222">الرحّال 67 · أعلى قفزة 106 · أعرض حفرة 188 · الدرجة 70 · باب كبير 140×320</text></g></svg>'''
P = []
def h(level, t, cls=""): P.append(f'<h{level} class="{cls}">{t}</h{level}>')
def p(t, cls=""): P.append(f'<p class="{cls}">{t}</p>')
def ul(xs): P.append("<ul>" + "".join(f"<li>{x}</li>" for x in xs) + "</ul>")
def box(name, t): P.append(f'<div class="prompt"><b>{name}</b><div dir="ltr">{e(t)}</div></div>')
rooms = sum(len(b["rooms"]) for b in books)
P.append(f'''<section class="cover"><div class="en">THE FORGOTTEN LIBRARY</div><h1>المكتبة المنسية</h1><p class="sub">متطلبات الرسم الكاملة للرسّام</p>
<p>المكتبة و18 كتاباً، {rooms} مكاناً، بترتيب مشي اللاعب</p></section>''')
h(1, "١. اقرأ هذا أولاً")
p("لعبة ألغاز ومنصات من الجانب (2D) للموبايل بالعرض. اللاعب هو الرحّال: يدخل مكتبة قديمة، وكل كتاب فيها عالم كامل يدخله ويمشي فيه. البياض قوة تمحو الحكايات، وليس وحشاً.")
ul(["<b>المطلوب:</b> رسم أصلي بالكامل. لا نقلد لعبة معروفة ولا شخصياتها.",
    "<b>كل كتاب منطقة مختلفة:</b> يجب أن يُعرف الكتاب من لقطة واحدة بلا اسم: شكل البناء واللون والضوء والأرض.",
    "<b>القتال قليل:</b> لا أعداء عاديين. زعيم واحد مقرر حالياً بنهاية الكتاب 15.",
    "<b>لا كتابة داخل الرسم.</b> اللعبة بالعربي والإنكليزي وهي تكتب النص. الدفاتر والألواح عليها خطوط غير مقروءة."])
h(2, "مدى ثبات كل جزء")
P.append(table(["الجزء", "الحالة", "ماذا يعني للرسّام"], [
 ["المكتبة والكتب 1 إلى 4", "مبنية وتُلعب", "الأماكن والأشياء ثابتة. ارسمها كما هي مكتوبة."],
 ["الكتب 5 إلى 18", "مسودة", "القصة والفكرة موجودة، لكن الأماكن اقتراح لم يوافق عليه صاحب اللعبة بعد. ارسم المشهد الرئيسي فقط، ولا ترسم القطع قبل الموافقة على كل كتاب."]]))
h(2, "ترتيب العمل")
P.append("<ol>" + "".join(f"<li>{x}</li>" for x in [
 "<b>تجربة صغيرة:</b> الرحّال (وقوف، ركض، قفز) + أول مكانين من الكتاب 1. نركبها باللعبة ونشوفها على الموبايل.",
 "<b>تثبيت الأسلوب:</b> بعد الموافقة على التجربة، نفس الخط والضوء والتلوين لكل شيء بعدها.",
 "<b>المشاهد الرئيسية:</b> صورة واحدة لكل كتاب من الـ18، حتى نتأكد أنها مختلفة عن بعضها.",
 "<b>المكتبة والشخصيات والواجهات.</b>", "<b>الكتب واحداً واحداً</b> بالترتيب، وكل كتاب يُركّب ويُجرّب قبل الذي بعده."]) + "</ol>")
h(1, "٢. المقاسات وطريقة التسليم")
P.append(SCALE)
p("الأرقام أعلاه بنقاط اللعبة. <b>المناطق والقطع تُرسم ×2</b> (شيء عرضه 100 نقطة يكون 200 بكسل). <b>الشخصيات ×4</b> حتى يبقى خطها نظيفاً، ونحن نصغّرها.")
P.append(table(["الشيء", "المقاس بالبكسل (عرض ثم ارتفاع)", "ملاحظة"], [
 ["المشهد الرئيسي", "3200 × 1440", "المهم داخل 2560 الوسطى"],
 ["طبقة خلفية متكررة", "4096 × 1440", "تتكرر أفقياً بلا خط ظاهر. لا يزيد أي ملف عن 4096"],
 ["أرض وحيطان", "بلاطة 256 × 256", "وسط (3 أشكال)، حافة علوية (3)، زاويتان، نهايتان، أسفل"],
 ["منصات", "ارتفاع 32 إلى 48", "بداية + وسط يتكرر + نهاية"],
 ["الرحّال", "لوحة 512 × 480", "طوله 268 داخلها، القدمان بكل إطار عند: أفقي 256، عمودي 376 من الأعلى"],
 ["شخصية عادية", "لوحة 512 × 512", "طولها 260 إلى 340، القدمان بنفس النقطة"],
 ["الزعيم", "لوحة 1536 × 1536", "طوله تقريباً 4 أضعاف الرحّال"],
 ["غلاف كتاب / أيقونة", "512 × 720 / 256 × 256", ""]]))
h(2, "الطبقات بكل منطقة")
P.append(table(["الطبقة", "شكلها", "ما فيها"], [
 ["1. بعيد", "باهت، تفاصيل قليلة", "سماء وأفق"], ["2. وسط", "أوضح قليلاً", "بيوت وأبنية"],
 ["3. قريب", "حائط خلف اللاعب، هادئ وأغمق من الأرض", "حيطان وشبابيك"],
 ["4. اللعب", "الأوضح والأعلى تبايناً", "أرض، منصات، أشياء اللغز، شخصيات"],
 ["5. أمام", "أسود تقريباً، قليل، لا يغطي وسط الشاشة", "إطار للمشهد"],
 ["6. هواء", "شفاف", "ضباب، أشعة، ذرات (كل واحدة ملف لوحدها)"]]))
h(2, "قواعد لا تتغير")
ul(["كل قطعة ملف PNG شفاف لوحدها، والمصدر بطبقاته (PSD أو Krita أو Procreate).",
    "كل حالة ملف: مثلاً <span dir='ltr'>b01_lever_idle.png</span> و <span dir='ltr'>b01_lever_pulled.png</span>، بنفس اللوحة ونفس المكان.",
    "الحركة: ملف لكل إطار، مرقّم: <span dir='ltr'>wanderer_run_00.png</span>.",
    "الأسماء بالإنكليزي: <span dir='ltr'>b05_far_01, b05_ground_mid_a, b05_torch_lit</span>.",
    "الجزء المتحرك (عقرب، ترس، باب، ذراع) يُرسم منفصلاً عن جسمه، حتى تحركه اللعبة.",
    "أي سطح يقف عليه اللاعب له حافة علوية واضحة. الزينة بلا هذه الحافة أبداً.",
    "الفرق المهم باللغز يكون بالشكل، لا باللون وحده.",
    "صغّر الصورة إلى نصفها: إذا ضاع الرحّال أو الأرض، زد التباين.",
    "الضوء العام من اليسار العلوي بكل المناطق. توهج المصابيح ملف منفصل."])
h(1, "٣. الشخصيات المشتركة")
h(2, "الرحّال (اللاعب)")
p("قليل الكلام، غطاء رأس وعباءة طويلة داكنة بلون الحبر، وجهه ظل وفيه عينان دافئتان صغيرتان، حافة ضوء فاتحة حول جسمه حتى يبان بكل مكان. سلاحه ضربة ريشة حبر. يُرسم متجهاً لليمين فقط واللعبة تعكسه.")
P.append(table(["الحركة", "إطارات", "الحركة", "إطارات"], [
 ["وقوف (يتكرر)", "8", "ضربة أمام 1 و 2", "6 + 6"], ["مشي (يتكرر)", "8", "ضربة لفوق / لأسفل", "6 + 6"],
 ["ركض (يتكرر)", "10", "ضربة وهو يركض", "6"], ["توقف / التفات", "3 + 3", "اندفاع", "5"],
 ["قفز", "4", "لمس شيء", "6"], ["سقوط (يتكرر)", "3", "يتأمل / ينظر لأسفل", "8 + 6"],
 ["نزول على الأرض", "4", "يُصاب", "3"], ["يدفع ويسحب", "8", "يحمل شيئاً: وقوف ومشي", "6 + 8"],
 ["يصعد سلّماً", "6", "يختفي ويرجع لآخر أرض", "10"], ["يقرأ صفحة", "6", "يدخل كتاباً / يخرج", "10 + 8"]]))
h(2, "ناس المكتبة")
P.append(table(["من", "شكله", "الحركات"], [
 ["حارس الفهرس", "مسن وقور، ثوب طويل ثقيل، مفاتيح ودفتر ضخم. ليس شريراً: خائف على النظام", "وقوف 8، كلام 6، يقلب الدفتر 8، التفات 4، حزن 6"],
 ["ناسخة الذكريات", "امرأة بأكمام واسعة، لفائف على كتفها وريشة طويلة", "وقوف 8، تكتب 10، كلام 6، التفات 4"],
 ["بائع الصفحات", "تحت حقيبة ظهر أعلى منه مليئة صفحات", "وقوف 8، كلام 6، يعرض صفحة 8، التفات 4"],
 ["حامل المصباح", "طويل ونحيف، مصباحه الضوء الوحيد، وجهه لا يبان", "وقوف 8، مشي 8، يرفع المصباح 6، كلام 6"],
 ["الكاتب المجهول", "بلا وجه دائماً: يد تكتب، أو ظهر، أو ظل", "بالكتاب 16 فقط"],
 ["أركان", "لا يُرسم. آثاره فقط بالكتاب 11", "—"],
 ["الفارس الأخير", "له مكان بالمكتبة لكن بلا دور بالقصة. لا يُرسم حتى يقرر صاحب اللعبة", "—"]]))
p("لكل شخصية أيضاً: صورة وجه للحوار 512 × 512 بثلاث تعابير (هادئ، قلق، حزين). الكاتب والأركان بلا صورة.")
h(2, "الزعيم: الحكاية المقطوعة")
p("نهاية الكتاب 15. حكاية قُطعت نهايتها. الشكل التالي <b>اقتراح</b>: جسم من صفحات ممزقة وظهور كتب وخيوط تجليد، ونصفه الآخر غير مكتمل يتلاشى للأبيض. حزين أكثر من مخيف. ارسم ثلاث أفكار صغيرة أولاً ونختار واحدة.")
P.append(table(["الحركة", "إطارات", "الحركة", "إطارات"], [["ظهور", "16", "يستدعي صفحات تصير أرضاً", "10"], ["وقوف", "10", "يمحو جزءاً من الساحة", "10"], ["تنقل", "10", "انكشاف (وقت ضربه)", "8"], ["ضربة خيط أفقية", "10", "يُصاب", "3"], ["مطر صفحات", "10", "هدوء ونهاية", "20"]]))
p("قبل كل ضربة 4 إطارات تحضير واضحة. ثلاث مراحل: كامل، ممزق، نصفه أبيض.")
h(2, "البياض")
p("ليس وحشاً ولا وجه له. بياض ورقة يأكل الحافة: 4 درجات زحف، حافة أفقية وعمودية وزاوية تتكرر، 12 إطار تقدّم و12 تراجع، ونسخة تغطي جزءاً من أي قطعة.")
h(1, "٤. المكتبة (المكان الذي يرجع له اللاعب)")
p("بناية واحدة ضخمة من خمسة طوابق، عرضها 8400 نقطة. دافئة وقديمة وأكبر من أن تُرى كلها. الرفوف تختفي للأعلى، والأعمدة كجذور شجر عملاقة.")
P.append(table(["المكان بترتيب الوصول", "المطلوب رسمه"], [
 ["ممر البداية", "ممر بلا شبابيك، أبواب متشابهة تتكرر، ضوء مصباح صغير بالنهاية، الباب العظيم (مغلق / يُفتح)"],
 ["القاعة المركزية (2400 نقطة)", "قبة بأضلاع حجر وفتحة ضوء، 3 شبابيك كهرمانية عملاقة، رفوف منحنية، أعمدة مزخرفة، طاولات، مصابيح معلقة، سلاسل"],
 ["الفهرس", "فهرس حجري كبير، وفوقه فهرس فلكي: 3 حلقات ذهبية منفصلة وكتاب عائم مفتوح و12 ورقة"],
 ["السلالم والجسر", "درجات حجر عائمة، شرفتان، جسر كامل بالأعلى، درج ينزل للأرشيف، أرضية خشب يُنزل منها، أرضية مشققة (سليمة / مكسورة)"],
 ["المصعد القديم", "قفص حديد، سلاسل، باب يفتح، 3 محطات"],
 ["قاعة الأرشيف", "رفوف طويلة مرتبة، ضوء أزرق بارد، ركن الناسخة، ركن البائع بمنضدة وفانوس"],
 ["الأرشيف العميق", "ظلام كامل تقريباً، مكان حامل المصباح، شق الجناح المحذوف"],
 ["غرفة القراءة المخفية", "كرسي ومدفأة وشباك صغير، صفحة"],
 ["قلب المكتبة (الفصل الأخير)", "نفس القاعة وقد تجمعت فيها آثار كل الكتب، البذرة بالوسط، البياض على الأطراف"]]))
h(2, "الأجنحة الستة")
p("كل جناح ممر 2600 × 520 فيه 3 منصات كتب، شباك دائري بالنهاية، باب كبير 140 × 320 (مختوم / يُفتح / مفتوح)، ختم بشكل مختلف.")
P.append(table(["الجناح", "الألوان", "الشكل"], [
 ["الزمن", "برونز، ذهبي قديم، بني", "ساعات، تروس، ساعات رمل، أبواب دائرية"], ["الظلال", "بنفسجي غامق، أسود", "أعمدة طويلة، مصابيح قليلة، مرايا سوداء"],
 ["الذاكرة", "أزرق فاتح، فضي", "رفوف مرتبة، أوراق عائمة، شبابيك على الماضي"], ["المادة", "نحاس، كهرمان، أزرق زجاجي", "كريستال، أنابيب، آلات، جسور معدن"],
 ["الأحلام", "بنفسجي ناعم، وردي باهت", "أشجار غريبة، سلالم بالهواء، نباتات مضيئة"], ["المحذوف", "أبيض باهت، أسود", "رفوف فارغة، أبواب ناقصة، جدران غير مكتملة"]]))
p("المكتبة تتغير مع التقدم: كل جناح له نسختان، قبل إكمال كتبه (معتم) وبعدها (مضيء وحي).")
h(1, "٥. الواجهات والقطع المشتركة")
P.append(table(["الشيء", "المطلوب"], [
 ["شاشة البداية", "مشهد متحرك من 5 طبقات + شعار اللعبة بالعربي وبالإنكليزي (الشعار هو المكان الوحيد الذي فيه كتابة)"],
 ["أيقونة اللعبة وصورة المتجر", "1024 × 1024 و 1024 × 500"],
 ["أزرار الموبايل", "حركة، قفز، ضربة، لمس، اندفاع، قدرة: عادي / مضغوط / معطّل"],
 ["صندوق الحوار", "إطار ورق وحبر يتمدد (9 قطع)، مكان صورة الوجه، سهم المتابعة"],
 ["قائمة الاستراحة", "لوح، زر (عادي / محدد / مضغوط)، شريط صوت"],
 ["خريطة المكتبة", "القلب والأجنحة الستة، علامة الرحّال، حالات الكتاب (مختوم / متاح / مكتمل)"],
 ["الدفتر", "كتاب مفتوح، صفحات، ألسنة، خانات الكتب"], ["الأغلفة", "18 غلاف كتاب، كل واحد برمز كبير لعالمه، وظهر الكتاب"],
 ["الرموز", "18 رمز كتاب، 6 أختام أجنحة، رموز القدرات (إيقاف الزمن، اللمسة، قوس الفجر، الظل، الاندفاع)"],
 ["القطع المشتركة بكل الكتب", "صفحة ممزقة، صفحة مخفية، صفحة «طريقة اللعب»، شذرة حبر، نقطة دخول وخروج، باب جانبي، باب مختوم بأماكن صفحات، علامة لمس فوق الأشياء"],
 ["المؤثرات", "ضربة الحبر (5 اتجاهات × 5 إطارات)، غبار ركض ونزول وقفز، اندفاع، شرر، أخذ صفحة، دخول كتاب (ضوء يبتلع الشاشة)، حل لغز"],
 ["زعيم وصحة", "شريط الزعيم وصحة الرحّال: بعد تجربة الزعيم فقط"],
 ["النهايات", "3 لوحات كبيرة 3200 × 1440: الكاتب الجديد، المكتبة الأبدية، الصفحة الأخيرة. ولوحة الختام: صفحة صغيرة بيضاء بأثر حبر واحد"]]))
h(1, "٦. الأوامر الجاهزة المشتركة")
p("بالإنكليزي حتى تُنسخ كما هي، للرسّام أو لأداة صور. نفس النصوص بملف منفصل للنسخ. إذا استُخدمت أداة صور، الناتج مرجع فقط: القطع النهائية تحتاج تقطيع وتوحيد وتنظيف.")
for n, t in SHARED: box(n, t)
h(1, "٧. الكتب الـ18")
p("لكل كتاب من هذه الكتب، غير القطع المكتوبة بالجدول، المطلوب دائماً: 3 خلفيات (بعيد، وسط، قريب)، 4 قطع أمامية، طقم أرض وحيطان ومنصات، 8 قطع زينة، غلاف، ورمز.")
for b in books:
    P.append(f'<section class="book {"first" if b["n"] == 1 else ""}"><h2 class="bt"><span class="num">{b["n"]}</span> {b["ar"]} <small dir="ltr">{b["en"]}</small></h2>')
    P.append(f'<p class="meta">جناح {b["wing"] if b["wing"] != "المحذوف" else "المحذوف"} · <b class="{"ok" if b["st"] == "مبني" else "draft"}">{b["st"]}</b></p>')
    P.append('<div class="pal" dir="ltr">' + "".join(f'<span style="background:{c}"></span>' for c in b["لون"].split()) + f'</div><p class="hex" dir="ltr">{b["لون"]}</p>')
    p(b["إحساس"], "feel")
    P.append(table(["", ""], [[f"<b>{k}</b>", e(b[v])] for k, v in [("العمارة", "عمارة"), ("الضوء", "ضوء"), ("1. بعيد", "بعيد"), ("2. وسط", "وسط"), ("3. قريب", "قريب"), ("5. أمام", "أمام"), ("6. هواء", "هواء"), ("طقم الأرض", "أرض")]], "kv"))
    h(3, "الأماكن بترتيب المشي")
    P.append(table(["المكان", "ماذا يفعل اللاعب", "ما يُرسم (وحالاته)"], [[f"<b>{i}. {e(r[0])}</b>", e(r[1]), e(r[2])] for i, r in enumerate(b["rooms"], 1)], "rooms"))
    p("<b>الشخصيات:</b> " + e(b["ناس"])); p("<b>المؤثرات:</b> " + e(b["مؤثر"]))
    for n, t in prompts(b): box("الأمر: " + n, t)
    P.append("</section>")
h(1, "٨. قرارات ناقصة قبل رسم أجزائها")
ul(["أماكن الكتب 5 إلى 18: نسأل صاحب اللعبة عن كل كتاب قبل رسم قطعه.", "شكل الزعيم: يُختار من ثلاث أفكار.", "ثلاثة من الأبواب السبعة: القصة تسمي أربعة فقط.",
    "الفارس الأخير: هل له دور أم يُحذف.", "أداة العمل عند الرسّام: إطارات مرسومة، أو أجزاء تتحرك (Spine). كلاهما يصلح، لكن يُقرر قبل التجربة الأولى."])
h(1, "٩. قائمة الفحص قبل أي تسليم", "flow")
ul(["PNG شفاف، بلا كتابة، وبلا حواف بيضاء حول القطعة.", "نفس حجم اللوحة ونفس نقطة القدمين بكل إطارات الحركة.", "كل الحالات المكتوبة بالجدول موجودة.", "الخلفية تتكرر بلا خط.", "الأرض أوضح شيء بالمشهد، حتى والصورة مصغرة للنصف.", "المنطقة لا تشبه منطقة قبلها.", "الملف المصدر بطبقاته مرفق."])
CSS = '''@font-face{font-family:Amiri;src:url(../../resources/fonts/Amiri-Regular.ttf)}@font-face{font-family:Amiri;font-weight:700;src:url(../../resources/fonts/Amiri-Bold.ttf)}
@page{size:148mm 210mm;margin:11mm 9mm 12mm}body{font:11.5pt/1.55 Amiri;color:#221c18;margin:0}h1{font-size:19pt;color:#7a3e1d;margin:0 0 2mm;padding-top:2.5mm;break-before:page;border-bottom:1.5px solid #c98a3c}h2{font-size:14pt;color:#4a3020;margin:5mm 0 1mm;break-after:avoid}h3{font-size:12.5pt;margin:3mm 0 1mm;break-after:avoid}p{margin:1mm 0 2mm}
ul,ol{margin:1mm 0 2mm;padding-inline-start:6mm}li{margin-bottom:.8mm}table{width:100%;border-collapse:collapse;margin:1mm 0 3mm;font-size:10.5pt;line-height:1.45}th{background:#4a3020;color:#fff;text-align:start;padding:.6mm 1.5mm}td{border:.4px solid #cdbda8;padding:.7mm 1.5mm;vertical-align:top}tr{break-inside:avoid}tbody tr:nth-child(even){background:#faf5ec}
.kv thead{display:none}.kv td:first-child{width:21mm;white-space:nowrap}.rooms td:nth-child(1){width:27%}.rooms td:nth-child(2){width:26%}.flow{break-before:auto;margin-top:6mm}.cover{height:180mm;display:flex;flex-direction:column;justify-content:center;text-align:center;background:#17120f;color:#f2e4c8;border-radius:3mm}.cover h1{break-before:auto;border:0;color:#f2cf86;font-size:36pt}.cover .en{letter-spacing:2px;font-size:12pt}.sub{font-size:17pt}
.book{break-before:page;padding-top:2.5mm}.book.first{break-before:auto}.bt{font-size:18pt;margin:0;color:#7a3e1d}.bt small{font-size:11pt;color:#666}.num{background:#7a3e1d;color:#fff;border-radius:2mm;padding:0 2.5mm}.meta{margin:1.5mm 0 1mm}.ok{color:#2b6b3f}.draft{color:#a4512a}.pal{display:flex;height:9mm;border:.4px solid #999}.pal span{flex:1}.hex{font:8.5pt monospace;margin:.5mm 0;text-align:left}.feel{font-size:12.5pt}
.prompt{border:.6px solid #c98a3c;border-radius:1.5mm;padding:1.5mm 2.5mm;margin:2mm 0;break-inside:avoid}.prompt div{font:8.6pt/1.4 "DejaVu Sans",sans-serif;text-align:left}.scale{width:100%}'''
body = re.sub(r"(\d+) ?× ?(\d+)(?!\d)", "\u2066\\1 × \\2\u2069", "".join(P))   # width x height must read left to right
(D / "brief.html").write_text(f'<!doctype html><html lang="ar" dir="rtl"><meta charset="utf-8"><title>المكتبة المنسية: متطلبات الرسم</title><style>{CSS}</style><body>{body}</body></html>')
sep = "\n\n" + "=" * 40 + "\n\n"
(D / "prompts.txt").write_text(sep.join([f"[{n}]\n{t}" for n, t in SHARED] + [f"[الكتاب {b['n']}: {b['ar']} - {n}]\n{t}" for b in books for n, t in prompts(b)]) + "\n")
pieces = sum(b["قطع"].count(",") + 1 for b in books)
print("rooms", rooms, "prompts", len(SHARED) + 36, "listed objects", pieces)

# المكتبة المنسية — THE FORGOTTEN LIBRARY

لعبة استكشاف ثنائية الأبعاد للأندرويد والويندوز، بمحرك Godot 4.5. 18 كتاب، كل واحد عالم.

## التشغيل والفحص
- كل الفحوص: `python3 tests/run_all.py` (أو كتاب واحد: `python3 tests/run_all.py book2`).
- فحص واحد: `godot --headless --fixed-fps 60 --path . -s tests/test_journey.gd` (وباقي الفحوص بمجلد `tests/`).
- كل دفعة تبني الـ`.apk` والـ`.exe`، تلعبهم على محاكي أندرويد وعلى ويندوز، وبعدها تحطهم على إصدار `demo`.
- **شنو مبني وشنو مفحوص وشنو باقي: `PROJECT_STATUS.md`** (المرجع الوحيد للحالة).
- شنو يمنع النشر: `docs/RELEASE_CHECKLIST.md`. وين كل شي بالمشروع: `STRUCTURE.md`.

الخطوط الأربعة (Amiri وEB Garamond وReem Kufi وAref Ruqaa) برخصة SIL OFL، ونصوصها بـ`resources/fonts/`. مصدر كل خط وصوت وصورة ورخصته: `ASSET_LICENSE_AUDIT.md`.

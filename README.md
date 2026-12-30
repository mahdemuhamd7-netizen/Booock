# المكتبة المنسية — THE FORGOTTEN LIBRARY

لعبة استكشاف ثنائية الأبعاد للأندرويد والويندوز، بمحرك Godot 4.5. 18 كتاب، كل واحد عالم.

## التشغيل والفحص
- كل الفحوص: `python3 tests/run_all.py` (أو كتاب واحد: `python3 tests/run_all.py book2`).
- فحص واحد: `godot --headless --fixed-fps 60 --path . -s tests/test_journey.gd` (وباقي الفحوص بمجلد `tests/`).
- كل دفعة تبني الـ`.apk` والـ`.exe`، تلعبهم على محاكي أندرويد وعلى ويندوز، وبعدها تحطهم على إصدار `demo`.
- **شنو مبني وشنو مفحوص وشنو باقي: `PROJECT_STATUS.md`** (المرجع الوحيد للحالة).
- شنو يمنع النشر: `docs/RELEASE_CHECKLIST.md`. وين كل شي بالمشروع: `STRUCTURE.md`.

الخطوط: Amiri وEB Garamond برخصة SIL OFL (`resources/fonts/`). رخصة خط الشعار وخط مربع الحوار بعدها ما مؤكدة، شوف قائمة الإصدار.

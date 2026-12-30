extends SceneTree
## The fonts of the game: each has an open licence beside it and in the credits, and can write every word it is given,
## Arabic joined and from the right. godot --headless --path . --fixed-fps 60 -s tests/test_fonts.gd

const DIR := "res://resources/fonts/"
## each font file and its licence: a font that is not here fails
const LICENCE := {"Amiri": "OFL", "EBGaramond": "OFL-EBGaramond", "ReemKufi": "OFL-ReemKufi", "ArefRuqaa": "OFL-ArefRuqaa"}
var passed := 0
var failed := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("PASS " if ok else "FAIL ", what)

## what of these words the font cannot draw, and whether they are laid from the right with their letters joined
func lay(font: Font, words: String) -> Dictionary:
	var ts := TextServerManager.get_primary_interface()
	var line := TextLine.new()
	line.add_string(words, font, 30)
	var none := 0
	for g in ts.shaped_text_get_glyphs(line.get_rid()):
		none += int(g.index == 0 and (g.flags & TextServer.GRAPHEME_IS_SPACE) == 0 or not g.font_rid.is_valid())
	var alone := 0.0
	for c in words:
		alone += font.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	return {"none": none, "rtl": ts.shaped_text_get_inferred_direction(line.get_rid()) == TextServer.DIRECTION_RTL, "joined": line.get_line_width() < alone * 0.97}

func _run() -> void:
	var rights: String = load("res://ui/menu/ink_panel.gd")._rights().text
	for f in DirAccess.get_files_at(DIR):
		if f.get_extension() in ["ttf", "otf", "woff", "woff2"]:
			var text := FileAccess.get_file_as_string(DIR + LICENCE.get(f.get_basename().get_slice("-", 0), "none") + ".txt")
			check("SIL OPEN FONT LICENSE Version 1.1" in text and text.begins_with("Copyright") and text in rights, f + ": its open licence is beside it and in the credits")
	var lines: GDScript = load("res://resources/dialogue/dialogue_lines.gd")
	var guide: Font = load("res://ui/dialogue_box.gd").GUIDE_FONT
	var name_font: Font = load("res://ui/menu/game_logo.gd").NAME_FONT
	var said: Array[String] = [lines.GUIDE_TITLE]
	var again := RegEx.create_from_string("\"who\": GUIDE_TITLE, \"text\": \"((?:[^\"\\\\]|\\\\.)*)\"")
	for m in again.search_all(FileAccess.get_file_as_string("res://resources/dialogue/dialogue_lines.gd")):
		said.append(m.get_string(1).c_unescape())
	check(said.size() > 200, "%d pages of how to play" % said.size())
	for lang in ["ar", "en"]:
		TranslationServer.set_locale(lang)
		var bad := []
		for s in said:
			var words := String(TranslationServer.translate(s))
			var l := lay(guide, words)
			if l.none or l.rtl != (lang == "ar") or lang == "ar" and not l.joined:
				bad.append(words)
		check(bad.is_empty(), "%s: all of them can be written %s" % [lang, bad.slice(0, 3)])
	for s in ["المكتبة", "المنسية", "الفصل الأول"]:
		var l := lay(name_font, s)
		check(l.none == 0 and l.rtl and l.joined, "the title book: %s" % s)
	check(name_font.get_string_size("الفصل الأول", HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x < 220.0, "the act fits its cover")
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)

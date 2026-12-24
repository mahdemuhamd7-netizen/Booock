class_name Lang
## The game's language. English is the default; Arabic is a choice in the settings. Text is written in
## Arabic in the code and scenes and looked up in resources/i18n/text.csv; anything drawn by hand (not a
## Label or Button, which translate themselves) goes through tr() and draws in the language's direction.

const LANGUAGES := {"en": "English", "ar": "العربية"}

static func arabic() -> bool:
	return TranslationServer.get_locale().begins_with("ar")

static func direction() -> int:
	return TextServer.DIRECTION_RTL if arabic() else TextServer.DIRECTION_LTR

## the size at which a line fits the width, never below two thirds of the size asked for
static func fit(font: Font, text: String, fs: int, width: float) -> int:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	return fs if w <= width else maxi(int(fs * width / w), int(fs * 0.66))

## where a line of text starts: the right edge in Arabic, the left in English
static func start() -> int:
	return HORIZONTAL_ALIGNMENT_RIGHT if arabic() else HORIZONTAL_ALIGNMENT_LEFT

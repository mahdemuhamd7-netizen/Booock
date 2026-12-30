class_name LibraryMap
extends Control
## The library seen from above: the hall in the middle, the six wings round it, their books and seals,
## and where the Wanderer is. Inside a book it shows the spot he will come back to.

const HUB := 76.0
const NEAR := 85.0
const FAR := 210.0
const HALF := deg_to_rad(27.0)
## each wing on the side it stands on in the library (see LibraryLayout.WINGS)
const ANGLE := {1: -120.0, 2: 180.0, 3: 120.0, 4: -60.0, 5: 0.0, 6: 60.0}
const PLACES := {"hall": "قلب المكتبة", "archive": "قاعة الأرشيف", "deep": "الأرشيف العميق"}

var zone := ""           # hall, archive, deep, or wing1 to wing6; empty when not known
var _t := 0.0

func _init() -> void:
	custom_minimum_size = Vector2(900, 434)
	size_flags_horizontal = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE
	var world := SceneManager.current_world()
	var room := world.get_node_or_null("Room")
	if room:
		zone = room.zone_at(world.get_node("Wanderer").global_position)
	elif WorldManager.current_book and WorldManager.current_book.wing_id > 0:
		zone = "wing%d" % WorldManager.current_book.wing_id
	else:
		zone = "hall"      # the test shelf's books stand there

func here() -> String:
	return PLACES[zone] if zone in PLACES else BookManager.wing(int(zone.trim_prefix("wing"))).display_name()

func caption() -> String:
	if WorldManager.current_book:
		var name := tr(WorldManager.current_book.title)
		var each := minutes(ProgressManager.book(WorldManager.current_book.id).times.values())
		return tr("أنت داخل كتاب «%s»") % name if each == "" else tr("أنت داخل كتاب «%s»    الدقائق في كل مكان: %s") % [name, each]
	return tr("أنت هنا: %s") % tr(here())

## how long each puzzle took, in the order they were solved: from the one before it to its own end
static func minutes(ends: Array) -> String:
	var out := PackedStringArray()
	ends.sort()
	for i in ends.size():
		out.append(str(roundi((ends[i] - (ends[i - 1] if i else 0.0)) / 60.0)))
	return "، ".join(out) if Lang.arabic() else ", ".join(out)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	draw_circle(c, FAR + 6.0, Color(Ink.GOLD, 0.35), false, 1.5, true)
	for wing in BookManager.wings():
		_wing(c, wing)
	var inside := zone in PLACES
	draw_circle(c, HUB, Color(0.16, 0.12, 0.08))
	draw_circle(c, HUB, Color(Ink.GOLD, 1.0 if inside else 0.45), false, 3.0 if inside else 1.5, true)
	var name := tr(PLACES[zone] if inside else PLACES["hall"])
	var turn := name.rfind(" ", name.length() * 2 / 3)      # a long name takes two lines rather than small ones
	if Lang.fit(Ink.bold(), name, 22, 136.0) < 18 and turn > 0:
		_words(name.left(turn), c + Vector2(0, 4), 21, Ink.PAPER)
		_words(name.substr(turn + 1), c + Vector2(0, 28), 21, Ink.PAPER)
	else:
		_words(name, c + Vector2(0, 8), 21, Ink.PAPER)
	if inside:
		_marker(c + Vector2(0, -34))
	# what the marks on a wing's books mean
	for k in 3:
		var state: int = [BookCover.State.AVAILABLE, BookCover.State.IN_PROGRESS, BookCover.State.COMPLETED][k]
		var y := size.y - 92.0 + k * 34.0
		var ar := Lang.arabic()
		draw_circle(Vector2(size.x - 22.0 if ar else 22.0, y), 7.0, BookCover.STATE_COLOUR[state], true, -1.0, true)
		draw_string(Ink.regular(), Vector2(size.x - 200.0 if ar else 40.0, y + 7.0), tr(BookCover.STATE_NAME[state]), Lang.start(), 160, 22, Color(Ink.PAPER, 0.9), TextServer.JUSTIFICATION_NONE, Lang.direction())

func _wing(c: Vector2, wing: WingData) -> void:
	var open := LibraryManager.wing_open(wing.id)
	if wing.id == 6 and not open:       # the index does not own to the deleted wing
		return
	var a := deg_to_rad(ANGLE[wing.id])
	var pts := PackedVector2Array()
	for i in 13:
		pts.append(c + Vector2.from_angle(a - HALF + HALF * i / 6.0) * FAR)
	for i in 13:
		pts.append(c + Vector2.from_angle(a + HALF - HALF * i / 6.0) * NEAR)
	draw_colored_polygon(pts, wing.colour.darkened(0.6) if open else Color(0.09, 0.085, 0.08))
	var here_now := zone == "wing%d" % wing.id
	pts.append(pts[0])
	draw_polyline(pts, Ink.GOLD if here_now else Color(wing.colour, 0.8 if open else 0.25), 3.0 if here_now else 1.5, true)
	var mid := c + Vector2.from_angle(a) * 148.0
	_words(wing.display_name(), mid, 20, Color(Ink.PAPER, 1.0 if open else 0.7))
	if open:
		for i in wing.books.size():
			draw_circle(mid + Vector2((i - 1) * (-26.0 if Lang.arabic() else 26.0), 20.0), 7.0, BookCover.STATE_COLOUR[BookCover.state_of(wing.books[i])], true, -1.0, true)
	else:
		_words("مختوم", mid + Vector2(0, 26), 18, Color(Ink.PAPER, 0.65))
	if here_now:
		_marker(c + Vector2.from_angle(a) * 102.0)

func _marker(at: Vector2) -> void:
	Ink.diamond(self, at, 10.0 + sin(_t * 3.0) * 1.5, Ink.GOLD)

func _words(s: String, at: Vector2, fs: int, colour: Color) -> void:
	s = tr(s)
	var width := 136.0 if fs > 20 else 112.0   # each name stays inside its own shape
	draw_string(Ink.bold(), at - Vector2(100, 0), s, HORIZONTAL_ALIGNMENT_CENTER, 200, Lang.fit(Ink.bold(), s, fs, width), colour, TextServer.JUSTIFICATION_NONE, Lang.direction())

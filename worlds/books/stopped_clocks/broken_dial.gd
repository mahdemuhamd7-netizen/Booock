class_name BrokenDial
extends Node2D
## The tower's clock face from inside, broken into nine squares on a frame; one square is missing and the
## other eight are out of place. A slash on a square beside the gap slides it into the gap. Put back in
## order, the face is whole, its last piece returns and its hands move again.

const KEY := "clock_face"
const QUARTER := 11
const TILE := 62.0
const CENTRE := Vector2(0, -130)
const GAP := 8                  # the square that is missing when the face is whole: bottom right
## the start: the square at each place (row by row), 8 is the gap; 14 slides from whole, none in place
const START := [3, 0, 4, 7, 5, 1, 8, 6, 2]
const MOON := Color(0.78, 0.86, 1.0)
const PAPER := Color(0.9, 0.85, 0.74)
const INK := Color(0.1, 0.08, 0.07)

var board := START.duplicate()
var _drawn: Array[Vector2] = []     # where each square is drawn, easing toward its place
var _strike := StrikeSpot.new()
var _whole := 0.0
var _hands := 0.0
var _font: Font
@onready var city: StoppedClocks = get_parent()

func _ready() -> void:
	_font = load("res://resources/fonts/text_bold.tres")
	if solved():
		board = [0, 1, 2, 3, 4, 5, 6, 7, 8]
		_whole = 1.0
	_drawn.resize(9)
	for p in 9:
		_drawn[board[p]] = place(p)

func solved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

func place(p: int) -> Vector2:
	return CENTRE + Vector2((p % 3) - 1, (p / 3) - 1) * TILE

func is_whole() -> bool:
	for p in 9:
		if board[p] != p:
			return false
	return true

## slides the square at place p into the gap, if they are side by side
func slide(p: int) -> bool:
	var g := board.find(GAP)
	if absi(p % 3 - g % 3) + absi(p / 3 - g / 3) != 1:
		return false
	board[g] = board[p]
	board[p] = GAP
	Sound.play(&"tap", global_position + place(g), 0.05, -3.0, 700.0)
	return true

func _physics_process(delta: float) -> void:
	if not solved():
		var pts: Array = []
		for p in 9:
			pts.append(global_position + place(p))
		var k := _strike.struck(city.wanderer, pts, TILE * 0.5)
		if k >= 0 and board[k] != GAP:
			slide(k)
		if is_whole():
			ProgressManager.mark(WorldManager.current_id(), "puzzles", KEY)
			Sound.play(&"reveal", global_position + CENTRE)
			var fx := get_tree().get_first_node_in_group("fx") as Fx
			if fx:
				fx.ring(global_position + CENTRE, 140.0, MOON)
				fx.motes(global_position + CENTRE, 20, MOON)
	for p in 9:
		_drawn[board[p]] = _drawn[board[p]].lerp(place(p), 1.0 - exp(-delta * 16.0))
	_whole = move_toward(_whole, 1.0 if solved() else 0.0, delta * 0.7)
	if solved() and AbilityManager.time_runs():
		_hands += delta
	if OnScreen.near(self, 700.0, CENTRE):
		queue_redraw()

## the part of the whole face that belongs to square `s`, drawn with that square's centre at `at`
func _piece(s: int, at: Vector2, alpha: float) -> void:
	var home := place(s)
	var o := at - home          # moves the whole face so this square's part lands on `at`
	var r := Rect2(home - Vector2.ONE * TILE * 0.5, Vector2.ONE * TILE)
	draw_rect(Rect2(r.position + o + Vector2.ONE, r.size - Vector2.ONE * 2.0), Color(PAPER.darkened(0.1), alpha))
	# the ring, cut to this square
	var prev := Vector2.INF
	for k in 97:
		var q := CENTRE + Vector2.from_angle(k * TAU / 96.0) * 82.0
		if r.has_point(q) and prev != Vector2.INF and r.has_point(prev):
			draw_line(prev + o, q + o, Color(INK, alpha), 3.0, true)
		prev = q
	# the hours that fall in it
	for h in 12:
		var q := CENTRE + Vector2.from_angle(h * TAU / 12.0 - PI * 0.5) * 66.0
		if r.has_point(q):
			var label := str(12 if h == 0 else h)
			var sz := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, 18)
			draw_string(_font, q + o + Vector2(-sz.x * 0.5, 7), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(INK, alpha))
	if s == 4:   # the middle square carries the hands
		var mm := 55.0 / 60.0 + _hands / 60.0
		var hh := (11.0 + mm) / 12.0
		draw_line(CENTRE + o, CENTRE + o + Vector2.from_angle(hh * TAU - PI * 0.5) * 38.0, Color(INK, alpha), 5.0, true)
		draw_line(CENTRE + o, CENTRE + o + Vector2.from_angle(mm * TAU - PI * 0.5) * 56.0, Color(INK, alpha), 3.0, true)
		draw_circle(CENTRE + o, 5.0, Color(StoppedClocks.BRONZE, alpha))
	draw_rect(Rect2(r.position + o + Vector2.ONE, r.size - Vector2.ONE * 2.0), Color(INK, 0.5 * alpha), false, 1.5)

func _draw() -> void:
	# the frame on the wall, lit from behind by the moonlight the eye lets in
	var frame := Rect2(CENTRE - Vector2.ONE * (TILE * 1.5 + 10.0), Vector2.ONE * (TILE * 3.0 + 20.0))
	SoftGlow.paint(self, CENTRE, 220.0, Color(MOON, 0.18))
	draw_rect(frame, Color(0.12, 0.1, 0.09))
	draw_rect(frame, StoppedClocks.BRONZE.darkened(0.3), false, 4.0)
	for p in 9:
		var s: int = board[p]
		if s == GAP:
			continue
		var right := s == p
		_piece(s, _drawn[s], 1.0)
		if right and city.hinting(QUARTER):
			draw_rect(Rect2(_drawn[s] - Vector2.ONE * TILE * 0.5, Vector2.ONE * TILE), Color(MOON, 0.25), false, 2.0)
	if _whole > 0.0:   # the last piece comes back once the rest are in place
		_piece(GAP, place(GAP), _whole)
		draw_circle(CENTRE, 120.0, Color(MOON, 0.06 * _whole))

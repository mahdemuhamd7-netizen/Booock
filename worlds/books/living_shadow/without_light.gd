extends ShadowPlace
## 5. Without light. A door that fears the light stands open only in the dark, when he has no shadow; the
## stone behind it needs his shadow. No door closes on whoever stands in it, so the lamp is lit in the
## doorway itself, and the shadow is walked in by steps he takes and takes back.

const DARK := Rect2(230, -330, 220, 330)
const DOOR := Rect2(590, -150, 20, 150)
const ROOF := 190.0
const RIGHT := 800.0
var lamp: ShadowLamp
var dark: DarkPatch
var shy: Barrier
var gate: Barrier
var stone: ShadowPlate

func _build() -> void:
	guide("unlit", 50.0)
	lamp = ShadowLamp.new(Vector2(340, 0), 3.0, 1300.0)
	lamp.hung = true
	put(lamp)
	dark = put(DarkPatch.new(DARK))
	put(LampCord.new(Vector2(150, 0), lamp))
	stone = put(ShadowPlate.new(Vector2(645, 0)))
	shy = put(Barrier.new(DOOR, Barrier.Look.SHY))
	put(LampCord.new(Vector2(600, 0), lamp))
	var step := Barrier.new(Rect2(465, -97, 66, 12), Barrier.Look.BRIDGE, LivingShadow.HIS)
	step.through = true
	put(step)
	gate = put(Barrier.new(Rect2(RIGHT - 30, -ROOF - 160, 24, 160)))

func _rules() -> void:
	dark.lit = lamp.is_lit() or is_solved()
	shy.open = not lamp.is_lit()
	gate.open = is_solved() or stone.pressed()
	if at().x > RIGHT + 40.0 and at().x < 1000.0 and at().y < 10.0:
		solve()

func _paint() -> void:
	# the little house the shadow is walked into, seen through its wall
	Painted.slab(self, Rect2(DOOR.position.x, -ROOF + 20, RIGHT - DOOR.position.x, ROOF - 20), Color(0.05, 0.035, 0.09, 0.85))
	Strata.wall(self, Rect2(RIGHT - 34, -900, 32, 900 - ROOF - 160), WALL, Strata.Kind.MIRROR)
	draw_polyline(PackedVector2Array([Vector2(645, 2), Vector2(645, 14), Vector2(RIGHT - 18, 14), Vector2(RIGHT - 18, -ROOF)]), Color(LivingShadow.SHADE, 0.85 if stone.pressed() else 0.22), 2.5)
	SoftGlow.paint(self, Vector2(520, -120), 130.0, Color(LivingShadow.LAMP, 0.22))

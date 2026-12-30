class_name CityAir
extends Node2D
## The air of the stopped city: a low mist lying along the street, and dust hanging in the lamplight that
## drifts only where time runs. Inside the tower, shafts of moonlight from its windows. Drawn round the
## Wanderer, so it costs the same anywhere in the city.

const MIST := Color(0.75, 0.62, 0.55)
const MOON := Color(0.78, 0.86, 1.0)
const TOWER_FROM := 11120.0
var _t := 0.0
@onready var city: StoppedClocks = get_parent()

func _ready() -> void:
	z_index = 3

func _process(delta: float) -> void:
	if AbilityManager.time_runs():
		_t += delta
	queue_redraw()

func _draw() -> void:
	var cx := city.wanderer.global_position.x
	var inside := cx > TOWER_FROM
	var awake: float = city.awake[city.quarter()]
	# mist: long soft bands along the street, drifting slowly the way the town's time goes
	for k in 6:
		var w := 520.0 + k * 90.0
		# each band has its place in the street and drifts there; the view walks past it, it never rides along
		var at := k * 377.0 + _t * (6.0 + 10.0 * awake) * (1 + k % 2)
		var x := Fx.around(at, cx, 900.0)
		var y := 572.0 + (k % 3) * 9.0
		var col := Color(MOON if inside else MIST, 0.028 * _edge(x - cx, 900.0))
		draw_set_transform(Vector2(x, y), 0.0, Vector2(1.0, 0.12))
		draw_circle(Vector2.ZERO, w * 0.5, col)
		draw_circle(Vector2.ZERO, w * 0.32, col)
		draw_set_transform(Vector2.ZERO)
	# dust motes, each on its own slow loop; held still with the town
	var motes := PackedVector2Array()
	var sizes := PackedFloat32Array()
	var cols := PackedColorArray()
	for k in 46:
		var seed := float(k) * 12.9898
		var bx := Fx.around(fposmod(sin(seed) * 43758.5, 1.0) * 1800.0, cx, 900.0)
		var by := 140.0 + fposmod(sin(seed * 1.7) * 23421.6, 1.0) * 440.0
		var p := Vector2(bx + sin(_t * 0.4 + k) * 22.0, by + sin(_t * 0.27 + k * 0.7) * 14.0 - fposmod(_t * 4.0 + k * 9.0, 30.0))
		var a := (0.25 + 0.25 * sin(_t * 1.1 + k)) * _edge(bx - cx, 900.0)
		motes.append(p)
		sizes.append(1.1 + (k % 3) * 0.5)
		cols.append(Color(MOON if inside else Color(1.0, 0.86, 0.62), a * 0.6))
	Painted.dots(self, motes, sizes, cols)
	# moonlight falling through the tower's windows, slanting down to the floor
	if inside:
		for room in [0.0, 840.0, 1640.0, 2440.0]:     # the windows of TowerInside's rooms
			var wx: float = TOWER_FROM + room + 150.0
			if absf(wx - cx) > 1100.0:
				continue
			var top := Vector2(wx, 150)
			var beam := PackedVector2Array([top + Vector2(-14, 0), top + Vector2(14, 0), Vector2(wx + 210, 600), Vector2(wx + 120, 600)])
			draw_colored_polygon(beam, Color(MOON, 0.05))
			draw_colored_polygon(PackedVector2Array([beam[0].lerp(beam[1], 0.3), beam[0].lerp(beam[1], 0.7), beam[2].lerp(beam[3], 0.3), beam[2].lerp(beam[3], 0.7)]), Color(MOON, 0.04))

## fades a thing out near the ends of the stretch it wraps round in, so it never pops in or out
func _edge(off: float, half: float) -> float:
	return clampf((half - absf(off)) / (half * 0.25), 0.0, 1.0)

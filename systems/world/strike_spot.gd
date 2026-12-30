class_name StrikeSpot
extends RefCounted
## Tells whether the Wanderer's slash, in any direction, meets a point this swing. Puzzles keep one and ask
## it each frame which of their parts were struck; a swing counts once, for the nearest part it meets.

var _hit := false

## the index of the point (within `radius` of the slash's box) struck this frame, or -1
func struck(w: Wanderer, points: Array, radius: float) -> int:
	if w == null or not w.attack_hitting():
		_hit = false
		return -1
	if _hit:
		return -1
	var box := Rect2(w.hit_shape.global_position - (w.hit_shape.shape as RectangleShape2D).size * 0.5, (w.hit_shape.shape as RectangleShape2D).size)
	var best := -1
	var best_d := INF
	for i in points.size():
		var p: Vector2 = points[i]
		var near := Vector2(clampf(p.x, box.position.x, box.end.x), clampf(p.y, box.position.y, box.end.y))
		if near.distance_to(p) <= radius:
			var d := p.distance_to(box.get_center())
			if d < best_d:
				best_d = d
				best = i
	if best >= 0:
		_hit = true
		var fx := w.get_tree().get_first_node_in_group("fx") as Fx
		if fx:                                  # every slash that meets something is felt the same way
			var p: Vector2 = points[best]
			fx.flash(p, 42.0, Fx.GOLD, 0.2)
			fx.sparks(p, (p - w.global_position - Vector2(0, -26)).normalized(), 7)
			fx.shake(2.5)
	return best

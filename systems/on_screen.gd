class_name OnScreen
## Things drawn in code that animate only need redrawing while the camera can see them.
## Redrawing everything every frame, seen or not, is what kept phones busy.
## `at` is the point (in the node's own space) to test, for nodes that draw away from their origin.

static func near(ci: CanvasItem, margin := 500.0, at := Vector2.ZERO) -> bool:
	if not ci.is_visible_in_tree():
		return false
	var p := ci.get_global_transform_with_canvas() * at
	return ci.get_viewport_rect().grow(margin).has_point(p)

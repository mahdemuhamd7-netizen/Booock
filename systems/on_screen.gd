class_name OnScreen
## Things drawn in code that animate only need redrawing while the camera can see them.
## Redrawing everything every frame, seen or not, is what kept phones busy.

static func near(ci: CanvasItem, margin := 500.0) -> bool:
	if not ci.is_visible_in_tree():
		return false
	var p := ci.get_global_transform_with_canvas().origin
	return ci.get_viewport_rect().grow(margin).has_point(p)

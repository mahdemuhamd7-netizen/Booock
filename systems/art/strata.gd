class_name Strata
extends RefCounted
## What each book's region stands on, cut open, and the walls built there: clay over old brick and the earth of
## older streets, timbers that carry a town still being built, black stone with the town hanging head down in it.
## Painted tiles (tools/draw_art.py), laid at the canvas's own coordinates, so blocks that touch show one ground.

enum Kind { EARTH, TIMBER, MIRROR, TOWER, GLASS, TABLETS, QUILT, POST, CRYSTAL, WORKS, STRAND, BLOOM, NURSERY, PALACE, PAPER, WHITE, INK }

## where a region's pictures are, what its ground and its walls are made of, and how the light falls on them
const LOOK := {
	Kind.EARTH: ["res://worlds/books/yesterday/art/%s.png", "earth", "clay", Color(0.62, 0.52, 0.5)],
	Kind.TIMBER: ["res://worlds/books/tomorrow/art/%s.png", "timber", "panel", Color(0.74, 0.7, 0.74)],
	Kind.MIRROR: ["res://worlds/books/living_shadow/art/%s.png", "mirror", "slab", Color(0.72, 0.68, 0.76)],
	Kind.TOWER: ["res://worlds/books/last_light/art/%s.png", "course", "slab", Color(0.8, 0.84, 0.86)],
	Kind.GLASS: ["res://worlds/books/black_mirrors/art/%s.png", "pane", "slab", Color(0.95, 0.92, 1.0)],
	Kind.TABLETS: ["res://worlds/books/lost_names/art/%s.png", "earth", "slab", Color(0.92, 0.84, 0.84)],
	Kind.QUILT: ["res://worlds/books/sleeping_city/art/%s.png", "earth", "slab", Color(0.96, 0.94, 0.92)],
	Kind.POST: ["res://worlds/books/last_letter/art/%s.png", "earth", "slab", Color(0.94, 0.86, 0.84)],
	Kind.CRYSTAL: ["res://worlds/books/glass_kingdom/art/%s.png", "earth", "slab", Color(0.9, 1.0, 1.0)],
	Kind.WORKS: ["res://worlds/books/mechanical_city/art/%s.png", "earth", "slab", Color(1.0, 0.95, 0.88)],
	Kind.STRAND: ["res://worlds/books/turned_sea/art/%s.png", "earth", "slab", Color(1.0, 0.95, 0.95)],
	Kind.BLOOM: ["res://worlds/books/last_garden/art/%s.png", "earth", "slab", Color(0.95, 1.0, 0.95)],
	Kind.NURSERY: ["res://worlds/books/sleepless_child/art/%s.png", "earth", "slab", Color(1.0, 0.96, 0.98)],
	Kind.PALACE: ["res://worlds/books/seven_doors/art/%s.png", "earth", "slab", Color(1.0, 0.97, 0.94)],
	Kind.PAPER: ["res://worlds/books/unknown_writer/art/%s.png", "earth", "slab", Color(1.0, 1.0, 1.0)],
	Kind.WHITE: ["res://worlds/books/white_page/art/%s.png", "earth", "slab", Color(1.0, 1.0, 1.0)],
	Kind.INK: ["res://worlds/books/ink_seed/art/%s.png", "earth", "slab", Color(1.0, 1.0, 1.0)],
}

static func lay(c: CanvasItem, r: Rect2, kind: Kind) -> void:
	c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var k: Array = LOOK[kind]
	Painted.ground(c, r, k[0], k[1], k[2], k[3])

## a wall standing in the street, the way that region builds. `col` says how much light falls on it.
static func wall(c: CanvasItem, r: Rect2, col: Color, kind: Kind) -> void:
	if c.texture_repeat != CanvasItem.TEXTURE_REPEAT_ENABLED:
		c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var k: Array = LOOK[kind]
	var v := clampf(col.v * 2.3, 0.3, 0.75)
	var tint: Color = k[3]
	Painted.tile(c, Painted.of(k[0], k[2]), r, Color(tint.r * v, tint.g * v, tint.b * v) / tint.v)
	c.draw_rect(Rect2(r.position, Vector2(2.0, r.size.y)), Color(Painted.GOLD, 0.22))
	c.draw_rect(Rect2(r.end.x - 5.0, r.position.y, 5.0, r.size.y), Color(0, 0, 0, 0.3))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, 6.0)), Color(0, 0, 0, 0.3))

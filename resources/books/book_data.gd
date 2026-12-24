class_name BookData
extends Resource
## One book of the library. Its world is a scene of its own; progress inside it lives in ProgressManager.

@export var id: StringName
@export var title: String
@export var wing_id := 0                       ## 1..6, or 0 for the test shelf
@export_file("*.tscn") var world_scene := ""   ## empty: the book's world is not built yet
@export_multiline var description := ""
@export var unlocked_at_start := false
@export var entry_point: StringName = &"Entry" ## Marker2D in the world scene where the Wanderer appears
@export var artwork: Texture2D                 ## cover art; until there is some, the cover is drawn in cover_colour
@export var cover_colour := Color(0.36, 0.16, 0.11)

func has_world() -> bool:
	return world_scene != ""

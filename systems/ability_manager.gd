extends Node
## Ability Manager: the Wanderer's lasting abilities and where each one comes from.
## An ability is earned when its source book is finished. The table lives in the library's layout data
## (resources/library/library_layout.gd) so it can be changed without touching code.

signal granted(id: StringName)

const LAYOUT := preload("res://resources/library/library_layout.gd")

## ability -> the book that gives it
func sources() -> Dictionary:
	return {&"dash": LAYOUT.DASH_FROM_BOOK}

func has(id: StringName) -> bool:
	return String(id) in ProgressManager.abilities

func grant(id: StringName) -> void:
	if not has(id):
		ProgressManager.abilities.append(String(id))
		ProgressManager.save_game()
		granted.emit(id)

## Grants whatever the finished books have earned (called on coming back to the library).
func refresh() -> void:
	var src := sources()
	for id in src:
		if ProgressManager.book(src[id]).completed:
			grant(id)

## Puts the Wanderer's and the touch buttons' abilities in step with what has been earned.
func apply(wanderer: Node, touch: Node) -> void:
	wanderer.dash_unlocked = has(&"dash")
	if touch and touch.has_method("set_dash_visible"):
		touch.set_dash_visible(has(&"dash"))

extends Node
## World Manager: enters a book's world and returns to the library. Only one world is loaded at a time;
## the Scene Manager frees the old one before loading the next.

signal entered_book(id: StringName)
signal returned_to_library(from: StringName)

var current_book: BookData = null
var busy := false

func current_id() -> StringName:
	return current_book.id if current_book else &""

## Called by a book world started directly (tests, editor) so its state lookups work.
func adopt(book: BookData) -> void:
	current_book = book

func enter_book(id: StringName, library_pos: Vector2, screen_pos: Vector2) -> bool:
	if busy or not BookManager.can_enter(id):
		return false
	busy = true
	var data := BookManager.get_book(id)
	var st := ProgressManager.book(id)
	st.unlocked = true
	st.entered = true
	LibraryManager.set_return(id, library_pos)
	ProgressManager.location = String(id)
	ProgressManager.save_game()
	var wing := BookManager.wing(data.wing_id)
	TransitionManager.card(data.title, wing.display_name() if wing else "", id)
	await TransitionManager.open_book(screen_pos, data.cover_colour)
	current_book = data
	await SceneManager.goto(data.world_scene, false)
	SceneManager.current_world().resume()
	await TransitionManager.reveal()
	busy = false
	entered_book.emit(id)
	return true

func can_return() -> bool:
	return current_book != null and not busy and not SceneManager.moving and not GameManager.has_flag("exit_blocked")

func return_to_library() -> bool:
	if not can_return():
		return false
	busy = true
	var from := current_book.id
	ProgressManager.book(from).return_point = ProgressManager.library.return_pos
	ProgressManager.location = "library"
	ProgressManager.save_game()
	TransitionManager.card("قلب المكتبة", "", from)
	await TransitionManager.close_book(current_book.cover_colour)
	current_book = null
	await SceneManager.goto(LibraryManager.LIBRARY_SCENE, false)
	await TransitionManager.reveal()
	busy = false
	returned_to_library.emit(from)
	return true

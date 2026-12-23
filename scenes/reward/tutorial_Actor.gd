extends EventActionActor


const SHOW_GEMS: StringName = &"show_gems"
const SHOW_BOOK: StringName = &"show_book"
const CLOSE_BOOK: StringName = &"close_book"
const SHOW_BOOK_FINISHED: StringName = &"finished"
#animaciones
const BOOK_APPEAR_ANIMATION: StringName = &"MountainAppear"
const CLOSE_BOOK_ANIMATION: StringName = &"tutorial_book_close"



var _active_action_id: StringName ##deberia estar en clase super



@onready var book_tutorial_animation_player: AnimationPlayer = $AnimationPlayer
##mal, las referencias deberian ser hijas o hermanas
@onready var shine_camera: Camera3D = $"../../CameraContainer2/ShineCamera"
@onready var book_camera: Camera3D = $"../../CameraContainer2/BookCamera"
@onready var bar_camera: Camera3D = $"../../CameraContainer2/BarCameraOtherAngle"

func start_action(action_id: StringName, _parameters: Dictionary) -> bool:
	match action_id:
		SHOW_BOOK:
			return _show_book()
		CLOSE_BOOK:
			return _close_book()
		#OPEN_AND_CLAIM_ACTION:
		#	if _state != State.IDLE and _state != State.READY_FOR_CHEST:
		#		return false
		_:
			return false

	_active_action_id = action_id
	return true
	
func _show_book()-> bool:

	if not book_tutorial_animation_player.has_animation(BOOK_APPEAR_ANIMATION):
		push_error("Missing reward camera animation '%s'." % BOOK_APPEAR_ANIMATION)
		return false

	#_state = State.PLAYING_INTRO
	_active_action_id = SHOW_BOOK
	action_started.emit(SHOW_BOOK)
	UiEventBus.changeCamera.emit(book_camera, 2.0)
	call_deferred("_play_show_book_animation")
	return true

func _close_book()->bool:
	if not book_tutorial_animation_player.has_animation(CLOSE_BOOK_ANIMATION):
		push_error("Missing reward camera animation '%s'." % CLOSE_BOOK_ANIMATION)
		return false

	#_state = State.PLAYING_INTRO
	_active_action_id = CLOSE_BOOK
	action_started.emit(CLOSE_BOOK)
	
	call_deferred("_play_book_close_animation")
	return true
func _play_show_book_animation() -> void:
	book_tutorial_animation_player.play(BOOK_APPEAR_ANIMATION)
	var finished_animation: StringName = await book_tutorial_animation_player.animation_finished

	if finished_animation != BOOK_APPEAR_ANIMATION:
		var interrupted_by := finished_animation
		_active_action_id = &""
		action_failed.emit(
			SHOW_BOOK,
			"Intro animation '%s' was interrupted by '%s'."
			% [BOOK_APPEAR_ANIMATION, interrupted_by]
		)
		return
		
	_active_action_id = &""
	action_completed.emit(SHOW_BOOK, SHOW_BOOK_FINISHED, {})
	
func _play_book_close_animation() -> void:
	book_tutorial_animation_player.play(CLOSE_BOOK_ANIMATION)
	var finished_animation: StringName = await book_tutorial_animation_player.animation_finished

	if finished_animation != CLOSE_BOOK_ANIMATION:
		var interrupted_by := finished_animation
		_active_action_id = &""
		action_failed.emit(
			CLOSE_BOOK,
			"Intro animation '%s' was interrupted by '%s'."
			% [CLOSE_BOOK_ANIMATION, interrupted_by]
		)
		return
	UiEventBus.changeCamera.emit(bar_camera, 2.0)	
	_active_action_id = &""
	action_completed.emit(CLOSE_BOOK, SHOW_BOOK_FINISHED, {})

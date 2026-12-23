class_name NewRewardSceneController
extends EventActionActor

const OPEN_AND_CLAIM_ACTION: StringName = &"open_and_claim"
const PLAY_INTRO_ACTION: StringName = &"play_intro"
const CLAIMED_OUTCOME: StringName = &"claimed"
const INTRO_FINISHED_OUTCOME: StringName = &"finished"
const INTRO_ANIMATION: StringName = &"chest_animations/chest_camera_init"
const OPEN_ANIMATION: StringName = &"chest_animations/chest_camera_open"

enum State {
	IDLE,
	PLAYING_INTRO,
	READY_FOR_CHEST,
	WAITING_FOR_CHEST,
	OPENING,
	WAITING_FOR_CLAIM,
	COMPLETED
}

@export var chest_button: SB_Button3D
@export var add_passive_item_button: SB_Button3D
@export var passive_item_element: PassiveItemElement

@onready var reward_camera: Camera3D = $reward_camera/Camera
@onready var reward_camera_animation_player: AnimationPlayer = $reward_camera/AnimationPlayer
@onready var book_camera: Camera3D = $Player/BookCamera

var _state: State = State.IDLE
var _active_action_id: StringName


func _ready() -> void:
	MusicManager.play_music(Constants.MUSIC_EVENT)
	UiEventBus.book_button_visible.emit(false)
	UiEventBus.selection_button_visible.emit(false)
	UiEventBus.deactivate_status_view_component.emit()

	chest_button.enabled = false
	add_passive_item_button.enabled = false
	chest_button.pressed.connect(_on_chest_pressed)
	passive_item_element.item_claimed.connect(_on_item_claimed)


func start_action(action_id: StringName, _parameters: Dictionary) -> bool:
	match action_id:
		PLAY_INTRO_ACTION:
			if _state != State.IDLE:
				return false
			return _start_intro()
		OPEN_AND_CLAIM_ACTION:
			if _state != State.IDLE and _state != State.READY_FOR_CHEST:
				return false
		_:
			return false

	_active_action_id = action_id
	_state = State.WAITING_FOR_CHEST
	chest_button.enabled = true
	return true


func get_map_camera() -> Camera3D:
	return book_camera


func _start_intro() -> bool:
	if not reward_camera_animation_player.has_animation(INTRO_ANIMATION):
		push_error("Missing reward camera animation '%s'." % INTRO_ANIMATION)
		return false

	_state = State.PLAYING_INTRO
	_active_action_id = PLAY_INTRO_ACTION
	action_started.emit(PLAY_INTRO_ACTION)
	UiEventBus.changeCamera.emit(reward_camera, 0.0)
	call_deferred("_play_intro_animation")
	return true


func _play_intro_animation() -> void:
	reward_camera_animation_player.play(INTRO_ANIMATION)
	var finished_animation: StringName = await reward_camera_animation_player.animation_finished
	if _state != State.PLAYING_INTRO:
		return
	if finished_animation != INTRO_ANIMATION:
		var interrupted_by := finished_animation
		_state = State.IDLE
		_active_action_id = &""
		action_failed.emit(
			PLAY_INTRO_ACTION,
			"Intro animation '%s' was interrupted by '%s'."
			% [INTRO_ANIMATION, interrupted_by]
		)
		return

	_state = State.READY_FOR_CHEST
	_active_action_id = &""
	action_completed.emit(PLAY_INTRO_ACTION, INTRO_FINISHED_OUTCOME, {})


func _on_chest_pressed() -> void:
	if _state != State.WAITING_FOR_CHEST:
		return
	if not reward_camera_animation_player.has_animation(OPEN_ANIMATION):
		action_failed.emit(
			_active_action_id,
			"Missing reward camera animation '%s'." % OPEN_ANIMATION
		)
		return

	_state = State.OPENING
	chest_button.enabled = false
	action_started.emit(_active_action_id)
	reward_camera_animation_player.play(OPEN_ANIMATION)
	var finished_animation: StringName = await reward_camera_animation_player.animation_finished
	if _state != State.OPENING:
		return
	if finished_animation != OPEN_ANIMATION:
		var interrupted_by := finished_animation
		_state = State.READY_FOR_CHEST
		_active_action_id = &""
		action_failed.emit(
			OPEN_AND_CLAIM_ACTION,
			"Chest animation '%s' was interrupted by '%s'."
			% [OPEN_ANIMATION, interrupted_by]
		)
		return

	_state = State.WAITING_FOR_CLAIM
	add_passive_item_button.enabled = true


func _on_item_claimed() -> void:
	if _state != State.WAITING_FOR_CLAIM:
		return

	_state = State.COMPLETED
	add_passive_item_button.enabled = false
	action_completed.emit(_active_action_id, CLAIMED_OUTCOME, {})

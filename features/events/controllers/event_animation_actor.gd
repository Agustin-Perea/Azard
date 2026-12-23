class_name EventAnimationActor
extends EventActionActor

const PLAY_ANIMATION_ACTION: StringName = &"play_animation"
const ANIMATION_FINISHED_OUTCOME: StringName = &"finished"

@onready var scene_bindings: EventSceneBindings = $"../EventSceneBindings"

var _active_action_id: StringName
var _run_id := 0

## animation_player_id, animation_name, camera_id, camera_transition
func start_action(action_id: StringName, parameters: Dictionary) -> bool:
	if action_id != PLAY_ANIMATION_ACTION or not _active_action_id.is_empty():
		return false

	var animation_player_id := StringName(str(parameters.get("animation_player_id", "")))
	var animation_name := StringName(str(parameters.get("animation_name", "")))
	if animation_player_id.is_empty() or animation_name.is_empty():
		push_error("Event animation action requires animation_player_id and animation_name parameters.")
		return false

	var player_node := scene_bindings.resolve(animation_player_id)
	if not player_node is AnimationPlayer:
		push_error("Event animation binding '%s' is not an AnimationPlayer." % animation_player_id)
		return false

	var animation_player := player_node as AnimationPlayer
	if not animation_player.has_animation(animation_name):
		push_error(
			"Animation '%s' is missing from AnimationPlayer binding '%s'."
			% [animation_name, animation_player_id]
		)
		return false

	var camera_id := StringName(str(parameters.get("camera_id", "")))
	if not camera_id.is_empty():
		var camera_node := scene_bindings.resolve(camera_id)
		if not camera_node is Camera3D:
			push_error("Event camera binding '%s' is not a Camera3D." % camera_id)
			return false
		var transition_time := float(parameters.get("camera_transition", 0.0))
		UiEventBus.changeCamera.emit(camera_node, transition_time)

	_active_action_id = action_id
	_run_id += 1
	action_started.emit(action_id)
	call_deferred("_play_animation", animation_player, animation_name, action_id, _run_id)
	return true


func _play_animation(
	animation_player: AnimationPlayer,
	animation_name: StringName,
	action_id: StringName,
	run_id: int
) -> void:
	animation_player.play(animation_name)
	var finished_animation: StringName = await animation_player.animation_finished
	if run_id != _run_id or action_id != _active_action_id:
		return

	_active_action_id = &""
	if finished_animation != animation_name:
		action_failed.emit(
			action_id,
			"Animation '%s' was interrupted by '%s'." % [animation_name, finished_animation]
		)
		return

	action_completed.emit(action_id, ANIMATION_FINISHED_OUTCOME, {})

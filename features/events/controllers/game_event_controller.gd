class_name GameEventController
extends Node

signal event_finished(event_id: StringName)
signal event_failed(event_id: StringName, reason: String)

@export var event_definition: GameEventDefinition
@export var auto_start := false

# el dialogue layout podria ser parte del layout global
@onready var dialogue_layout: DialogueLayout = $"../UI/DialogueLayout/Control"
@onready var scene_bindings: EventSceneBindings = $"../EventSceneBindings"

var runner: GameEventRunner
var dialogue_presenter: DialoguePresenter
var _finish_emitted := false
var _failure_emitted := false
var _active_actor: EventActionActor
var _active_action_step: EventActionStepDefinition
var _active_action_completed := false
var _action_run_id := 0


func _ready() -> void:
	dialogue_presenter = DialoguePresenter.new(dialogue_layout)
	dialogue_presenter.advance_requested.connect(_on_advance_requested)
	dialogue_presenter.choice_requested.connect(_on_choice_requested)
	if auto_start and event_definition != null:
		call_deferred("start_event", event_definition.id)


func _exit_tree() -> void:
	_disconnect_active_actor()
	if dialogue_presenter != null:
		dialogue_presenter.dispose()


func start_event(event_id: StringName) -> bool:
	if event_definition == null:
		push_error("GameEventController has no event definition assigned.")
		return false
	if event_id != event_definition.id:
		push_error("Requested event '%s' does not match configured event '%s'." % [event_id, event_definition.id])
		return false
	if runner != null and runner.is_active():
		push_error("GameEventController cannot start another event while one is active.")
		return false

	runner = GameEventRunner.new()
	_finish_emitted = false
	_failure_emitted = false
	if not runner.start(event_definition):
		_failure_emitted = true
		event_failed.emit(event_definition.id, runner.last_error)
		return false
	_process_current_step()
	return true


func get_current_page() -> EventPageDefinition:
	if runner == null:
		return null
	return runner.get_current_page()


func submit_choice(choice_id: StringName) -> bool:
	if dialogue_presenter == null:
		return false
	return dialogue_presenter.submit_choice(choice_id)


func submit_advance() -> bool:
	if dialogue_presenter == null:
		return false
	return dialogue_presenter.submit_advance()


func fail_event(reason: String) -> void:
	_fail_event(reason)


func advance_event() -> GameEventSession.StepResult:
	if runner == null:
		push_error("Cannot advance an event before it has started.")
		return GameEventSession.StepResult.INVALID_STATE
	if _should_wait_for_background_action():
		if _failure_emitted:
			return GameEventSession.StepResult.INVALID_STATE
		return GameEventSession.StepResult.WAITING_FOR_ACTION
	return _handle_step_result(runner.advance())


func choose_option(choice_id: StringName) -> GameEventSession.StepResult:
	if runner == null:
		push_error("Cannot choose an option before an event has started.")
		return GameEventSession.StepResult.INVALID_STATE
	if _should_wait_for_background_action():
		if _failure_emitted:
			return GameEventSession.StepResult.INVALID_STATE
		var page := runner.get_current_page()
		if page == null or not _page_has_choice(page, choice_id):
			return _handle_step_result(runner.choose(choice_id))
		return GameEventSession.StepResult.WAITING_FOR_ACTION
	return _handle_step_result(runner.choose(choice_id))


func _handle_step_result(result: GameEventSession.StepResult) -> GameEventSession.StepResult:
	match result:
		GameEventSession.StepResult.ADVANCED:
			_process_current_step()
		GameEventSession.StepResult.COMPLETED:
			if _active_action_step != null \
			and _active_action_step.advance_after_seconds >= 0.0 \
			and not _active_action_completed:
				return result
			_finish_event()
	if runner != null and runner.status == GameEventRunner.Status.FAILED:
		_fail_event(runner.last_error)
	return result


func _process_current_step() -> void:
	var page := runner.get_current_page()
	if page != null:
		dialogue_presenter.present_page(
			page,
			_current_page_waits_for_active_action() and not _active_action_completed
		)
		if page.auto_advance:
			call_deferred("_auto_advance_page", page.id)
		return

	var action_step := runner.get_current_action_step()
	if action_step != null:
		_start_action(action_step)
		return

	_fail_event("Active event has no valid current step.")


func _auto_advance_page(page_id: StringName) -> void:
	if runner == null or not runner.is_active():
		return
	var current_page := runner.get_current_page()
	if current_page == null or current_page.id != page_id or not current_page.auto_advance:
		return
	advance_event()


func _start_action(action_step: EventActionStepDefinition) -> void:
	if _active_action_step != null:
		if not _active_action_completed:
			_fail_event(
				"Cannot start action '%s' while background action '%s' is still running."
				% [action_step.id, _active_action_step.id]
			)
			return
		_disconnect_active_actor()

	var actor_node := scene_bindings.resolve(action_step.actor_id)
	if not (actor_node is EventActionActor):
		_fail_event(
			"Event action '%s' resolved actor '%s' to a node that does not extend EventActionActor."
			% [action_step.id, action_step.actor_id]
		)
		return

	_active_actor = actor_node as EventActionActor
	_active_action_step = action_step
	_active_action_completed = false
	_action_run_id += 1
	_active_actor.action_started.connect(_on_action_started)
	_active_actor.action_completed.connect(_on_action_completed)
	_active_actor.action_failed.connect(_on_action_failed)

	if not _active_actor.start_action(action_step.action_id, action_step.parameters):
		_disconnect_active_actor()
		_fail_event(
			"Actor '%s' rejected event action '%s'."
			% [action_step.actor_id, action_step.action_id]
		)
		return

	if action_step.advance_after_seconds >= 0.0:
		call_deferred(
			"_continue_background_action_after_delay",
			action_step.id,
			_action_run_id
		)


func _on_action_started(action_id: StringName) -> void:
	if _active_action_step == null or action_id != _active_action_step.action_id:
		return
	dialogue_presenter.close()


func _on_action_completed(
	action_id: StringName,
	outcome: StringName,
	_result: Dictionary
) -> void:
	if _active_action_step == null or action_id != _active_action_step.action_id:
		return
	if _active_action_completed:
		return
	if _active_action_step.advance_after_seconds >= 0.0:
		_active_action_completed = true
		_disconnect_active_actor_signals()
		if runner != null and runner.is_completed():
			_finish_event()
		elif _current_page_waits_for_active_action():
			dialogue_presenter.set_waiting_for_action(false)
			dialogue_presenter.unlock_input()
		return

	_active_action_completed = true
	_disconnect_active_actor()
	_handle_step_result(runner.complete_action(outcome))


func _on_action_failed(action_id: StringName, reason: String) -> void:
	if _active_action_step == null or action_id != _active_action_step.action_id:
		return
	if _active_action_completed:
		return
	var actor_id := _active_action_step.actor_id
	_disconnect_active_actor()
	_fail_event(
		"Actor '%s' failed action '%s': %s"
		% [actor_id, action_id, reason]
	)


func _disconnect_active_actor() -> void:
	_disconnect_active_actor_signals()
	_active_actor = null
	_active_action_step = null
	_active_action_completed = false
	_action_run_id += 1


func _disconnect_active_actor_signals() -> void:
	if _active_actor != null and is_instance_valid(_active_actor):
		if _active_actor.action_started.is_connected(_on_action_started):
			_active_actor.action_started.disconnect(_on_action_started)
		if _active_actor.action_completed.is_connected(_on_action_completed):
			_active_actor.action_completed.disconnect(_on_action_completed)
		if _active_actor.action_failed.is_connected(_on_action_failed):
			_active_actor.action_failed.disconnect(_on_action_failed)


func _continue_background_action_after_delay(action_step_id: StringName, run_id: int) -> void:
	if _active_action_step == null or _active_action_step.id != action_step_id:
		return
	var action_step := _active_action_step
	await get_tree().create_timer(action_step.advance_after_seconds).timeout

	if run_id != _action_run_id or _active_action_step != action_step:
		return
	if runner == null or not runner.is_active():
		return
	var current_action := runner.get_current_action_step()
	if current_action == null or current_action.id != action_step_id:
		_fail_event(
			"Background action '%s' lost its active event step before its continuation."
			% action_step_id
		)
		return

	_handle_step_result(runner.continue_action(action_step.continue_to_step_id))


func _should_wait_for_background_action() -> bool:
	var page := runner.get_current_page()
	if page == null or page.wait_for_action_id.is_empty():
		return false
	if _active_action_step == null or _active_action_step.id != page.wait_for_action_id:
		_fail_event(
			"Page '%s' waits for background action '%s', but that action is not active."
			% [page.id, page.wait_for_action_id]
		)
		return true
	return not _active_action_completed


func _page_has_choice(page: EventPageDefinition, choice_id: StringName) -> bool:
	for choice: EventChoiceDefinition in page.choices:
		if choice != null and choice.id == choice_id:
			return true
	return false


func _current_page_waits_for_active_action() -> bool:
	if runner == null or _active_action_step == null:
		return false
	var page := runner.get_current_page()
	return page != null and page.wait_for_action_id == _active_action_step.id


func _finish_event() -> void:
	if _finish_emitted:
		return
	_finish_emitted = true
	dialogue_presenter.close()
	_disconnect_active_actor()
	event_finished.emit(event_definition.id)


func _fail_event(reason: String) -> void:
	if _failure_emitted:
		return
	if runner != null and runner.status == GameEventRunner.Status.ACTIVE:
		runner.fail(reason)
	_disconnect_active_actor()
	dialogue_presenter.close()
	_failure_emitted = true
	if event_definition == null:
		push_error(reason)
		event_failed.emit(&"", reason)
	else:
		event_failed.emit(event_definition.id, reason)


func _on_advance_requested() -> void:
	advance_event()


func _on_choice_requested(choice_id: StringName) -> void:
	choose_option(choice_id)

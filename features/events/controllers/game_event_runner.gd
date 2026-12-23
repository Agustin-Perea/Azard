class_name GameEventRunner
extends RefCounted

enum Status { IDLE, ACTIVE, COMPLETED, FAILED }

var _session: GameEventSession
var status: Status = Status.IDLE
var last_error: String = ""


func start(event_definition: GameEventDefinition) -> bool:
	if status == Status.ACTIVE:
		last_error = "An event is already running."
		push_error(last_error)
		return false
	if event_definition == null:
		last_error = "Cannot start an event without a definition."
		push_error(last_error)
		status = Status.FAILED
		return false

	var validation_errors := event_definition.validate()
	if not validation_errors.is_empty():
		last_error = "Invalid event '%s':\n%s" % [event_definition.id, "\n".join(validation_errors)]
		push_error(last_error)
		status = Status.FAILED
		return false

	_session = GameEventSession.new(event_definition)
	status = Status.ACTIVE
	last_error = ""
	return true


func get_current_page() -> EventPageDefinition:
	if status != Status.ACTIVE or _session == null:
		return null
	return _session.get_current_page()


func get_current_action_step() -> EventActionStepDefinition:
	if status != Status.ACTIVE or _session == null:
		return null
	return _session.get_current_action_step()


func advance() -> GameEventSession.StepResult:
	if status != Status.ACTIVE or _session == null:
		return GameEventSession.StepResult.INVALID_STATE
	return _record_step(_session.advance())


func choose(choice_id: StringName) -> GameEventSession.StepResult:
	if status != Status.ACTIVE or _session == null:
		return GameEventSession.StepResult.INVALID_STATE
	return _record_step(_session.choose(choice_id))


func complete_action(outcome: StringName) -> GameEventSession.StepResult:
	if status != Status.ACTIVE or _session == null:
		return GameEventSession.StepResult.INVALID_STATE
	return _record_step(_session.complete_action(outcome))


func continue_action(next_step_id: StringName) -> GameEventSession.StepResult:
	if status != Status.ACTIVE or _session == null:
		return GameEventSession.StepResult.INVALID_STATE
	return _record_step(_session.continue_action(next_step_id))


func fail(reason: String) -> void:
	last_error = reason
	status = Status.FAILED
	push_error(reason)


func is_active() -> bool:
	return status == Status.ACTIVE


func is_completed() -> bool:
	return status == Status.COMPLETED


func _record_step(result: GameEventSession.StepResult) -> GameEventSession.StepResult:
	if result == GameEventSession.StepResult.COMPLETED:
		status = Status.COMPLETED
	elif result == GameEventSession.StepResult.INVALID_TRANSITION \
	or result == GameEventSession.StepResult.INVALID_OUTCOME:
		last_error = "Event session received an invalid step transition or action outcome."
		status = Status.FAILED
		push_error(last_error)
	elif result == GameEventSession.StepResult.ADVANCED:
		last_error = ""
	return result

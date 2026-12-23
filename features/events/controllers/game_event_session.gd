class_name GameEventSession
extends RefCounted

enum Status { ACTIVE, COMPLETED }
enum StepResult {
	ADVANCED,
	COMPLETED,
	INVALID_STATE,
	INVALID_ACTION,
	INVALID_CHOICE,
	INVALID_OUTCOME,
	INVALID_TRANSITION,
	WAITING_FOR_ACTION
}

var event_definition: GameEventDefinition
var current_step_id: StringName
var visited_step_ids: Array[StringName] = []
var status: Status = Status.ACTIVE


func _init(definition: GameEventDefinition) -> void:
	event_definition = definition
	current_step_id = definition.start_step_id
	visited_step_ids.append(current_step_id)


func get_current_page() -> EventPageDefinition:
	if status != Status.ACTIVE:
		return null
	return event_definition.get_page(current_step_id)


func get_current_action_step() -> EventActionStepDefinition:
	if status != Status.ACTIVE:
		return null
	return event_definition.get_action_step(current_step_id)


func advance() -> StepResult:
	if status != Status.ACTIVE:
		return StepResult.INVALID_STATE

	var page := get_current_page()
	if page == null:
		return StepResult.INVALID_ACTION
	if not page.choices.is_empty():
		return StepResult.INVALID_ACTION

	return _move_to(page.next_step_id)


func choose(choice_id: StringName) -> StepResult:
	if status != Status.ACTIVE:
		return StepResult.INVALID_STATE

	var page := get_current_page()
	if page == null:
		return StepResult.INVALID_TRANSITION
	if page.choices.is_empty():
		return StepResult.INVALID_ACTION

	for choice: EventChoiceDefinition in page.choices:
		if choice != null and choice.id == choice_id:
			return _move_to(choice.next_step_id)

	return StepResult.INVALID_CHOICE


func complete_action(outcome: StringName) -> StepResult:
	if status != Status.ACTIVE:
		return StepResult.INVALID_STATE

	var action_step := get_current_action_step()
	if action_step == null:
		return StepResult.INVALID_ACTION
	if not action_step.outcome_routes.has(outcome):
		return StepResult.INVALID_OUTCOME

	return _move_to(action_step.outcome_routes[outcome])


func continue_action(next_step_id: StringName) -> StepResult:
	if status != Status.ACTIVE:
		return StepResult.INVALID_STATE

	var action_step := get_current_action_step()
	if action_step == null or action_step.advance_after_seconds < 0.0:
		return StepResult.INVALID_ACTION
	if action_step.continue_to_step_id != next_step_id \
	or event_definition.get_page(next_step_id) == null:
		return StepResult.INVALID_TRANSITION

	return _move_to(next_step_id)


func _move_to(next_step_id: StringName) -> StepResult:
	if next_step_id.is_empty():
		status = Status.COMPLETED
		return StepResult.COMPLETED
	if not event_definition.has_step(next_step_id):
		return StepResult.INVALID_TRANSITION

	current_step_id = next_step_id
	visited_step_ids.append(current_step_id)
	return StepResult.ADVANCED

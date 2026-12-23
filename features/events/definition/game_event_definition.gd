class_name GameEventDefinition
extends Resource

## Declarative flow for one event. Steps can be dialogue pages or actor actions.

## Unique identifier used to identify this event.
@export var id : StringName

## ID of the first page or action step to run.
@export var start_step_id : StringName

## Objects the event spawner creates and registers before starting the event.
@export var initial_spawns: Array[EventSpawnDefinition] = []

## Actor actions available to this event. Step IDs must be unique across all steps.
@export var action_steps: Array[EventActionStepDefinition] = []

## Dialogue pages available to this event. Page IDs must be unique across all steps.
@export var pages : Array[EventPageDefinition]






func get_page(page_id: StringName) -> EventPageDefinition:
	for page: EventPageDefinition in pages:
		if page != null and page.id == page_id:
			return page
	return null


func get_action_step(step_id: StringName) -> EventActionStepDefinition:
	for step: EventActionStepDefinition in action_steps:
		if step != null and step.id == step_id:
			return step
	return null


func has_step(step_id: StringName) -> bool:
	return get_page(step_id) != null or get_action_step(step_id) != null


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	var step_ids: Dictionary = {}

	if str(id).is_empty():
		errors.append("Event definition has no ID.")
	if pages.is_empty() and action_steps.is_empty():
		errors.append("Event '%s' has no steps." % id)

	for page: EventPageDefinition in pages:
		if page == null:
			errors.append("Event '%s' contains a null page." % id)
			continue
		if str(page.id).is_empty():
			errors.append("Event '%s' contains a page with no ID." % id)
		elif step_ids.has(page.id):
			errors.append("Event '%s' contains duplicate step ID '%s'." % [id, page.id])
		else:
			step_ids[page.id] = true
		if str(page.text_key).is_empty():
			errors.append("Page '%s' has no text key." % page.id)
		if page.auto_advance and not page.choices.is_empty():
			errors.append("Page '%s' cannot auto-advance while it has choices." % page.id)
		if not page.wait_for_action_id.is_empty():
			var wait_action := get_action_step(page.wait_for_action_id)
			if wait_action == null:
				errors.append(
					"Page '%s' waits for missing action step '%s'."
					% [page.id, page.wait_for_action_id]
				)
			elif wait_action.advance_after_seconds < 0.0:
				errors.append(
					"Page '%s' can only wait for an action configured to continue in the background."
					% page.id
				)

	for action_step: EventActionStepDefinition in action_steps:
		if action_step == null:
			errors.append("Event '%s' contains a null action step." % id)
			continue
		if str(action_step.id).is_empty():
			errors.append("Event '%s' contains an action step with no ID." % id)
		elif step_ids.has(action_step.id):
			errors.append("Event '%s' contains duplicate step ID '%s'." % [id, action_step.id])
		else:
			step_ids[action_step.id] = true
		if action_step.actor_id.is_empty():
			errors.append("Action step '%s' has no actor ID." % action_step.id)
		if action_step.action_id.is_empty():
			errors.append("Action step '%s' has no action ID." % action_step.id)
		if action_step.advance_after_seconds < -1.0 \
		or (action_step.advance_after_seconds < 0.0 and action_step.advance_after_seconds != -1.0):
			errors.append(
				"Action step '%s' advance_after_seconds must be -1 (disabled) or non-negative."
				% action_step.id
			)
		if action_step.advance_after_seconds >= 0.0:
			if action_step.continue_to_step_id.is_empty():
				errors.append(
					"Background action step '%s' has no continuation page."
					% action_step.id
				)
			elif get_page(action_step.continue_to_step_id) == null:
				errors.append(
					"Background action step '%s' must continue to an existing dialogue page."
					% action_step.id
				)
		else:
			if not action_step.continue_to_step_id.is_empty():
				errors.append(
					"Action step '%s' cannot define a continuation page unless advance_after_seconds is enabled."
					% action_step.id
				)
			if action_step.outcome_routes.is_empty():
				errors.append("Action step '%s' has no outcome routes." % action_step.id)

	var spawn_instance_ids: Dictionary = {}
	for spawn: EventSpawnDefinition in initial_spawns:
		if spawn == null:
			errors.append("Event '%s' contains a null initial spawn." % id)
			continue
		if spawn.instance_id.is_empty():
			errors.append("Event '%s' contains an initial spawn with no instance ID." % id)
		elif spawn_instance_ids.has(spawn.instance_id):
			errors.append(
				"Event '%s' contains duplicate initial spawn instance ID '%s'."
				% [id, spawn.instance_id]
			)
		else:
			spawn_instance_ids[spawn.instance_id] = true
		if spawn.spawnable == null:
			errors.append("Initial spawn '%s' has no spawnable definition." % spawn.instance_id)
			continue
		for spawnable_error: String in spawn.spawnable.validate():
			errors.append("Initial spawn '%s': %s" % [spawn.instance_id, spawnable_error])

	if not step_ids.has(start_step_id):
		errors.append("Event '%s' start step '%s' does not exist." % [id, start_step_id])

	for page: EventPageDefinition in pages:
		if page == null:
			continue
		if not page.next_step_id.is_empty():
			if not page.choices.is_empty():
				errors.append("Page '%s' cannot have both choices and an automatic next step." % page.id)
			elif not has_step(page.next_step_id):
				errors.append("Page '%s' points to missing step '%s'." % [page.id, page.next_step_id])

		var choice_ids: Dictionary = {}
		for choice: EventChoiceDefinition in page.choices:
			if choice == null:
				errors.append("Page '%s' contains a null choice." % page.id)
				continue
			if str(choice.id).is_empty():
				errors.append("Page '%s' contains a choice with no ID." % page.id)
			elif choice_ids.has(choice.id):
				errors.append("Page '%s' contains duplicate choice ID '%s'." % [page.id, choice.id])
			else:
				choice_ids[choice.id] = true
			if str(choice.text_key).is_empty():
				errors.append("Choice '%s' has no text key." % choice.id)
			if not choice.next_step_id.is_empty() and not has_step(choice.next_step_id):
				errors.append("Choice '%s' points to missing step '%s'." % [choice.id, choice.next_step_id])

	for action_step: EventActionStepDefinition in action_steps:
		if action_step == null:
			continue
		if action_step.advance_after_seconds >= 0.0:
			continue
		for outcome: StringName in action_step.outcome_routes:
			if outcome.is_empty():
				errors.append("Action step '%s' has an empty outcome ID." % action_step.id)
			var next_step_id: StringName = action_step.outcome_routes[outcome]
			if not next_step_id.is_empty() and not has_step(next_step_id):
				errors.append(
					"Action step '%s' outcome '%s' points to missing step '%s'."
					% [action_step.id, outcome, next_step_id]
				)

	return errors

class_name EventActionActor
extends Node

signal action_started(action_id: StringName)
signal action_completed(action_id: StringName, outcome: StringName, result: Dictionary)
signal action_failed(action_id: StringName, reason: String)


func start_action(_action_id: StringName, _parameters: Dictionary) -> bool:
	push_error("%s does not implement start_action()." % get_class())
	return false

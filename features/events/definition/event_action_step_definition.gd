class_name EventActionStepDefinition
extends Resource

## Command sent to a scene actor. The actor reports an outcome that selects the next step.

## Unique step ID referenced by the event start, pages, choices, or other action outcomes.
@export var id: StringName

## ID resolved through EventSceneBindings to find the actor node.
@export var actor_id: StringName

## Action name supported by the resolved actor.
@export var action_id: StringName

## Actor-specific input values for this action.
@export var parameters: Dictionary = {}

## When non-negative, the action continues in the background and the event moves to continue_to_step_id after this delay.
@export var advance_after_seconds: float = -1.0

## Dialogue page shown after advance_after_seconds while this action continues.
@export var continue_to_step_id: StringName

## Maps synchronous action outcomes to the next page or action step. Background actions use continue_to_step_id instead.
@export var outcome_routes: Dictionary[StringName, StringName] = {}

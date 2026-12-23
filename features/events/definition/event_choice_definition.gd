class_name EventChoiceDefinition
extends Resource

## Player-selectable branch on a dialogue page.

## Unique choice ID within its page.
@export var id : StringName

## Translation key for the choice label.
@export var text_key : StringName

## ID of the next page or action step. Leave empty to finish the event.
@export var next_step_id : StringName

class_name EventPageDefinition
extends Resource

## Dialogue step displayed by the event. It can branch through choices or continue to one next step.

## Unique step ID referenced by the event start, choices, and action outcomes.
@export var id : StringName

## Translation key for the dialogue text.
@export var text_key: StringName

## Choices shown after the dialogue is written. Each choice can lead to any event step.
@export var choices: Array[EventChoiceDefinition] = []

## Next step when there are no choices. Leave empty to finish the event.
@export var next_step_id: StringName

## Optional background action that must finish before this page can advance.
@export var wait_for_action_id: StringName

## Immediately advances to the next step after presenting this page, without waiting for player input or text typing to finish.
@export var auto_advance := false

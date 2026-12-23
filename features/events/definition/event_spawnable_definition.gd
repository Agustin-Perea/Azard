class_name EventSpawnableDefinition
extends Resource

## Reusable definition of a scene that an event spawner can instantiate.

## Stable identifier for this spawnable type. It is not the binding ID of a spawned instance.
@export var id: StringName

## Scene instantiated for each spawn. Its root must be Node3D to apply the configured transform.
@export var scene: PackedScene


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id.is_empty():
		errors.append("Spawnable definition has no ID.")
	if scene == null:
		errors.append("Spawnable definition '%s' has no PackedScene." % id)
	return errors

class_name EventSpawnDefinition
extends Resource

## One instance to create before the event starts.

## ID assigned to this live instance in EventSceneBindings. Event actions use this ID as actor_id.
@export var instance_id: StringName

## Reusable scene definition to instantiate.
@export var spawnable: EventSpawnableDefinition

## Transform relative to the spawner's configured parent.
@export var transform: Transform3D = Transform3D.IDENTITY

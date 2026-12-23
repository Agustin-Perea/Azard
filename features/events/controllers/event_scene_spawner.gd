class_name EventSceneSpawner
extends EventActionActor

const SPAWN_ACTION: StringName = &"spawn"
const SPAWNED_OUTCOME: StringName = &"spawned"
const SPAWN_DEFINITION_PARAMETER: String = "spawn_definition"

@export var spawn_parent: Node3D
@export var scene_bindings: EventSceneBindings

var _spawned_instances: Dictionary[StringName, Node3D] = {}
var _has_spawned_initial_objects := false


func start_action(action_id: StringName, parameters: Dictionary) -> bool:
	if action_id != SPAWN_ACTION:
		return false

	var spawn_value: Variant = parameters.get(SPAWN_DEFINITION_PARAMETER)
	if not spawn_value is EventSpawnDefinition:
		push_error(
			"Event spawner action '%s' requires an EventSpawnDefinition in parameter '%s'."
			% [action_id, SPAWN_DEFINITION_PARAMETER]
		)
		return false

	var spawn: EventSpawnDefinition = spawn_value
	if not _spawn_instance(spawn):
		return false

	action_started.emit(action_id)
	action_completed.emit(action_id, SPAWNED_OUTCOME, {
		"instance_id": spawn.instance_id
	})
	return true


func spawn_initial(spawns: Array[EventSpawnDefinition]) -> bool:
	if _has_spawned_initial_objects:
		push_error("Initial event objects have already been spawned.")
		return false
	if spawn_parent == null or scene_bindings == null:
		push_error("EventSceneSpawner requires a spawn parent and EventSceneBindings.")
		return false

	var spawned_ids: Array[StringName] = []
	for spawn: EventSpawnDefinition in spawns:
		if not _spawn_instance(spawn):
			_rollback_spawns(spawned_ids)
			return false
		spawned_ids.append(spawn.instance_id)

	_has_spawned_initial_objects = true
	return true


func _spawn_instance(spawn: EventSpawnDefinition) -> bool:
	if spawn_parent == null or scene_bindings == null:
		push_error("EventSceneSpawner requires a spawn parent and EventSceneBindings.")
		return false
	if spawn == null:
		push_error("Cannot spawn a null EventSpawnDefinition.")
		return false
	if spawn.instance_id.is_empty():
		push_error("Cannot spawn an event object without an instance ID.")
		return false
	if _spawned_instances.has(spawn.instance_id):
		push_error("Event spawn instance ID '%s' is already active." % spawn.instance_id)
		return false
	if spawn.spawnable == null:
		push_error("Event spawn '%s' has no valid spawnable scene." % spawn.instance_id)
		return false
	var validation_errors := spawn.spawnable.validate()
	if not validation_errors.is_empty():
		push_error(
			"Invalid spawnable for event instance '%s':\n%s"
			% [spawn.instance_id, "\n".join(validation_errors)]
		)
		return false

	var instance := spawn.spawnable.scene.instantiate()
	if instance == null:
		push_error("PackedScene for spawnable '%s' failed to instantiate." % spawn.spawnable.id)
		return false
	if not instance is Node3D:
		instance.free()
		push_error(
			"Spawnable '%s' must have a Node3D root to apply its transform."
			% spawn.spawnable.id
		)
		return false

	var spatial_instance := instance as Node3D
	spatial_instance.transform = spawn.transform
	if not scene_bindings.register_object(spawn.instance_id, spatial_instance):
		spatial_instance.free()
		return false

	spawn_parent.add_child(spatial_instance)
	_spawned_instances[spawn.instance_id] = spatial_instance
	return true


func _rollback_spawns(spawned_ids: Array[StringName]) -> void:
	for instance_id: StringName in spawned_ids:
		var instance: Node3D = _spawned_instances.get(instance_id)
		if instance == null:
			continue
		scene_bindings.unregister_object(instance_id, instance)
		_spawned_instances.erase(instance_id)
		instance.queue_free()


func _exit_tree() -> void:
	for instance_id: StringName in _spawned_instances:
		var instance: Node3D = _spawned_instances[instance_id]
		if is_instance_valid(instance):
			scene_bindings.unregister_object(instance_id, instance)
			instance.queue_free()
	_spawned_instances.clear()

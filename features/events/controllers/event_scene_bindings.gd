class_name EventSceneBindings
extends Node

@export var bindings: Dictionary[StringName, NodePath] = {}

var _registered_objects: Dictionary[StringName, Node] = {}
var _warned_missing_ids: Dictionary[StringName, bool] = {}


func resolve(object_id: StringName) -> Node:
	if object_id.is_empty():
		push_warning("Cannot resolve an event scene object with an empty ID.")
		return null

	if _registered_objects.has(object_id):
		var registered_object: Node = _registered_objects[object_id]
		if is_instance_valid(registered_object) and not registered_object.is_queued_for_deletion():
			return registered_object
		_registered_objects.erase(object_id)

	if not bindings.has(object_id):
		_warn_missing(object_id, "has no binding")
		return null

	var node_path: NodePath = bindings[object_id]
	if node_path.is_empty():
		_warn_missing(object_id, "has an empty NodePath")
		return null

	var resolved_object := get_node_or_null(node_path)
	if resolved_object == null:
		_warn_missing(object_id, "points to missing node '%s'" % node_path)
		return null

	return resolved_object


func register_object(object_id: StringName, object: Node) -> bool:
	if object_id.is_empty():
		push_warning("Cannot register an event scene object with an empty ID.")
		return false
	if object == null or not is_instance_valid(object):
		push_warning("Cannot register an invalid object for event scene ID '%s'." % object_id)
		return false
	if bindings.has(object_id):
		push_warning("Event scene ID '%s' already has a static binding." % object_id)
		return false
	if _registered_objects.has(object_id):
		push_warning("Event scene ID '%s' is already registered." % object_id)
		return false

	_registered_objects[object_id] = object
	_warned_missing_ids.erase(object_id)
	return true


func unregister_object(object_id: StringName, object: Node) -> bool:
	if not _registered_objects.has(object_id):
		return false
	if _registered_objects[object_id] != object:
		push_warning("Cannot unregister event scene ID '%s' using a different object." % object_id)
		return false

	_registered_objects.erase(object_id)
	return true


func _warn_missing(object_id: StringName, reason: String) -> void:
	if _warned_missing_ids.has(object_id):
		return
	_warned_missing_ids[object_id] = true
	push_warning("Event scene binding '%s' %s." % [object_id, reason])

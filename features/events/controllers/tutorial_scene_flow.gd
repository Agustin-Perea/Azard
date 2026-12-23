extends Node3D

@onready var event_controller: GameEventController = $EventSceneController
@onready var event_spawner: EventSceneSpawner = $EventSceneSpawner
@onready var scene_bindings: EventSceneBindings = $EventSceneBindings

#quitar la ui, iniciar el eventscene
func _ready() -> void:
	UiEventBus.selection_button_visible.emit(false)
	UiEventBus.book_button_visible.emit(false)
	#no deberia ser la manera de ocultar el hud
	if has_node("/root/UiHud"):
		UiHud.visible = false
	
	event_controller.event_finished.connect(_on_event_finished)
	var event_definition := event_controller.event_definition
	if event_definition == null:
		event_controller.fail_event("Event scene has no event definition.")
		return
	var validation_errors := event_definition.validate()
	if not validation_errors.is_empty():
		var validation_message := (
			"Invalid event '%s':\n%s"
			% [event_definition.id, "\n".join(validation_errors)]
		)
		push_error(validation_message)
		event_controller.fail_event(validation_message)
		return
	if not event_spawner.spawn_initial(event_definition.initial_spawns):
		event_controller.fail_event("Failed to spawn initial objects for event '%s'." % event_definition.id)
		return
	event_controller.start_event(event_definition.id)

#realmente no hace nada todavia
func _on_event_finished(_event_id: StringName) -> void:
	print("evento telminado jeje, ahora al inicio wey")
	pass

extends Node3D

@onready var event_controller: GameEventController = $EventSceneController
@onready var event_spawner: EventSceneSpawner = $EventSceneSpawner
@onready var scene_bindings: EventSceneBindings = $EventSceneBindings


func _ready() -> void:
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

#esto esta acoplado al reward, en realidad el player deberia estar siempre en los eventos
func _on_event_finished(_event_id: StringName) -> void:
	var reward_actor := scene_bindings.resolve(&"reward_chest")
	if not reward_actor is NewRewardSceneController:
		push_error("Event scene cannot resolve the reward actor to return to the map.")
		return
	var book_camera := (reward_actor as NewRewardSceneController).get_map_camera()
	if book_camera == null:
		push_error("Reward actor has no map camera.")
		return

	UiEventBus.change_book_page.emit(Constants.BOOK_PAGE.MAP)
	UiEventBus.changeCamera.emit(book_camera, 0.5)

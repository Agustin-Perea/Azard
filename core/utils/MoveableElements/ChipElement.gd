extends MoveableElement
class_name ChipElement
@export var data: ChipModel
##para obtener modelo de TableState
@export var chip_id: int
signal chip_moved(chip : ChipElement)
var audio_stream : AudioStreamPlayer

## Ajustá el path/tipo si tu nodo o clase tienen otro nombre
@onready var quantity_label: Label3D = $QuantityLabel3D

## Índice del campo de mesa donde está esta ficha ahora. -1 si no está en la mesa.
var current_field_index: int = -1
## Campo del que se sacó la ficha, para reinsertarla si el drag se cancela/vuelve al origen
var last_left_field_index: int = -1
## Campo al que hay que entrar cuando termine la animación de llegada (drop pendiente)
var _pending_enter_field_index: int = -1

## Registro global: índice de campo -> array de fichas apostadas ahí (la [0] es la "de abajo")
static var field_stacks: Dictionary = {}

func _ready() -> void:
	super()
	pressed.connect(_on_chip_pressed)
	if GameState:
		if GameState.bet_field_models.is_empty():
			GameState.initialized.connect(_on_table_ready)
		else:
			_on_table_ready()

func _on_table_ready()-> void:
	data = GameState.get_chip(chip_id)
func assignChipId(chipId: int) -> void:
	chip_id = chipId
	data = GameState.get_chip(chip_id)

## Al agarrar la ficha (mouse down) -> sale del stack visual y se hace visible
func _on_chip_pressed() -> void:
	_leave_current_field_stack()

func _enter_field_stack(index: int) -> void:
	if not field_stacks.has(index):
		field_stacks[index] = []
	var stack: Array = field_stacks[index]
	if not stack.has(self):
		stack.push_back(self)
	current_field_index = index
	_refresh_stack_visuals(index)

func _leave_current_field_stack() -> void:
	visible = true
	quantity_label.visible = false
	if current_field_index == -1:
		return
	var left_index := current_field_index
	var stack: Array = field_stacks.get(left_index, [])
	stack.erase(self)
	if stack.is_empty():
		field_stacks.erase(left_index)
	last_left_field_index = left_index
	current_field_index = -1
	_refresh_stack_visuals(left_index)

func _refresh_stack_visuals(index: int) -> void:
	if not ChipElement.field_stacks.has(index):
		return
	var stack: Array = ChipElement.field_stacks[index]

	# limpieza defensiva
	for i in range(stack.size() - 1, -1, -1):
		if not is_instance_valid(stack[i]):
			stack.remove_at(i)

	if stack.is_empty():
		ChipElement.field_stacks.erase(index)
		return

	for i in range(stack.size()):
		var chip := stack[i] as ChipElement
		chip.visible = (i == 0)

	if stack.size() > 1:
		var bottom := stack[0] as ChipElement
		bottom.quantity_label.text = "x%d" % stack.size()
		bottom.quantity_label.visible = true
	else:
		(stack[0] as ChipElement).quantity_label.visible = false

func _wait_drop_then(index: int) -> void:
	_pending_enter_field_index = index
	if DragService.drop_completed.is_connected(_on_drop_completed):
		DragService.drop_completed.disconnect(_on_drop_completed)
	DragService.drop_completed.connect(_on_drop_completed, CONNECT_ONE_SHOT)

func _on_drop_completed(node: MoveableElement) -> void:
	if node != self:
		return
	if _pending_enter_field_index != -1:
		var idx := _pending_enter_field_index
		_pending_enter_field_index = -1
		last_left_field_index = -1
		_enter_field_stack(idx)

#ovverides de Moveable
func stop_drag()->void:
	_on_change_collision_detection(false)
	var container2 := DragService._get_field_under_mouse()

	if container2 and container2.get("collider").is_in_group("chip_container"):
		DragService.deassign_dragged()
		var chip_container = container2.get("collider").get_parent_node_3d() as ChipContainer
		chip_container.add_chip_to_container(self)
		chip_container.reorder_chips()
		GameState.remove_bet(self.chip_id)
		data.field_index = -1        # <- limpiar índice al volver al container
		last_left_field_index = -1
		return

	elif !container2.is_empty() and container2.get("collider").is_in_group("table_container"):
		var static_body_table = container2.get("collider") as StaticBodyTable_
		var index : int = static_body_table.get_field_index_at(container2.get("position"))
		data.last_position = static_body_table.get_field_center(index)
		data.field_index = index      # <- guardar índice al apostar
		chip_moved.emit(self)
		GameState.place_bet(index, chip_id)
		DragService._snap_to_position(data.last_position)
		audio_stream.stream = preload("res://resources/sounds/817554__silverdubloons__chip02.wav")
		audio_stream.play()
		_wait_drop_then(index)
	else:
		DragService._return_to_origin()
		if last_left_field_index != -1:
			_wait_drop_then(last_left_field_index)

func _on_input_event(camera: Node, event: InputEvent, event_position: Vector3, normal: Vector3, shape_idx: int) -> void:
	if not global_input_enabled:
		return
	if event is InputEventMouseButton and event.pressed:
		pressed.emit()
		on_press()
		_on_change_collision_detection(true)
	if event is InputEventMouseButton and event.is_released():
		released.emit()

func _on_mouse_entered():
	if not global_input_enabled:
		return
	entered.emit()
func _on_mouse_exited():
	if not global_input_enabled:
		return
	exited.emit()

extends Node3D
class_name ChipContainer
@export var chip_scene: PackedScene
@onready var chip_origin: StaticBody3D = $ChipsOrigin
@export var offset_z: float = 0.2
@export var chip_scale: float = 1
var chip_elements_in_container : Array[ChipElement]
@onready var audio_stream : AudioStreamPlayer = $"../../AudioStreamPlayer"

func _ready() -> void:
	ChipElement.field_stacks.clear()
	spawn_chips(GameState.chips)

func spawn_chips(chips: Array[ChipModel]):
	var chips_to_stack: Array[ChipElement] = []

	for i in range(chips.size()):
		var new_chip = chip_scene.instantiate() as ChipElement
		new_chip.assignChipId(i)
		chip_origin.add_child(new_chip)

		if new_chip.data.last_position == Vector3.ZERO:
			add_chip_to_container(new_chip)
		else:
			new_chip.global_position = new_chip.data.last_position
			new_chip.global_position.y += 200
			chips_to_stack.push_back(new_chip)

		new_chip.audio_stream = audio_stream
		new_chip.scale = Vector3.ONE * chip_scale

	# call_deferred garantiza que todos los _ready() de los chips terminaron
	if not chips_to_stack.is_empty():
		call_deferred("_rebuild_stacks", chips_to_stack)

func _rebuild_stacks(chips: Array) -> void:
	# Pasada 1: construir todos los stacks con el índice guardado en data
	for chip in chips:
		var c := chip as ChipElement
		if not is_instance_valid(c):
			continue
		var index := c.data.field_index
		if index == -1:
			push_warning("chip_id=%d sin field_index guardado" % c.chip_id)
			continue
		if not ChipElement.field_stacks.has(index):
			ChipElement.field_stacks[index] = []
		var stack: Array = ChipElement.field_stacks[index]
		if not stack.has(c):
			stack.push_back(c)
		c.current_field_index = index

	# Pasada 2: refrescar visuals una vez con todos los stacks completos
	for index in ChipElement.field_stacks.keys():
		var stack: Array = ChipElement.field_stacks[index]
		if not stack.is_empty() and is_instance_valid(stack[0]):
			(stack[0] as ChipElement)._refresh_stack_visuals(index)

func reorder_chips() -> void:
	for i in range(chip_elements_in_container.size()):
		chip_elements_in_container[i].position = Vector3(0, 0, (i+1) * offset_z)

func add_chip_to_container(new_chip : ChipElement) -> void:
	if !chip_elements_in_container.has(new_chip):
		chip_elements_in_container.push_back(new_chip)
		new_chip.data.last_position = Vector3.ZERO
		new_chip.chip_moved.connect(chip_moved)
		new_chip.position = Vector3(0, 0, chip_elements_in_container.size() * offset_z)

func chip_moved(chip : ChipElement) -> void:
	chip.chip_moved.disconnect(chip_moved)
	chip_elements_in_container.erase(chip)
	reorder_chips()

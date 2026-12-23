extends StaticBody3D
class_name BetGroupItemElement

@export var bet_group_item_data: BetGroupItemDefinition

# Variables ajustables para el movimiento del sprite
@export_group("Float Animation")
@export var float_speed : float = 1.0      # Velocidad de la animación
@export var float_amplitude : Vector2 = Vector2(0.01, 0.01) # Amplitud (X = horizontal, Y = vertical)

@onready var sprite3d : Sprite3D = $Sprite3D #obj

@onready var description_canvas : BetGroupItemChart = $"../BetGroupItemDescritpion"
@onready var price_label : Label3D = $PriceLabel

@onready var self_collision : CollisionShape3D = $CollisionShape3D

var price : int = 4

# Variables para controlar la animación
var _sprite_initial_pos : Vector3
var _time_passed : float = 0.0

func _ready() -> void:
	# Guardamos la posición local inicial del sprite
	if sprite3d:
		_sprite_initial_pos = sprite3d.position
	
	# Desfasamos el tiempo inicial con un valor aleatorio para que si hay varios ítems,
	# no se muevan de forma calcada u idéntica
	_time_passed = randf() * 100.0
	
	activate()

func _process(delta: float) -> void:
	if not visible:
		return

	_time_passed += delta * float_speed
	
	# Calculamos el desplazamiento usando sin() para Y y cos() para X
	var offset_x : float = cos(_time_passed * 0.8) * float_amplitude.x
	var offset_y : float = sin(_time_passed) * float_amplitude.y
	
	# Aplicamos el movimiento sobre la posición base del Sprite3D
	sprite3d.position = _sprite_initial_pos + Vector3(offset_x, offset_y, 0.0)

func assign_bet_group_item(new_bet_group_item_data: BetGroupItemDefinition) -> void:
	bet_group_item_data = new_bet_group_item_data
	price_label.text = str(bet_group_item_data.base_price)
	activate()

func on_press() -> void:
	description_canvas.change_passive_item_data(self)

@warning_ignore("unused_parameter")
func on_enter() -> void:
	pass

@warning_ignore("unused_parameter")
func _on_button_buy_pressed() -> void:
	if GameState.economy_component.can_afford(bet_group_item_data.base_price):
		GameState.economy_component.spend_run_gold(bet_group_item_data.base_price)
		GameState.add_bet_group_level_up(bet_group_item_data.group_upgrade)

	deactivate()

func activate() -> void:
	self.visible = true
	self_collision.disabled = false
	if bet_group_item_data:
		sprite3d.texture = bet_group_item_data.image_texture

func deactivate() -> void:
	self.visible = false
	self_collision.disabled = true

func _on_input_event(camera: Node, event: InputEvent, event_position: Vector3, normal: Vector3, shape_idx: int) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				on_press()

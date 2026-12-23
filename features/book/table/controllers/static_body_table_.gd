extends StaticBody3D
class_name StaticBodyTable_

@export var columns = 3
@export var rows = 12
@export var first_index = 0

@onready var table_fields : TableFields = $"../Bet_Fields"
@onready var bet_field_chart_position : Node3D = get_node_or_null("../bet_field_chart_position")
@onready var bet_field_chart : BetFieldChart = get_node_or_null("../../../Temp/Bet_Field_chart")

var input_enabled = true
var current_index : int = -1  # única fuente de verdad: qué celda de ESTA zona está resaltada

func _ready() -> void:
	UiEventBus.change_collision_detection.connect(_on_change_collision_detection)
	# El picking físico de Godot ya no se usa: el Controller hace su propio raycast.
	input_ray_pickable = false

# --- Consultas geométricas (sin estado) ---

func get_field_index_at(global_pos: Vector3) -> int:
	var col_node = $CollisionShape3D
	var shape = col_node.shape as BoxShape3D
	if not shape: return -1

	var size = shape.size
	var centro_local = col_node.transform.origin
	var click_local = to_local(global_pos)

	var x_norm = clamp((click_local.x - centro_local.x + size.x / 2.0) / size.x, 0.0, 0.99)
	var z_norm = clamp((click_local.z - centro_local.z + size.z / 2.0) / size.z, 0.0, 0.99)

	var col = int(x_norm * columns)
	var row = int(z_norm * rows)
	return first_index + (row * columns) + col

func get_field_center(index: int) -> Vector3:
	var col_node = $CollisionShape3D
	var shape = col_node.shape as BoxShape3D
	var local_index = index - first_index
	if not shape or local_index < 0 or local_index >= (columns * rows):
		return Vector3.ZERO

	var size = shape.size
	var centro_local_caja = col_node.transform.origin
	var fila = int(local_index / columns)
	var col = local_index % columns
	var ancho_celda = size.x / float(columns)
	var largo_celda = size.z / float(rows)

	var punto_local = Vector3(
		(-size.x / 2.0) + (col * ancho_celda) + (ancho_celda / 2.0) + centro_local_caja.x,
		centro_local_caja.y + .02,
		(-size.z / 2.0) + (fila * largo_celda) + (largo_celda / 2.0) + centro_local_caja.z
	)
	return to_global(punto_local)

# --- API que usa el Controller mientras esta zona es la activa ---

func update_hover(global_pos: Vector3) -> void:
	if not input_enabled: return
	var idx = get_field_index_at(global_pos)
	if idx == -1 or idx == current_index:
		return
	_limpiar_highlight()
	_activate_highlight(idx, true)

# --- Únicos puntos de escritura del estado visual ---

func _activate_highlight(index: int, show_chart: bool = false) -> void:
	current_index = index
	table_fields.highlight_equals_field(index)

	if show_chart and bet_field_chart:
		bet_field_chart_position.global_position = get_field_center(index)
		bet_field_chart.change_bet_group_data(GameState.bet_field_models[index].ConditionType)
		
func _limpiar_highlight() -> void:
	if current_index != -1:
		table_fields.reset_equals_field(current_index)
	current_index = -1

func _limpiar_todo() -> void:
	_limpiar_highlight()
	if bet_field_chart:
		bet_field_chart.deactivate()

func call_mult_anim(index: int) -> void:
	var pos := get_field_center(index)
	BookEventBus.popuptext.emit(pos, "+" + str(int(GameState.bet_field_models[index].get_multiplier())))

func _on_change_collision_detection(value: bool) -> void:
	$CollisionShape3D.disabled = value
	input_enabled = !value

func update_field(index : int) -> void:
	table_fields.update_field_visual(index)

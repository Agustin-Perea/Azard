extends Node3D
class_name TableFieldsController

@onready var table_fields  : StaticBodyTable_ = get_node_or_null("SBTable")
@onready var zero_field    : StaticBodyTable_ = get_node_or_null("SBTZero")
@onready var column_fields : StaticBodyTable_ = get_node_or_null("SBTC")
@onready var row_fields    : StaticBodyTable_ = get_node_or_null("SBTR")
@onready var parity_fields : StaticBodyTable_ = get_node_or_null("SBTP")

var all_zones : Array[StaticBodyTable_] = []
var current_zone : StaticBodyTable_ = null

func _ready() -> void:
	all_zones = [table_fields, zero_field, column_fields, row_fields, parity_fields]

func _input(event: InputEvent) -> void:
	#var is_release : bool = event is InputEventMouseButton \
		#and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	#if is_release:
		#_leave_table()
		#return

	var is_motion := event is InputEventMouseMotion
	var is_press : bool = event is InputEventMouseButton and event.pressed
	if not (is_motion or is_press):
		return

	var hit = DragService._get_any_container_under_mouse()
	var table : StaticBodyTable_ = (hit.get("collider") as StaticBodyTable_) if hit else null

	if table == null:
		_leave_table()
		return

	if current_zone == null:
		# Entramos a la mesa desde afuera: única vez que prendemos el chart
		if table.bet_field_chart:
			table.bet_field_chart.activate()
	elif table != current_zone:
		# Cruce entre zonas SIN salir de la mesa: soltamos solo el highlight
		# viejo, el chart queda prendido (la zona nueva lo reusa)
		current_zone._limpiar_highlight()

	current_zone = table
	current_zone.update_hover(hit.get("position"))

func _leave_table() -> void:
	if current_zone:
		current_zone._limpiar_todo()
		current_zone = null

func _clear_active_zone() -> void:
	if current_zone:
		current_zone._limpiar_todo()
		current_zone = null

# --- Resolución por índice global, sin pasar por mouse ---

func _zone_for_index(index: int) -> StaticBodyTable_:
	if index >= column_fields.first_index: return column_fields
	elif index >= row_fields.first_index:  return row_fields
	elif index >= parity_fields.first_index: return parity_fields
	elif index >= table_fields.first_index:  return table_fields
	elif index == zero_field.first_index:    return zero_field
	return null

func call_mult_anim(index: int) -> void:
	var zone := _zone_for_index(index)
	if zone: zone.call_mult_anim(index)

func activate_highlight_field(index: int) -> void:
	var zone := _zone_for_index(index)
	if zone: zone._activate_highlight(index)

func deactivate_highlight_field() -> void:
	for zone in all_zones:
		zone._limpiar_highlight()

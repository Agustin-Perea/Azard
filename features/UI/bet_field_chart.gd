extends Control
class_name BetFieldChart

#data 
#target to follow
@export var bet_condition_type : Constants.BET_FIELD_CONDITION = Constants.BET_FIELD_CONDITION.STRAIGHT_UP
@export var bet_condition: BetCondition

#name
@onready var panel_description : PanelContainer = $Panel
@onready var buy_button : Button = get_node_or_null("Button")
@onready var name_and_level : Label = $Panel/VBoxContainer/Name
@onready var bet_multiplier : Label = $Panel/VBoxContainer/Desctiption
#@onready var bet_percentage : Label = $Panel/VBoxContainer/Desctiption2

@export var target : Node3D 
@onready var cam = get_viewport().get_camera_3d()

#-649.0
func _ready() -> void:
	DragService.dragged_changed.connect(deactivate)
	#UiEventBus.deactivate_descriptions.connect(deactivate)

# Usamos _process para que se actualice al mismo ritmo que el renderizado de la pantalla
func _process(_delta):
	if target and cam:
		update_position()

func update_position() -> void:
	# Se ejecuta inmediatamente, en el mismo frame que la cámara
	var screen_pos = cam.unproject_position(target.global_position)
	position = screen_pos

func change_bet_group_data(new_bet_condition_type : Constants.BET_FIELD_CONDITION) -> void:
	
	bet_condition_type = new_bet_condition_type
	bet_condition = GameState.bet_field_groups[bet_condition_type]
	
	name_and_level.text = Constants.BET_FIELD_CONDITION_NAMES[bet_condition_type]  + " lvl " + str(bet_condition.level)
	bet_multiplier.text = "+" +  str(roundi(bet_condition.get_multiplier()))
	#target = passive_item_shop_element
	#if target:
		#var screen_pos = cam.unproject_position(target.global_position)
		#if screen_pos.x > get_viewport_rect().size.x / 2.0:
			#panel_description.position.x = -649
		#else:
			#panel_description.position.x = 143
	activate()
	
func deactivate() ->void:
	self.visible = false
	bet_condition = null

func activate() ->void:
	self.visible = true

	

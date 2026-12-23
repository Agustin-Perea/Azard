extends Node3D

@onready var ball_spot : BallElement = $Ball_Spot
@onready var ball_spot_2 : BallElement = $Ball_Spot2

@onready var ball_inventory_area : StaticBody3D = $StaticBody3D
@onready var ball_inventory_control : Control = $StaticBody3D/Control

@onready var balls_vbox_container : VBoxContainer = $StaticBody3D/Control/Panel/VBoxContainer/VBoxContainer
@onready var balls_label : Label3D = $StaticBody3D/Label3D
var ball_count : int = 0

var cam : Camera3D = null

const Ball_Rect  = preload("res://features/UI/scenes/ball_rect.tscn")

const AURA_MATERIALS : Array[ShaderMaterial] = [
	preload(Constants.RARITY_MATERIAL_2D_ROUTES[Constants.RARITY.COMMON]),
	preload(Constants.RARITY_MATERIAL_2D_ROUTES[Constants.RARITY.RARE]),
	preload(Constants.RARITY_MATERIAL_2D_ROUTES[Constants.RARITY.EPIC]),
	preload(Constants.RARITY_MATERIAL_2D_ROUTES[Constants.RARITY.LEGENDARY])
]
const BALLS_PER_ROW : int = 2


func _ready() -> void:
	reset_balls()
	recharge_balls() # ya refresca el panel internamente, ver más abajo
	BookEventBus.player_turn.connect(recharge_balls)

	ball_inventory_control.visible = false
	ball_inventory_area.input_event.connect(_on_inventory_area_input_event)
	UiEventBus.deactivate_descriptions.connect(deactivate)
	BookEventBus.spin_started.connect(deactivate)
	DragService.dragged_changed.connect(deactivate)



func _process(_delta: float) -> void:
	if ball_inventory_control.visible:
		update_position()


func update_position() -> void:
	if not cam:
		cam = get_viewport().get_camera_3d()
	if ball_inventory_area and cam:
		var screen_pos = cam.unproject_position(ball_inventory_area.global_position)
		ball_inventory_control.position = screen_pos


func _on_inventory_area_input_event(_camera: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		ball_inventory_control.visible = not ball_inventory_control.visible
		if ball_inventory_control.visible:
			update_position() # posicionarlo ya, sin esperar al próximo _process

func deactivate()->void:
	ball_inventory_control.visible = false

func get_not_used_ball()->BallRuntimeState:
	for ball_raw in GameState.balls_deck.all_balls:
		var ball = ball_raw as BallRuntimeState 
		
		if ball and not ball.used:
			ball.used = true
			return ball
	return null


func recharge_balls()->void:
	if !ball_spot.ball_data:
		ball_spot._assign_data_model(get_not_used_ball())
	if !ball_spot_2.ball_data:
		ball_spot_2._assign_data_model(get_not_used_ball())
	
	ball_spot.drop_active = true
	ball_spot_2.drop_active = true
	
	if !ball_spot.ball_data && !ball_spot_2.ball_data:
		reset_balls()
		ball_spot._assign_data_model(get_not_used_ball())
		ball_spot_2._assign_data_model(get_not_used_ball())
	
	add_balls() # las que se acaban de asignar dejan de ser "activas" -> refrescamos el panel


func _on_spin_started()->void:
	ball_spot.drop_active = false
	ball_spot_2.drop_active = false


func reset_balls()->void:
	GameState.balls_deck.shuffle_balls()

func count_balls()->void:
	ball_count = 0
	for ball_raw in GameState.balls_deck.all_balls:
		var ball := ball_raw as BallRuntimeState
		if ball and not ball.used:
			ball_count += 1
	balls_label.text = str(ball_count)

func add_balls() -> void:
	count_balls()
	for child in balls_vbox_container.get_children():
		child.queue_free()

	# Solo listamos las bolas activas (todavía no usadas)
	var active_balls : Array[BallRuntimeState] = []
	for ball_raw in GameState.balls_deck.all_balls:
		var ball := ball_raw as BallRuntimeState
		if ball and not ball.used:
			active_balls.append(ball)


	if active_balls.is_empty():
		return

	var current_hbox : HBoxContainer = null
	var balls_in_current_row : int = 0

	for i in range(active_balls.size()):
		if balls_in_current_row == 0 or balls_in_current_row >= BALLS_PER_ROW:
			current_hbox = HBoxContainer.new()
			current_hbox.add_theme_constant_override("separation", 12)
			balls_vbox_container.add_child(current_hbox)
			balls_in_current_row = 0

		var ball_data = active_balls[i]
		var ball_definition = ball_data.ball_definition

		var ball_instance = Ball_Rect.instantiate()
		current_hbox.add_child(ball_instance)
		balls_in_current_row += 1

		if not ball_definition:
			continue

		var ball_texture_node : ColorRect = ball_instance.get_node_or_null("ball_texture")
		if ball_texture_node and ball_texture_node.material is ShaderMaterial:
			var unique_ball_material : ShaderMaterial = ball_texture_node.material.duplicate()
			var base_material = ball_definition.ball_material

			if base_material:
				var albedo_color = base_material.get("albedo_color")
				var albedo_texture = base_material.get("albedo_texture")

				if albedo_color != null:
					unique_ball_material.set_shader_parameter("albedo", albedo_color)

				if albedo_texture != null:
					unique_ball_material.set_shader_parameter("usar_textura", true)
					unique_ball_material.set_shader_parameter("textura_esfera", albedo_texture)
				else:
					unique_ball_material.set_shader_parameter("usar_textura", false)
			else:
				unique_ball_material.set_shader_parameter("usar_textura", false)

			ball_texture_node.material = unique_ball_material

		var ball_aura_node : ColorRect = ball_instance
		if ball_aura_node:
			var rarity_value = ball_definition.rarity

			if rarity_value >= 0 and rarity_value < AURA_MATERIALS.size():
				var aura_base_material = AURA_MATERIALS[rarity_value]
				if aura_base_material:
					ball_aura_node.material = aura_base_material.duplicate()

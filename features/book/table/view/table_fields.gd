#@tool
extends MultiMeshInstance3D
class_name TableFields
@export_group("Configuración de Rejilla")

@export var actualizar: bool = false:
	set(val): 
		actualizar = false
		setup_multimesh()

@export var prebake_label_preview: bool = false:
	set(value):
		prebake_label_preview = value
		if value and is_inside_tree() and is_node_ready():
			call_deferred("bake_label_preview")

@export var offset_x: float = 0.222
@export var offset_z: float = 0.135


var table_instances: Array = []

@onready var mesh_groups : Node3D = get_node_or_null("../Table_Groups")

@export_group("Datos de Control")
@export var table_instances_groups: Array = [MeshInstance3D]

var number_labels : Array[Label3D]
@onready var labels : Node3D =  $"../Labels"

@export var group_labels : Array[Label3D]




func _ready() -> void:
	
	#Table_State.table_ready.connect(_on_table_ready)
	
	var children = labels.get_children()
	
	for child in children:
		if child is Label3D:
			number_labels.append(child)
	
	if 	mesh_groups:
		var mesh_children = mesh_groups.get_children()
		
		for child in mesh_children:
			if child is MeshInstance3D:
				table_instances_groups.append(child)

	#ordenar por si acaso
	number_labels.sort_custom(func(a, b): return a.get_index() < b.get_index())
	setup_multimesh()
	_on_table_ready()

	if prebake_label_preview:
		call_deferred("bake_label_preview")


## Crea una vista previa combinada de los Label3D de la mesa. Los labels se
## ocultan al terminar para permitir comparar la malla prebakeada.
func bake_label_preview() -> void:
	print("table_fields: preparando preview con ", number_labels.size(), " labels")

	var preview_parent := labels.get_parent()
	var preview_root := preview_parent.get_node_or_null("PrebakedLabelPreview") as Node3D
	if preview_root == null:
		preview_root = Node3D.new()
		preview_root.name = "PrebakedLabelPreview"
		preview_parent.add_child(preview_root)

	for child in preview_root.get_children():
		child.queue_free()

	var tools: Dictionary = {}
	var transforms: Dictionary = {}

	for label in number_labels:
		var key := _color_key(label.modulate)
		if not tools.has(key):
			tools[key] = SurfaceTool.new()
			transforms[key] = label.modulate

		var text_mesh := TextMesh.new()
		text_mesh.text = label.text
		text_mesh.font = label.font
		text_mesh.font_size = label.font_size
		text_mesh.pixel_size = label.pixel_size
		text_mesh.depth = 0.001
		text_mesh.horizontal_alignment = label.horizontal_alignment
		text_mesh.vertical_alignment = label.vertical_alignment

		var surface_tool := tools[key] as SurfaceTool
		for surface_index in text_mesh.get_surface_count():
			surface_tool.append_from(text_mesh, surface_index, labels.transform * label.transform)

	for key in tools:
		var surface_tool := tools[key] as SurfaceTool
		var combined: ArrayMesh = surface_tool.commit()

		var preview := MeshInstance3D.new()
		preview.name = "Prebaked_" + str(key)
		preview.mesh = combined

		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = transforms[key]
		material.disable_receive_shadows = true
		preview.material_override = material
		preview_root.add_child(preview)

	print("PrebakedLabelPreview: ", tools.size(), " mallas creadas")
	labels.visible = false


func _color_key(color: Color) -> String:
	var r := snappedi(color.r * 255.0, 1)
	var g := snappedi(color.g * 255.0, 1)
	var b := snappedi(color.b * 255.0, 1)
	return str(r) + "_" + str(g) + "_" + str(b)
	
func setup_multimesh():
	if not multimesh: return
	
	# Forzamos que el MultiMesh use el canal de color por código por si acaso
	#multimesh.use_colors = true
	
	var columnas = 3
	var filas = 12
	var total = columnas * filas
	
	multimesh.instance_count = total
	table_instances.clear()
	
	for f in range(filas):
		var fila_actual = []
		for c in range(columnas):
			var i = (f * columnas) + c
			table_instances.append(i)
			
			# 1. Posicionamiento XZ
			var t = Transform3D()
			t.origin = Vector3(c * offset_x, 0, f * offset_z)
			multimesh.set_instance_transform(i, t)

			# 2. Lógica de "Colores" (Transporte de UV)
			# Guardamos el valor 0.25 o 0.50 en el canal ROJO del color.
			var valor_uv = 0.25 if (i + 1) % 2 == 0 else -0.25
			
			# Enviamos el dato a la instancia 'i'
			multimesh.set_instance_color(i, Color(valor_uv, 0, 0, 1))
		
		#table_instances.append(fila_actual)
	
	notify_property_list_changed()

func set_table_state_betfields()->void:
	pass
	
	
func _on_table_ready()-> void:
	for i in table_instances.size():
		update_field_visual(i+1)
#on field changed(id) este deberia reasignar color al cambiado, en uievents

func update_field_visual(index :int)->void:
	var field := GameState.get_bet_field_model(index)#cuidado con el
	#print(str(index))
	#print(str(field.number))
	#print(str(field.color))
	#print(number_labels[index].text)
	
	if index > 0 and index <= 37:
		number_labels[index-1].text = str(field.number)
		#print(number_labels[index].text)
		if field.color == Constants.BET_FIELD_COLOR.RED:
			multimesh.set_instance_color(index-1, Color(0.0, 0, 0, 1))
			number_labels[index-1].modulate = Color("000000ff")
		elif field.color == Constants.BET_FIELD_COLOR.BLACK:
			multimesh.set_instance_color(index-1, Color(0.25, 0, 0, 1))
			number_labels[index-1].modulate = Color("ffffffff")
		else:
			multimesh.set_instance_color(index-1, Color(-0.25, 0, 0, 1))
			number_labels[index-1].modulate = Color("ffffffff")
	elif index > 36:
		pass
	elif index == 0:
		pass

func highlight_field(id : int)->void:
	if id > 0 and id < 37:
		var field_color_data = multimesh.get_instance_color(id-1)
		field_color_data.g = 1
		multimesh.set_instance_color(id-1, field_color_data)
	elif id > 36:
		var group_index = id - 36
		if group_index < table_instances_groups.size():
			var mesh_instance = table_instances_groups[group_index]
			var shader_mat = mesh_instance.get_surface_override_material(0)
			mesh_instance.set_instance_shader_parameter("chip_data", Vector3(0.0, 1.0, 0.0))
	elif id == 0:
		var mesh_instance = table_instances_groups[table_instances_groups.size() - 1]
		if mesh_instance == null:
			return
		if not mesh_instance is MeshInstance3D:
			return
		var material = mesh_instance.get_surface_override_material(0)
		if material == null:
			return
		if material is ShaderMaterial:
			mesh_instance.set_instance_shader_parameter("chip_data", Vector3(0.0, 1.0, 0.0))
	
func reset_field(id : int)->void:
	if id > 0 and id < 37:
		var field_color_data = multimesh.get_instance_color(id-1)
		field_color_data.g = 0
		multimesh.set_instance_color(id-1, field_color_data)
	elif id > 36:
		var group_index = id - 36
		if group_index < table_instances_groups.size():
			var mesh_instance = table_instances_groups[group_index]
			var shader_mat = mesh_instance.get_surface_override_material(0)
			
			mesh_instance.set_instance_shader_parameter("chip_data", Vector3(0.0, 0.0, 0.0))
	elif id == 0:
		var mesh_instance = table_instances_groups[table_instances_groups.size() - 1]
		if mesh_instance == null:
			return
		if not mesh_instance is MeshInstance3D:
			return
		var material = mesh_instance.get_surface_override_material(0)
		if material == null:
			return
		if material is ShaderMaterial:
			mesh_instance.set_instance_shader_parameter(
				"chip_data",
				Vector3.ZERO
			)
		
func highlight_equals_field(id : int)->void:
	var number := GameState.bet_field_models[id].number
	var color := GameState.bet_field_models[id].color 

	if id > 0 and id < 37:
		for i in GameState.bet_field_models.size():
			if number == GameState.bet_field_models[i].number and color == GameState.bet_field_models[i].color:
				highlight_field(i)
	elif id > 36:
		highlight_field(id)
		for i in GameState.bet_field_models.size()-12:
			if GameState.bet_field_models[id].ConditionStrategy.matches(GameState.bet_field_models[i],GameState.bet_field_models[id]):
				highlight_field(i)
	elif id == 0:
		highlight_field(id)


func reset_equals_field(id : int)->void:
	var number := GameState.bet_field_models[id].number
	var color := GameState.bet_field_models[id].color
	
	if id >0 and id < 37:
		for i in GameState.bet_field_models.size()-12:
			if number == GameState.bet_field_models[i].number and color == GameState.bet_field_models[i].color:
				reset_field(i)
	elif id > 36:
		reset_field(id)
		for i in GameState.bet_field_models.size()-12:
			if GameState.bet_field_models[id].ConditionStrategy.matches(GameState.bet_field_models[i],GameState.bet_field_models[id]):
				reset_field(i)
	elif id == 0:
		reset_field(id)

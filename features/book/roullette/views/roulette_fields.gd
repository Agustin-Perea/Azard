#@tool
extends MultiMeshInstance3D
class_name RouletteFields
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


var tabla_instancias: Array = []


@export_group("Datos de Control")
var number_labels : Array[Label3D]
@onready var labels : Node3D =  $"../Labels"

var radio_inicial : Vector3 = Vector3(-0.174, 0, 0)
var torque : float = -9.72973
var eje = Vector3.UP # (0, 1, 0)

@export var pos_inicial_label_0 := Vector3(0.016, -0.068, -0.174) # La posición de tu primer label
@export var rot_inicial_label_0 := Vector3(-81.4, 0, -5) # Si el label 0 ya tiene una rotación propia

func _ready() -> void:

	#Table_State.table_ready.connect(_on_table_ready)
	
	var children = labels.get_children()
	
	for child in children:
		if child is Label3D:
			number_labels.append(child)
	
	#ordenar por si acaso
	number_labels.sort_custom(func(a, b): return a.get_index() < b.get_index())
	
	for i in range(37):
		var t = Transform3D()
		t = t.rotated(Vector3.UP, deg_to_rad(torque * i))
		t = t.translated_local(pos_inicial_label_0)
		t = t.rotated_local(Vector3.RIGHT, deg_to_rad(rot_inicial_label_0.x))
		t = t.rotated_local(Vector3.UP, deg_to_rad(rot_inicial_label_0.y))
		t = t.rotated_local(Vector3.BACK, deg_to_rad(rot_inicial_label_0.z))
		number_labels[i].transform = t
	
	setup_multimesh()
	_on_table_ready()

	# El prebake debe ser la ultima operacion: _on_table_ready() ya asigno
	# texto y modulate a todos los Label3D.
	if prebake_label_preview:
		call_deferred("bake_label_preview")


## Crea una vista previa combinada de los Label3D. Los originales se ocultan
## al terminar para mostrar solamente el resultado prebakeado.
func bake_label_preview() -> void:
	print("roulette_fields: preparando preview con ", number_labels.size(), " labels")
	var preview_root := get_node_or_null("../PrebakedLabelPreview") as Node3D
	if preview_root == null:
		preview_root = Node3D.new()
		preview_root.name = "PrebakedLabelPreview"
		labels.get_parent().add_child(preview_root)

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
		var combined := surface_tool.commit()
		if combined == null:
			continue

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

	var all_fields = 37
	
	multimesh.instance_count = all_fields
	tabla_instancias.clear()
	
	for i in range(all_fields):
		tabla_instancias.append(i)
		
		# 1. Posicionamiento XZ
		var angulo_total_rad : float = deg_to_rad(torque * i)
		# Creamos un transform limpio (identidad) en cada iteración
		var t = Transform3D()
		
		# Basis.from_euler es más estable para rotaciones en un solo eje
		t.basis = Basis(eje, angulo_total_rad)
		
		multimesh.set_instance_transform(i, t)

		# 2. Lógica de "Colores" (Transporte de UV)
		# Guardamos el valor 0.25 o 0.50 en el canal ROJO del color.
		var valor_uv = 0.25 if (i + 1) % 2 == 0 else -0.25
		
		# Enviamos el dato a la instancia 'i'
		multimesh.set_instance_color(i, Color(valor_uv, 0, 0, 1))
		

	notify_property_list_changed()

	
func _on_table_ready()-> void:
	for i in tabla_instancias.size():
		update_field_visual(i)
#on field changed(id) este deberia reasignar color al cambiado, en uievents

func update_field_visual(index :int)->void:
	var field = GameState.get_bet_field_model(index) as BetFieldModel
	number_labels[index].text = str(field.number)

	if field.color == Constants.BET_FIELD_COLOR.RED:
		multimesh.set_instance_color(index, Color(0.25, 0, 0, 1))
		number_labels[index].modulate = Color("000000ff")
	elif field.color == Constants.BET_FIELD_COLOR.BLACK:
		multimesh.set_instance_color(index, Color(0.50, 0, 0, 1))
		number_labels[index].modulate = Color("ffffffff")
	else: 
		multimesh.set_instance_color(index, Color(0.00, 0, 0, 1))
		number_labels[index].modulate = Color("ffffffff")

func highlight_field(id : int)->void:
	var field_color_data = multimesh.get_instance_color(id)
	field_color_data.g = 1
	multimesh.set_instance_color(id, field_color_data)
	
func reset_field(id : int)->void:
		var field_color_data = multimesh.get_instance_color(id)
		field_color_data.g = 0
		multimesh.set_instance_color(id, field_color_data)

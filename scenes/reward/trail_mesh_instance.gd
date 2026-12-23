extends MeshInstance3D

@export var max_points: int = 50 # En OpenGL3, mantené los arrays de shaders en 100 o menos
@export var min_distance: float = 0.05
@export var width: float = 0.5

var _points: PackedVector3Array = []
var _mat: ShaderMaterial

func _ready() -> void:
	top_level = true
	var immediate = ImmediateMesh.new()
	mesh = immediate
	
	# GENERAMOS LA MALLA UNA SOLA VEZ (Esquema estático)
	immediate.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(max_points):
		var u = float(i) / float(max_points - 1)
		immediate.surface_set_uv(Vector2(u, 0.0))
		immediate.surface_add_vertex(Vector3.ZERO) 
		immediate.surface_set_uv(Vector2(u, 1.0))
		immediate.surface_add_vertex(Vector3.ZERO)
	immediate.surface_end()
	
	_mat = material_override as ShaderMaterial

func _process(_delta: float) -> void:
	var parent = get_parent()
	if not parent: return
	
	var pos = parent.global_position
	
	# Lógica tonta y barata: guardar si se mueve
	if _points.is_empty() or pos.distance_squared_to(_points[0]) > (min_distance * min_distance):
		_points.insert(0, pos) # Insertamos al inicio (cabeza)
		
		if _points.size() > max_points:
			_points.resize(max_points)
			
		# Le tiramos el array crudo a la GPU
		_mat.set_shader_parameter("history", _points)
		_mat.set_shader_parameter("active_points", _points.size())

extends Line2D

@export var max_distance_3d: float = 3.0      
@export var min_distance_3d: float = 0.02     
@export var curve_resolution: int = 40        
@export var base_width: float = 0.5           
@export var hide_radius_3d: float = 0.00      
@export var point_lifetime: float = 1.0       

var _pos_history: PackedVector3Array = []
var _time_history: PackedFloat64Array = [] 

@export var ignore_drag: bool = false

func _ready() -> void:
	top_level = true
	# SOLUCIÓN HUECO 1: Obliga a Godot a mover el trail DESPUÉS 
	# de haber movido la cámara y la bola en este fotograma.
	process_priority = 1 
	clear_points()

# CAPA FÍSICA: Solo almacena la historia (a la velocidad que sea)
func _physics_process(_delta: float) -> void:
	var parent = get_parent() as Node3D
	if not parent: return
		
	var pos: Vector3 = parent.global_position
	var now := Time.get_ticks_usec() / 1000000.0

	if _pos_history.is_empty() or pos.distance_to(_pos_history[0]) >= min_distance_3d:
		_pos_history.insert(0, pos)
		_time_history.insert(0, now)
		if _pos_history.size() > 300:
			_pos_history.resize(300)
			_time_history.resize(300)
	elif _pos_history.size() > 0:
		_pos_history[0] = pos
		_time_history[0] = now

	# Limpieza cruda: Solo borramos el excedente inútil para no llenar la RAM.
	# La desaparición visual suave la hará ahora el _process
	while _pos_history.size() > 2 and (now - _time_history[-2]) > point_lifetime:
		_pos_history.remove_at(_pos_history.size() - 1)
		_time_history.remove_at(_time_history.size() - 1)


var last_parent_position : Vector3
func _process(_delta: float) -> void:
	var cam = get_viewport().get_camera_3d()
	var parent = get_parent() as Node3D 
	
	if not cam or not parent or (DragService.dragged == null and !ignore_drag): 
		clear_points()
		return
	
	
	if ignore_drag and ((parent.position + last_parent_position) == 2*parent.position):
		clear_points()
		return 
	last_parent_position = parent.position
	
	var current_pos_3d: Vector3 = parent.global_position 
	var now := Time.get_ticks_usec() / 1000000.0
	
	if cam.is_position_behind(current_pos_3d) or _pos_history.is_empty():
		clear_points()
		return

	var full_path: PackedVector3Array = [current_pos_3d]
	var full_time: PackedFloat64Array = [now]
	for i in range(_pos_history.size()):
		full_path.append(_pos_history[i])
		full_time.append(_time_history[i])

	# SOLUCIÓN 144Hz: Retracción de tiempo calculada fotograma a fotograma
	# en lugar de depender de los saltos bruscos del physics_process.
	var trimmed_path: PackedVector3Array = []
	for i in range(full_path.size()):
		if now - full_time[i] > point_lifetime:
			if i > 0:
				var t0 = full_time[i-1]
				var t1 = full_time[i]
				var target_t = now - point_lifetime
				var fraction = (t0 - target_t) / (t0 - t1)
				# Desliza el último punto pixel por pixel a medida que envejece
				trimmed_path.append(full_path[i-1].lerp(full_path[i], fraction))
			break
		else:
			trimmed_path.append(full_path[i])

	if trimmed_path.size() < 2:
		clear_points()
		return

	var dists: PackedFloat64Array = [0.0]
	var total_len: float = 0.0
	for i in range(1, trimmed_path.size()):
		var d = trimmed_path[i-1].distance_to(trimmed_path[i])
		total_len += d
		dists.append(total_len)

	var target_len = total_len if max_distance_3d <= 0.0 else min(total_len, max_distance_3d)

	var arc_points: PackedVector3Array = []
	arc_points.resize(curve_resolution)

	for i in range(curve_resolution):
		var u = float(i) / float(curve_resolution - 1)
		var target_d = target_len * u 
		arc_points[i] = _sample_path_at_distance(trimmed_path, dists, target_d)

	var dist_to_cam = cam.global_position.distance_to(current_pos_3d)
	var screen_height = get_viewport_rect().size.y
	var scale_factor = screen_height / (2.0 * tan(deg_to_rad(cam.fov) / 2.0))
	width = (base_width / max(0.1, dist_to_cam)) * scale_factor

	clear_points()
	var start_drawing = false

	for i in range(arc_points.size()):
		var pt_3d = arc_points[i]
		if cam.is_position_behind(pt_3d):
			break

		if not start_drawing:
			if pt_3d.distance_to(current_pos_3d) >= hide_radius_3d:
				start_drawing = true
				add_point(cam.unproject_position(pt_3d))
		else:
			add_point(cam.unproject_position(pt_3d))


func _sample_path_at_distance(path: PackedVector3Array, dists: PackedFloat64Array, d: float) -> Vector3:
	if d <= 0.0: return path[0]
	if d >= dists[-1]: return path[-1]

	var idx = 0
	for i in range(dists.size()):
		if dists[i] >= d:
			idx = i
			break

	if idx == 0: return path[0]

	var d1 = dists[idx - 1]
	var d2 = dists[idx]
	var seg_len = d2 - d1
	var t = 0.0 if seg_len <= 0.0 else (d - d1) / seg_len

	var p1 = path[idx - 1]
	var p2 = path[idx]
	
	# SOLUCIÓN HUECO 2: Extrapolamos matemáticamente la inercia del inicio
	# y del final del trail para que la curva siga perfecta sin retrasos visuales.
	var p0: Vector3
	if idx >= 2:
		p0 = path[idx - 2]
	else:
		p0 = path[0] + (path[0] - path[1]) 

	var p3: Vector3
	if idx + 1 < path.size():
		p3 = path[idx + 1]
	else:
		p3 = path[idx] + (path[idx] - path[idx - 1])

	return p1.cubic_interpolate(p2, p0, p3, t)

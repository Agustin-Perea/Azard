extends VirtualCamera
class_name VirtualCameraBlur



# --- VARIABLES PARA MOTION BLUR ---
@export_group("Motion Blur")
@export var blur_rect: ColorRect
@export var blur_intensity: float =0.01
@export var max_blur_uv: float = 0.03 
@export var min_pixel_threshold: float = 0.0 # Zona muerta en píxeles

var last_frame_transform: Transform3D 
# -----------------------------------------------


var viewport_center: Vector2 # Renombrado para evitar confusión

func _ready():
	_on_viewport_size_changed()
	max_angle_rad = deg_to_rad(max_angle)
	target_transform = global_transform 
	get_tree().root.size_changed.connect(_on_viewport_size_changed)
	
	last_frame_transform = global_transform

func _on_viewport_size_changed():
	# SOLUCIÓN: Usar el Viewport visible en lugar de la ventana del DisplayServer.
	# Esto garantiza que el centro coincida 100% con unproject_position.
	var viewport_size = get_viewport().get_visible_rect().size
	viewport_center = viewport_size / 2.0
	
	var current_aspect = viewport_size.x / viewport_size.y

	if current_aspect < aspect_limit:
		if keep_aspect == Camera3D.KEEP_HEIGHT:
			keep_aspect = Camera3D.KEEP_WIDTH
			fov_scale = keep_width_fov_scale
			fov = fov * fov_scale
	else:
		if keep_aspect == Camera3D.KEEP_WIDTH:
			keep_aspect = Camera3D.KEEP_HEIGHT
			fov = fov / fov_scale
			fov_scale = 1
			
func _process(delta):
	# 1. Rotación del ratón usando el centro del viewport corregido
	var mouse_pos = get_viewport().get_mouse_position()
	var offset = (mouse_pos - viewport_center) * sensitivity
	
	var normalized = Vector2(
		clamp(offset.x / viewport_center.x, -1.0, 1.0),
		clamp(offset.y / viewport_center.y, -1.0, 1.0)
	)

	var pitch = -normalized.y * max_angle_rad
	var yaw = -normalized.x * max_angle_rad
	var target_mouse_quat = Quaternion.from_euler(Vector3(pitch, yaw, 0)).normalized()

	var blend = 1.0 - exp(-smoothing * delta)
	current_mouse_offset_quat = current_mouse_offset_quat.slerp(target_mouse_quat, blend).normalized()

	var clean_target_basis = target_transform.basis.orthonormalized()
	var final_basis = clean_target_basis * Basis(current_mouse_offset_quat)
	
	global_transform.origin = target_transform.origin + shake_offset
	global_transform.basis = final_basis

	# ====================================================
	# 5. LÓGICA DE MOTION BLUR REPARADA
	# ====================================================
	if blur_rect and blur_rect.material and delta > 0.0:
		var reference_distance = 10.0
		var world_point_old_frame = last_frame_transform.origin - (last_frame_transform.basis.z * reference_distance)
		
		# Protección: Evita errores graves si la cámara gira 180 grados de golpe o se teletransporta
		if not is_position_behind(world_point_old_frame):
			var screen_pos_now = unproject_position(world_point_old_frame)
			
			# Calculamos el vector de movimiento (y verificamos la diferencia real con el centro)
			var pixel_motion_vector = screen_pos_now - viewport_center
			var pixel_speed = pixel_motion_vector.length()
			
			var final_blur_uv = Vector2.ZERO
			
			if pixel_speed > min_pixel_threshold:
				var viewport_size = get_viewport().get_visible_rect().size
				var uv_motion_vector = pixel_motion_vector / viewport_size
				
				# El signo NEGATIVO (-) invierte el vector para que la estela quede "atrás" del movimiento
				var uv_velocity = -uv_motion_vector / delta
				
				# Para suavizar el arranque tras pasar la zona muerta
				var active_speed_ratio = (pixel_speed - min_pixel_threshold) / pixel_speed
				final_blur_uv = uv_velocity * active_speed_ratio * blur_intensity
				
				final_blur_uv.x = clamp(final_blur_uv.x, -max_blur_uv, max_blur_uv)
				final_blur_uv.y = clamp(final_blur_uv.y, -max_blur_uv, max_blur_uv)

			blur_rect.material.set_shader_parameter("blur_direction", -final_blur_uv)
		else:
			# Si la posición quedó detrás (teletransporte), no hacemos blur
			blur_rect.material.set_shader_parameter("blur_direction", Vector2.ZERO)

	last_frame_transform = global_transform

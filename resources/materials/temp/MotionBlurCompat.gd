extends ColorRect

## Aplica motion blur a este ColorRect.
##
## Debe ser un hijo UI con anchors Full Rect y este script adjunto al mismo
## ColorRect (como en battle_scene_1.tscn).

@export var camera: Camera3D
@export_range(0.0, 0.20, 0.001)
var intensity: float = 0.06:
	set(value):
		intensity = value
		_apply_params()

@export var enabled_effect: bool = true:
	set(value):
		enabled_effect = value
		if is_inside_tree():
			visible = value

## Profundidad aproximada usada para convertir traslacion de mundo a UV.
@export var reference_depth: float = 10.0

@export var low_end_velocity_limit: float = 0.08

var _material: ShaderMaterial
var _prev_cam_basis: Basis
var _prev_cam_pos: Vector3
var _initialized := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_material = material as ShaderMaterial
	var shader := load("res://resources/materials/temp/motion_blur_compat.gdshader") as Shader
	if _material == null or _material.shader != shader:
		_material = ShaderMaterial.new()
		_material.shader = shader
		material = _material

	_apply_params()
	visible = enabled_effect


func _process(_delta: float) -> void:
	if not enabled_effect or _material == null:
		return

	var cam := _get_camera()
	if cam == null:
		_material.set_shader_parameter("camera_velocity", Vector2.ZERO)
		return

	if not _initialized:
		_prev_cam_basis = cam.global_basis
		_prev_cam_pos = cam.global_position
		_initialized = true
		_material.set_shader_parameter("camera_velocity", Vector2.ZERO)
		return

	var depth := maxf(reference_depth, 0.1)
	var tan_half_fov := tan(deg_to_rad(cam.fov) * 0.5)
	var vp_size := get_viewport().get_visible_rect().size
	var aspect := vp_size.x / maxf(vp_size.y, 1.0)

	var delta_pos := cam.global_position - _prev_cam_pos
	var right_move := cam.global_basis.x.dot(delta_pos)
	var up_move := cam.global_basis.y.dot(delta_pos)

	# Desplazamiento UV aproximado de traslacion para camaras perspectiva.
	var velocity := Vector2(
		-right_move / (depth * 2.0 * tan_half_fov * aspect),
		up_move / (depth * 2.0 * tan_half_fov)
	)

	# Rotacion: euler aproximado, limitado para evitar saltos por FPS bajos.
	var rot_diff := _prev_cam_basis.inverse() * cam.global_basis
	var euler := rot_diff.get_euler()
	velocity.x += -euler.y / (2.0 * tan_half_fov * aspect)
	velocity.y += -euler.x / (2.0 * tan_half_fov)

	velocity = velocity.clamp(
		Vector2(-low_end_velocity_limit, -low_end_velocity_limit),
		Vector2(low_end_velocity_limit, low_end_velocity_limit)
	)
	_material.set_shader_parameter("camera_velocity", velocity)

	_prev_cam_basis = cam.global_basis
	_prev_cam_pos = cam.global_position


func _apply_params() -> void:
	if _material == null:
		return
	_material.set_shader_parameter("intensity", intensity)


func _get_camera() -> Camera3D:
	if camera != null:
		return camera
	return get_viewport().get_camera_3d()

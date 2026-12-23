extends Node
@onready var TransitionCamera: VirtualCamera = $VirtualCamera
@export var selected_camera: Camera3D 

var TransitionTween: Tween
var TransitionZoomTween: Tween
var TransitionOffsetTween: Tween

## Para aplicar camara instantanea sin transicion 
@export var modo_cinematico_activo:bool = false
var camara_actual_indice: int = 0

@export var transition_time : float = .5

var ShakeTween: Tween
var shake_noise := FastNoiseLite.new()
var shake_seed := 0.0

func _ready() -> void:
	_change_camera(selected_camera)
	UiEventBus.changeCamera.connect(_change_camera)
	UiEventBus.frame_freeze.connect(_frame_freeze)
	UiEventBus.apply_camera_shake.connect(_apply_shake)
	shake_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	shake_noise.frequency = 2.0

var transition_weight: float = 1.0 # 1.0 significa "totalmente pegado a la cámara"
		
@warning_ignore("unused_parameter")
func _process(delta: float) -> void:
	if selected_camera:
		if transition_weight < 1.0:
			var target_now = selected_camera.global_transform
			
			# Separamos Posición y Rotación (Quaternions)
			var new_transform = Transform3D()
			
			# 1. Lerp de posición
			new_transform.origin = start_transform.origin.lerp(target_now.origin, transition_weight)
			
			# 2. Slerp (Spherical Lerp) de rotación usando Quaternions
			var start_quat = start_transform.basis.get_rotation_quaternion()
			var target_quat = target_now.basis.get_rotation_quaternion()
			new_transform.basis = Basis(start_quat.slerp(target_quat, transition_weight))
			
			TransitionCamera.target_transform = new_transform
		else:
			TransitionCamera.target_transform = selected_camera.global_transform
		
var start_transform: Transform3D

func _change_camera(desired_camera: Camera3D, time: float = self.transition_time) -> void:
	if TransitionTween:
		TransitionTween.kill()

	start_transform = TransitionCamera.target_transform
	selected_camera = desired_camera
	transition_weight = 0.0 
	
	TransitionTween = create_tween()
	
	# Al quitar el TWEEN_PROCESS_PHYSICS, el Tween vuelve a correr en _process (FPS visuales)
	TransitionTween.tween_property(self, "transition_weight", 1.0, time)\
		.set_trans(Tween.TRANS_CUBIC)\
		.set_ease(Tween.EASE_IN_OUT)
	
	TransitionTween.parallel().tween_property(TransitionCamera, "fov", desired_camera.fov * TransitionCamera.fov_scale, time)\
		.set_trans(Tween.TRANS_CUBIC)\
		.set_ease(Tween.EASE_IN_OUT)
		
func _apply_instant_camera(cam: Camera3D) -> void:
	#TransitionCamera.global_transform = cam.global_transform
	cam.force_update_transform()
	selected_camera = cam
	TransitionCamera.fov = cam.fov * TransitionCamera.fov_scale
	modo_cinematico_activo = true
	TransitionCamera.force_update_transform()


func _frame_freeze(timescale: float, duration: float) -> void:
	# Guardamos la escala previa
	
	Engine.time_scale = Engine.time_scale * timescale
	# El tercer argumento 'true' indica que el timer debe ignorar el time_scale (process_always)
	# El cuarto argumento 'true' indica que el timer debe usar tiempo de proceso (no de física)
	await get_tree().create_timer(duration, true, false, true).timeout

	Engine.time_scale = UiEventBus.TIME_SCALE

func _apply_shake(strength: float, duration: float, frequency: float = 30.0):
	if ShakeTween:
		ShakeTween.kill()
	
	ShakeTween = create_tween()
	ShakeTween.set_speed_scale(Engine.time_scale)
	ShakeTween.bind_node(self).set_process_mode(Tween.TWEEN_PROCESS_IDLE)
	ShakeTween.set_ignore_time_scale(true) 
	

	var total_steps = int(duration * frequency)
	var time_per_step = duration / total_steps
	@warning_ignore("integer_division")
	var half_steps = total_steps / 2 
	
	# 1. Configurar el generador de ruido
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.seed = randi() # Semilla aleatoria para que cada shake sea único
	noise.frequency = 0.5 # Controla la "rugosidad" del ruido
	
	var noise_time: float = 0.0
	var noise_speed: float = 15.0 # Qué tan rápido se mueve a través del ruido

	for i in range(total_steps):
		var current_strength: float
		if i < half_steps:
			current_strength = strength
		else:
			var decay_factor = float(total_steps - i) / float(total_steps - half_steps)
			current_strength = strength * decay_factor
		
		# 2. Muestrear el ruido avanzando en el tiempo
		noise_time += time_per_step * noise_speed
		
		# Usamos offsets grandes (+100, +200) para que los ejes X, Y y Z 
		# muestreen partes distintas del ruido y no se muevan en diagonal perfecta.
		var nx = noise.get_noise_1d(noise_time)
		var ny = noise.get_noise_1d(noise_time + 100.0)
		var nz = noise.get_noise_1d(noise_time + 200.0)
		
		var target_offset = Vector3(nx, ny, nz) * current_strength
		
		# 3. Aplicar transición suave (SINE) entre los puntos de ruido
		ShakeTween.tween_property(TransitionCamera, "shake_offset", target_offset, time_per_step)\
			.set_trans(Tween.TRANS_SINE)
	
	ShakeTween.tween_property(TransitionCamera, "shake_offset", Vector3.ZERO, time_per_step)\
		.set_trans(Tween.TRANS_CUBIC)\
		.set_ease(Tween.EASE_OUT)

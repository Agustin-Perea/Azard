shader_type spatial;
render_mode unshaded, cull_disabled;

// Recibe los datos crudos de la CPU
uniform vec3 history[50]; // DEBE coincidir con el max_points del script
uniform int active_points = 0;
uniform float width = 0.5;
uniform vec4 trail_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void vertex() {
	if (active_points < 2) {
		// Si no hay suficientes puntos, colapsamos el vértice en 0 y no hacemos nada más
		VERTEX = vec3(0.0);
	} else {
		// EL RESTO DEL CÓDIGO VA ACÁ ADENTRO
		
		// UV.x va de 0.0 (cola) a 1.0 (cabeza). Lo mapeamos al tamaño real del array vivo.
		float f_idx = (1.0 - UV.x) * float(active_points - 1);
		int i = int(f_idx);
		int next_i = min(i + 1, active_points - 1);
		
		// Interpolación lineal entre nudos para que sea suave a altos FPS
		float t = fract(f_idx); 
		vec3 p1 = history[i];
		vec3 p2 = history[next_i];
		vec3 current_pos = mix(p1, p2, t);

		// Calcular dirección en el plano XZ
		vec3 dir;
		if (i < active_points - 1) {
			dir = normalize(history[i] - history[i+1]);
		} else if (i > 0) {
			dir = normalize(history[i-1] - history[i]);
		} else {
			dir = vec3(0.0, 0.0, 1.0);
		}

		// Perpendicular estricta en 2D (Plano XZ)
		vec3 right = normalize(vec3(-dir.z, 0.0, dir.x));

		// Lado: UV.y 0 es Izquierda (-1), UV.y 1 es Derecha (+1)
		float side = (UV.y * 2.0) - 1.0;
		
		// Taper: Afina el final de la cola (fade out geométrico)
		float taper = smoothstep(0.0, 0.2, UV.x);
		
		// Transformar vértice al espacio global (el MeshInstance debe tener top_level = true)
		VERTEX = current_pos + (right * width * 0.5 * side * taper);
	}
}

void fragment() {
	// Opcional: difuminar el alfa hacia la cola
	float alpha_fade = smoothstep(0.0, 0.8, UV.x);
	ALBEDO = trail_color.rgb;
	ALPHA = trail_color.a * alpha_fade;
}
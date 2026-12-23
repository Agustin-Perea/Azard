shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 background_color : source_color = vec4(0.02, 0.04, 0.1, 1.0);
uniform float star_density : hint_range(1.0, 100.0) = 25.0; // Control de cantidad
uniform float star_size : hint_range(0.1, 10.0) = 1.5;      // Control de tamaño
uniform vec2 speed = vec2(0.02, 0.01);

// Generador aleatorio
float random(vec2 st) {
	return fract(sin(dot(st.xy, vec2(12.9898, 78.233))) * 43759.5453123);
}

void fragment() {
	// Coordenadas UV escaladas
	vec2 uv = UV * star_density + TIME * speed;
	vec2 grid_id = floor(uv);
	vec2 grid_uv = fract(uv);

	// Posición de la estrella en el centro de cada celda
	float rand_val = random(grid_id);
	vec2 star_pos = vec2(0.5) + vec2(sin(rand_val * 6.28), cos(rand_val * 6.28)) * 0.2;

	// Distancia al centro
	float dist = length(grid_uv - star_pos);

	// Puntos brillantes definidos (núcleo duro)
	float star = smoothstep(0.05 * star_size, 0.0, dist);

	// Destello en cruz (+)
	vec2 delta = abs(grid_uv - star_pos);
	float cross_arms = (smoothstep(0.02 * star_size, 0.0, delta.x) * smoothstep(0.3, 0.0, delta.y)) +
	                   (smoothstep(0.02 * star_size, 0.0, delta.y) * smoothstep(0.3, 0.0, delta.x));

	float final_star = star + cross_arms * 0.8;

	// Titileo
	float twinkle = sin(TIME * 3.0 + rand_val * 10.0) * 0.3 + 0.7;
	final_star *= twinkle;

	// Asignación de salida
	ALBEDO = background_color.rgb + vec3(final_star);
	ALPHA = 1.0;
}

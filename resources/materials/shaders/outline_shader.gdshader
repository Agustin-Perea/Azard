shader_type spatial;
render_mode unshaded, cull_front, blend_mix, depth_draw_opaque;

uniform bool active = true;
uniform float weight = 0.1;
uniform vec4 color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec3 offset = vec3(0.2, 0.2, -0.1); 

// Nuevos uniformes para controlar el movimiento del aura
uniform float speed : hint_range(0.0, 10.0) = 2.0;
uniform float wobble_strength : hint_range(0.0, 0.5) = 0.05;

void vertex() {
	if (active) {
		// Onda senoidal basada en el tiempo y la posición del vértice para que respire/se mueva
		float wave = sin(TIME * speed + VERTEX.y * 10.0) * cos(TIME * (speed * 0.8) + VERTEX.x * 8.0);
		
		// Integramos la onda dentro del grosor (weight) para que los vértices se muevan orgánicamente
		vec3 thickness = NORMAL * (weight + (wave * wobble_strength)) * COLOR.r;
		VERTEX += thickness + offset;
	} else {
		// Si no está activo, colapsamos los vértices para que no se renderice nada
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	if (!active) {
		discard; // Descarta los píxeles por completo si no está activo
	}
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
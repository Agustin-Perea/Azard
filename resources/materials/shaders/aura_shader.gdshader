shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_front, unshaded;

uniform vec4 _ColorAura : source_color = vec4(0.0, 0.7, 1.0, 1.0);
uniform float _Thickness : hint_range(0.0, 0.2) = 0.04;
uniform float _Speed : hint_range(-5.0, 5.0) = 2.0;
uniform float _WobbleStrength : hint_range(0.0, 0.05) = 0.01;
uniform float _Alpha : hint_range(0.0, 1.0) = 0.5;

void vertex() {
	// Movimiento orgánico de los vértices para que el aura respire y se deforme
	float vertex_wave = sin(TIME * _Speed * 2.0 + VERTEX.y * 10.0) * cos(TIME * _Speed * 1.5 + VERTEX.x * 8.0);
	
	// Empujamos los vértices hacia afuera usando las normales + la deformación
	VERTEX += NORMAL * (_Thickness + (vertex_wave * _WobbleStrength));
}

void fragment() {
	ALBEDO = _ColorAura.rgb;
	ALPHA = _Alpha;
}
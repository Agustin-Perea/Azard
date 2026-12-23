shader_type canvas_item;
render_mode blend_mix, unshaded;

// Conservador para GPUs antiguas: 6 taps fijos y sin bucles dependientes de uniforms.
uniform float intensity : hint_range(0.0, 0.20, 0.001) = 0.06;
uniform vec2 camera_velocity = vec2(0.0, 0.0);

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 blur_dir = clamp(camera_velocity * intensity, vec2(-0.12), vec2(0.12));

	// Seis posiciones fijas permiten que el compilador GLES antiguo descompile
	// el muestreo sin depender de un bucle uniform.
	vec4 color = texture(SCREEN_TEXTURE, clamp(uv - blur_dir * 0.5, vec2(0.0), vec2(1.0)));
	color += texture(SCREEN_TEXTURE, clamp(uv - blur_dir * 0.3, vec2(0.0), vec2(1.0)));
	color += texture(SCREEN_TEXTURE, clamp(uv - blur_dir * 0.1, vec2(0.0), vec2(1.0)));
	color += texture(SCREEN_TEXTURE, clamp(uv + blur_dir * 0.1, vec2(0.0), vec2(1.0)));
	color += texture(SCREEN_TEXTURE, clamp(uv + blur_dir * 0.3, vec2(0.0), vec2(1.0)));
	color += texture(SCREEN_TEXTURE, clamp(uv + blur_dir * 0.5, vec2(0.0), vec2(1.0)));

	COLOR = color / 6.0;
}

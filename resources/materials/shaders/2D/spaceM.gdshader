shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec2 iResolution = vec2(512.0, 512.0);
uniform float iTimeScale = 1.0;
uniform vec4 BackgroundColor : source_color = vec4(0.02, 0.025, 0.08, 1.0);

uniform vec4 Layer1Color : source_color = vec4(0.298, 0.584, 0.612, 1.0);
uniform vec4 Layer2Color : source_color = vec4(0.129, 0.376, 0.776, 1.0);
uniform vec4 Layer3Color : source_color = vec4(0.333, 0.722, 0.510, 1.0);

uniform float Layer1Density : hint_range(0.0, 1.0) = 0.009;
uniform float Layer2Density : hint_range(0.0, 1.0) = 0.004;
uniform float Layer3Density : hint_range(0.0, 1.0) = 0.008;

uniform float Layer1Size : hint_range(0.05, 1.0) = 0.65;
uniform float Layer2Size : hint_range(0.05, 1.0) = 0.65;
uniform float Layer3Size : hint_range(0.05, 1.0) = 0.65;

uniform float Layer1TwinkleSpeed = 1.8;
uniform float Layer2TwinkleSpeed = 2.6;
uniform float Layer3TwinkleSpeed = 3.6;
uniform float Layer1TwinklePhase = 0.0;
uniform float Layer2TwinklePhase = 2.1;
uniform float Layer3TwinklePhase = 4.2;

float random_value(vec2 pos) {
	return fract(sin(dot(pos, vec2(12.0, 78.0))) * 43758.0);
}

float diamond_layer(vec2 pos, float grid_size, float density,
                    float star_size, float time, vec2 direction,
                    float twinkle_speed, float twinkle_phase) {
	vec2 grid_pos = pos * grid_size - direction * time;
	vec2 cell = floor(grid_pos);
	vec2 local_pos = fract(grid_pos);

	float random_number = random_value(cell);
	float exists = 1.0 - step(density, random_number);

	vec2 diamond_pos = local_pos - 0.5;
	float half_size = clamp(star_size * 0.5, 0.025, 0.5);
	float diamond = 1.0 - step(half_size, abs(diamond_pos.x) + abs(diamond_pos.y));

	float twinkle = sin(TIME * twinkle_speed + twinkle_phase + random_number * 10.0) * 0.3 + 0.7;
	return exists * diamond * twinkle;
}

void fragment() {
	vec2 uv = vec2(UV.x, 1.0 - UV.y) - 0.5;
	uv.x *= iResolution.x / iResolution.y;
	float time = TIME * iTimeScale;

	// Direcciones visuales en el UV: arriba, diagonal arriba-derecha y abajo.
	float coverage1 = diamond_layer(uv, 50.0, Layer1Density, Layer1Size, time, vec2(0.0, -1.0), Layer1TwinkleSpeed, Layer1TwinklePhase);
	float coverage2 = diamond_layer(uv, 25.0, Layer2Density, Layer2Size, time, vec2(0.70710678, 0.70710678), Layer2TwinkleSpeed, Layer2TwinklePhase);
	float coverage3 = diamond_layer(uv, 12.5, Layer3Density, Layer3Size, time, vec2(0.70710678, -0.70710678), Layer3TwinkleSpeed, Layer3TwinklePhase);

	vec3 color = BackgroundColor.rgb;
	color = mix(color, Layer1Color.rgb, clamp(coverage1, 0.0, 1.0));
	color = mix(color, Layer2Color.rgb, clamp(coverage2, 0.0, 1.0));
	color = mix(color, Layer3Color.rgb, clamp(coverage3, 0.0, 1.0));

	float alpha = BackgroundColor.a;
	alpha = mix(alpha, Layer1Color.a, clamp(coverage1, 0.0, 1.0));
	alpha = mix(alpha, Layer2Color.a, clamp(coverage2, 0.0, 1.0));
	alpha = mix(alpha, Layer3Color.a, clamp(coverage3, 0.0, 1.0));

	ALBEDO = color;
	ALPHA = alpha;
}

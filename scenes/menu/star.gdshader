shader_type spatial;
render_mode unshaded, depth_draw_never, blend_add, shadows_disabled, specular_disabled, fog_disabled;

// ============================================================
//  ESTRELLA TITILANTE
// ============================================================
group_uniforms Star;
uniform vec4 star_color : source_color = vec4(1., 1., 1., 1.);
uniform float scale : hint_range(0.1, 10000.0, 0.1) = 7500;
uniform float circle_ratio : hint_range(0.0, 100.0, 0.1) = 0.;
uniform float decay_magnitude : hint_range(0.0, 1.0, 0.01) = 0.1;
uniform float rotate_speed : hint_range(-1000, 1000, 0.01) = 1;
uniform float time_speed : hint_range(-1000, 1000, 0.01) = 1;
uniform float frequency_base : hint_range(0.0, 10.0, 0.01) = 1.;
uniform float frequency_disturbance_scale : hint_range(0.0, 10.0, 0.01) = 0.;
uniform bool stop_shine = false;
uniform float star_detail_x : hint_range(0.0001, 1.0, 0.0001) = 0.001;
uniform float star_detail_y : hint_range(0.0001, 1.0, 0.0001) = 0.001;
// Nuevo parámetro para controlar qué tan opaca/sólida es la estrella
uniform float alpha_boost : hint_range(1.0, 10.0, 0.1) = 2.5;

// ------------------------------------------------------------
// Funciones estrella
// ------------------------------------------------------------
float onedx(float x) {
	if (x + 1. - 1. == 0.) {
		return 1.;
	} else {
		return 1. / x;
	}
}
float onedx2(float x) {
	return onedx(x) * onedx(x);
}
float getBetaW(float x, float f, float size) {
	return size * x * PI / f;
}
float getBetaH(float y, float f, float size) {
	return size * y * PI / f;
}
float getI(vec2 uv, float f, vec2 SIZE) {
	return onedx2(getBetaW(uv.x, f, SIZE.x)) * onedx2(getBetaH(uv.y, f, SIZE.y));
}
vec2 rotate(vec2 uv, float addtheta) {
	float theta = atan(uv.y, uv.x) + addtheta;
	float r = length(uv);
	return vec2(r * cos(theta), r * sin(theta));
}

void fragment() {
	// ---------- Estrella ----------
	vec2 st = rotate((UV - 0.5) * scale, TIME * rotate_speed);
	float r0 = length(st);
	st = st * pow(r0, circle_ratio);

	float time = TIME * time_speed;
	float f = frequency_base + frequency_disturbance_scale * (3. * sin(time) + 2. * cos(time * 4.) + 6. * sin(time * 2.) + 1. * sin(time * 3.));
	f = stop_shine ? frequency_base : f;

	float L = distance(UV, st);
	float M = exp(-L * L * decay_magnitude * decay_magnitude / scale);
	M = M < 0.05 ? 0. : M;

	vec2 star_detail = vec2(star_detail_x, star_detail_y);
	
	// Aplicamos el factor de opacidad para rellenar la transparencia
	float star_intensity = clamp(getI(st, f, star_detail) * M * alpha_boost, 0.0, 1.0);
	vec3 star_rgb = min(vec3(getI(st, f, star_detail)) * M * alpha_boost, 1.0) * star_color.rgb;
	float star_alpha = star_intensity * star_color.a;

	// ---------- Salida ----------
	ALBEDO = star_rgb;
	ALPHA = star_alpha;
	EMISSION = star_rgb; 
}
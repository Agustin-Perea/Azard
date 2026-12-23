shader_type canvas_item;

// Controles compatibles con el material existente.
uniform float density : hint_range(10.0, 50.0, 1.0) = 25.0;
uniform float speed_x : hint_range(-2.0, 2.0, 0.05) = 0.05;
uniform float speed_y : hint_range(-2.0, 2.0, 0.05) = 0.01;
uniform float star_size : hint_range(0.1, 5.0, 0.1) = 1.5;
uniform vec4 background_color : source_color = vec4(0.01, 0.02, 0.06, 1.0);
uniform float TwinkleStrength : hint_range(0.0, 1.0, 0.05) = 1.0;
uniform float TwinkleSpeed : hint_range(0.0, 20.0, 0.1) = 2.0;

uniform int PixelShape : hint_enum("Cuadrado", "Circulo", "Diamante", "Cruz", "Estrella") = 1;

uniform float Layer1Density : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform float Layer2Density : hint_range(0.0, 1.0, 0.01) = 0.25;
uniform float Layer3Density : hint_range(0.0, 1.0, 0.01) = 0.15;

uniform float Layer1Size : hint_range(0.05, 2.0, 0.05) = 0.65;
uniform float Layer2Size : hint_range(0.05, 2.0, 0.05) = 0.85;
uniform float Layer3Size : hint_range(0.05, 2.0, 0.05) = 1.0;

uniform vec4 Layer1Color : source_color = vec4(0.75, 0.90, 1.0, 1.0);
uniform vec4 Layer2Color : source_color = vec4(0.45, 0.70, 1.0, 1.0);
uniform vec4 Layer3Color : source_color = vec4(1.0, 0.85, 0.55, 1.0);

float fast_rand(vec2 pos) {
    pos = fract(pos * vec2(0.1031, 0.1030));
    pos += dot(pos, pos + 33.33);
    return fract(pos.x * pos.y);
}

mat2 rotate2d(float angle) {
    float s = sin(angle);
    float c = cos(angle);
    return mat2(vec2(c, s), vec2(-s, c));
}

float shape_mask(vec2 local_pos, float radius) {
    vec2 p = local_pos - 0.5;

    if (PixelShape == 0) {
        return step(abs(p.x), radius) * step(abs(p.y), radius);
    }
    if (PixelShape == 1) {
        return step(length(p), radius);
    }
    if (PixelShape == 2) {
        return step(abs(p.x) + abs(p.y), radius);
    }
    if (PixelShape == 3) {
        float arm = radius * 0.23;
        float vertical = step(abs(p.x), arm) * step(abs(p.y), radius);
        float horizontal = step(abs(p.y), arm) * step(abs(p.x), radius);
        return max(vertical, horizontal);
    }

    float arm = radius * 0.23;
    float vertical = step(abs(p.x), arm) * step(abs(p.y), radius);
    float horizontal = step(abs(p.y), arm) * step(abs(p.x), radius);
    float diagonal = max(
        step(abs(p.x - p.y), arm),
        step(abs(p.x + p.y), arm)
    ) * step(abs(p.x) + abs(p.y), radius * 1.414);
    return max(max(vertical, horizontal), diagonal);
}

vec2 star_layer(vec2 uv, float grid_count, float cell_density,
                float size_multiplier, float angle,
                float movement_scale) {
    uv = rotate2d(angle) * uv;
    uv *= grid_count;
    uv -= vec2(speed_x, speed_y) * TIME * movement_scale;

    vec2 cell = floor(uv);
    vec2 local_pos = fract(uv);
    float random_value = fast_rand(cell);

    vec2 star_pos = vec2(
        0.18 + 0.64 * fast_rand(cell + vec2(13.7, 8.2)),
        0.18 + 0.64 * fast_rand(cell + vec2(4.3, 19.1))
    );

    float exists = step(random_value, cell_density);
    float radius = 0.10 * (star_size / 1.5) * size_multiplier
        * (0.55 + random_value * 0.45);
    float shape = exists * shape_mask(local_pos - star_pos + 0.5, radius);
    float raw_pulse = 0.5 - 0.5 * cos(random_value * 50.0 + TIME * TwinkleSpeed);
    float pulse = max(raw_pulse - 0.08, 0.0) / 0.92;
    pulse = mix(1.0, pulse, TwinkleStrength);
    return vec2(shape, pulse);
}

void fragment() {
    vec2 uv = SCREEN_UV;
    uv.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;

    vec2 layer1 = star_layer(uv, density, Layer1Density, Layer1Size, PI / 7.0, 1.0);
    vec2 layer2 = star_layer(uv, density * 1.35, Layer2Density, Layer2Size, PI / 3.0, 0.72);
    vec2 layer3 = star_layer(uv, density * 1.75, Layer3Density, Layer3Size, 3.0 * PI / 4.0, 0.45);

    vec3 color = background_color.rgb;
    color = mix(color, Layer1Color.rgb, layer1.x * layer1.y);
    color = mix(color, Layer2Color.rgb, layer2.x * layer2.y);
    color = mix(color, Layer3Color.rgb, layer3.x * layer3.y);

    float alpha = background_color.a;
    alpha = mix(alpha, Layer1Color.a * layer1.y, layer1.x);
    alpha = mix(alpha, Layer2Color.a * layer2.y, layer2.x);
    alpha = mix(alpha, Layer3Color.a * layer3.y, layer3.x);

    COLOR = vec4(color, alpha);
}

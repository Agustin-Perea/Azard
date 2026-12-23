shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec2 blur_direction = vec2(0.0, 0.0); 
uniform int samples = 5; 

void fragment() {
    vec4 color = vec4(0.0);
    for (int i = 0; i < samples; i++) {
        // Al quitar el "- 0.5", el blur ocurre en una sola dirección (como una estela)
        vec2 offset = blur_direction * (float(i) / float(samples - 1));
        color += texture(screen_texture, SCREEN_UV + offset);
    }
    COLOR = color / float(samples);
}
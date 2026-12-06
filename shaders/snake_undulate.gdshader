shader_type canvas_item;
render_mode unshaded;

uniform sampler2D snake_texture : source_color, filter_linear, repeat_disable;
uniform float amplitude = 180.0;
uniform float wave_count = 1.8;
uniform float wave_speed = 6.5;
uniform float phase_offset = 0.0;

void vertex() {
	float tail_weight = pow(1.0 - UV.y, 1.3);
	float phase = TIME * wave_speed + phase_offset;
	float offset = sin((1.0 - UV.y) * wave_count * TAU + phase) * amplitude * tail_weight;
	offset += sin((1.0 - UV.y) * wave_count * 2.0 * TAU - phase * 0.65) * amplitude * 0.22 * tail_weight;
	VERTEX.x += offset;
}

void fragment() {
	COLOR = texture(snake_texture, vec2(UV.x, 1.0 - UV.y));
}

shader_type canvas_item;
render_mode unshaded;

uniform sampler2D distance_art : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D woodland_art : source_color, filter_linear_mipmap, repeat_disable;
uniform float travel;
uniform float camera_width = 12.35;
uniform float horizon_fraction = 0.33;
uniform float woodland_bottom : hint_range(0.5, 1.0) = 1.0;

vec4 strip(sampler2D art, vec2 uv, float top, float bottom, float rate, float aspect, float view_aspect, float art_bottom) {
	float y = (uv.y - top) / (bottom - top);
	if (y < 0.0 || y > 1.0) {
		return vec4(0.0);
	}
	float width = aspect * (bottom - top) * view_aspect;
	float x = (uv.x + travel * rate / camera_width) / width;
	// Alternate orientation so adjacent repeats meet at the same painted edge.
	float mirrored = 1.0 - abs(mod(x, 2.0) - 1.0);
	return texture(art, vec2(mirrored, y * art_bottom));
}

void fragment() {
	float view_aspect = SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y * horizon_fraction;
	vec2 distant_size = vec2(textureSize(distance_art, 0));
	vec2 woodland_size = vec2(textureSize(woodland_art, 0));
	vec4 distance_scene = strip(distance_art, UV - vec2(0.18, 0.0), 0.0, 1.0, 0.11,
		distant_size.x / distant_size.y, view_aspect, 1.0);
	vec4 woodland = strip(woodland_art, UV - vec2(0.64, 0.0), 0.21, 1.0, 0.43,
		woodland_size.x / (woodland_size.y * woodland_bottom) * 1.12, view_aspect, woodland_bottom);
	COLOR = vec4(mix(distance_scene.rgb, woodland.rgb, woodland.a), 1.0);
}

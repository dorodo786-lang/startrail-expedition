shader_type canvas_item;
render_mode unshaded;

uniform sampler2D foliage : source_color, filter_linear_mipmap, repeat_disable;
uniform float travel;
uniform float camera_width = 12.35;
uniform float viewport_fraction = 0.28;
uniform float foreground_height : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	if (foreground_height <= 0.0 || UV.y < 1.0 - foreground_height) {
		discard;
	}
	vec2 foliage_size = vec2(textureSize(foliage, 0));
	float tile_width = (foliage_size.x / foliage_size.y) * viewport_fraction * SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y;
	float offset = (UV.x + travel * 1.06 / camera_width) / tile_width + 0.71;
	float mirrored = 1.0 - abs(mod(offset, 2.0) - 1.0);
	float down = 1.0 - (1.0 - UV.y) / foreground_height;
	COLOR = texture(foliage, vec2(mirrored, down));
}

shader_type canvas_item;
render_mode unshaded;

uniform sampler2D stage_art : source_color, filter_linear_mipmap, repeat_disable;
uniform float travel;
uniform float hud_road_shift = 0.0;
uniform float camera_width = 24.0;

void fragment() {
	vec2 art_size = vec2(textureSize(stage_art, 0));
	float art_aspect = art_size.x / art_size.y;
	float view_aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	// Keep the grass lip aligned with the combatants while the map travels left.
	float zoom = max(1.34, view_aspect / art_aspect);
	vec2 span = vec2(view_aspect / art_aspect, 1.0) / zoom;
	float scroll = travel * 0.72 / camera_width * span.x;
	vec2 art_uv = (UV - vec2(0.5, 0.77 + hud_road_shift)) * span + vec2(0.5 + scroll, 0.59);
	vec2 tex_dx = dFdx(art_uv);
	vec2 tex_dy = dFdy(art_uv);
	// Blend only the adjoining edge strips; no mirrored trees or wrap jump.
	float x = mod(art_uv.x, 0.92);
	vec4 scene = textureGrad(stage_art, vec2(x + 0.08, art_uv.y), tex_dx, tex_dy);
	if (x > 0.84) {
		vec4 next = textureGrad(stage_art, vec2(x - 0.84, art_uv.y), tex_dx, tex_dy);
		scene = mix(scene, next, smoothstep(0.84, 0.92, x));
	}
	COLOR = scene;
}

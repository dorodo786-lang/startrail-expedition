shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 tint : source_color = vec4(1.0);
uniform float opacity = 0.8;
uniform float phase = 0.0;
uniform sampler2D flow_map : source_color, repeat_enable, filter_linear_mipmap;

void fragment() {
	float height_fade = smoothstep(0.02, 0.22, UV.y) * (1.0 - smoothstep(0.38, 0.96, UV.y));
	vec2 flow_uv = vec2(UV.y * 1.32 + phase * 0.68, UV.x * 2.0 + UV.y * 0.47 + phase * 0.21);
	vec3 detail = texture(flow_map, flow_uv).rgb;
	float luminance = max(max(detail.r, detail.g), detail.b);
	float flow = smoothstep(0.025, 0.78, luminance);
	ALBEDO = mix(tint.rgb * 0.63, detail, 0.60);
	EMISSION = mix(tint.rgb, vec3(1.0), flow * 0.52) * 1.10;
	vec2 to_edge = min(SCREEN_UV, vec2(1.0) - SCREEN_UV);
	float frame_fade = smoothstep(0.0, 0.025, min(to_edge.x, to_edge.y));
	ALPHA = height_fade * flow * opacity * frame_fade;
}

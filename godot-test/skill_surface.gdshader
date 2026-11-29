shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform sampler2D flow_map : source_color, repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float opacity = 0.8;
uniform float phase = 0.0;
uniform vec2 texture_scale = vec2(1.0);
uniform bool radial = false;

void fragment() {
	float soft_edge = smoothstep(0.0, 0.17, UV.x) * (1.0 - smoothstep(0.78, 1.0, UV.x));
	soft_edge *= smoothstep(0.0, 0.31, UV.y) * (1.0 - smoothstep(0.53, 1.0, UV.y));
	float rim = 0.0;
	if (radial) {
		float radius = length((UV - vec2(0.5)) * 2.0);
		soft_edge = 1.0 - smoothstep(0.76, 1.0, radius);
		rim = smoothstep(0.25, 0.86, radius) * 0.25;
	}
	vec2 flow_uv = UV * texture_scale - vec2(phase * 0.72, phase * 0.23);
	vec3 detail = texture(flow_map, flow_uv).rgb;
	float light = max(max(detail.r, detail.g), detail.b);
	float streak = smoothstep(0.025, 0.72, light);
	vec3 edge_color = mix(tint.rgb * 0.62, detail, 0.55);
	vec3 core_color = mix(edge_color, vec3(1.0, 0.97, 0.94), streak * 0.60);
	ALBEDO = core_color;
	EMISSION = core_color * streak * 0.40;
	vec2 to_edge = min(SCREEN_UV, vec2(1.0) - SCREEN_UV);
	float frame_fade = smoothstep(0.0, 0.025, min(to_edge.x, to_edge.y));
	ALPHA = opacity * soft_edge * (0.035 + smoothstep(0.023, 0.51, light) * (0.78 + rim)) * frame_fade;
}

shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform sampler2D flow_map : source_color, repeat_enable, filter_linear;
uniform vec4 tint : source_color = vec4(1.0);
uniform float opacity = 0.85;
uniform float phase = 0.0;
uniform float roll = 0.0;
uniform float curl = 0.5;
uniform bool projectile = false;

void vertex() {
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	float c = cos(roll);
	float s = sin(roll);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4((right * c + up * s) * length(MODEL_MATRIX[0].xyz), 0.0),
		vec4((up * c - right * s) * length(MODEL_MATRIX[1].xyz), 0.0),
		INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float along = UV.x;
	float bend = curl * (0.28 * sin(along * PI) - 0.11 * along);
	float center = 0.5 - bend;
	float width = mix(0.07, 0.43, smoothstep(0.06, 0.80, along));
	float cross_flow = abs(UV.y - center) / width;
	float shape = (1.0 - smoothstep(0.14, 0.95, cross_flow));
	shape *= smoothstep(0.01, 0.23, along) * (1.0 - smoothstep(0.80, 0.99, along));
	vec2 flow_uv = vec2(along * 1.02 - phase * 0.55, UV.y * 0.90 + phase * 0.13);
	vec3 detail = texture(flow_map, flow_uv).rgb;
	float light = max(max(detail.r, detail.g), detail.b);
	float hot = smoothstep(0.14, 0.84, light);
	vec3 pigment = mix(tint.rgb * 0.49, detail * 0.63 + tint.rgb * 0.36, hot);
	vec3 color = mix(pigment, vec3(1.0, 0.96, 0.94), hot * shape * 0.69);
	float core = 0.0;
	float alpha = shape * (0.06 + smoothstep(0.006, 0.34, light) * 0.94);
	if (projectile) {
		float head = 1.0 - smoothstep(0.17, 1.0, length(vec2((along - 0.78) / 0.19, (UV.y - center) / 0.38)));
		float trail = smoothstep(0.07, 0.47, along) * (1.0 - smoothstep(0.75, 0.94, along));
		float filament = (1.0 - smoothstep(0.13, 0.52, cross_flow)) * trail;
		core = max(head, filament * (0.80 + 0.20 * hot));
		color = mix(mix(tint.rgb * 0.93, color, 0.43), vec3(1.0, 0.98, 0.96), smoothstep(0.28, 0.90, core));
		alpha = max(alpha * (0.84 + 0.16 * trail), max(shape * trail * 0.55, core));
	}
	ALBEDO = color;
	EMISSION = color * (hot * 0.46 + core * 0.61);
	vec2 to_edge = min(SCREEN_UV, vec2(1.0) - SCREEN_UV);
	float frame_fade = smoothstep(0.0, 0.025, min(to_edge.x, to_edge.y));
	ALPHA = alpha * opacity * frame_fade;
}

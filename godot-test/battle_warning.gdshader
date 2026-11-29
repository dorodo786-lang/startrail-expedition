shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D wisps : source_color, repeat_enable, filter_linear_mipmap;
uniform float intensity = 0.0;

void fragment() {
	float feather = pow(max(0.0, sin(UV.y * PI)), 1.8);
	vec3 texture_color = texture(wisps, vec2(UV.x * 3.0 - intensity * 0.32, UV.y * 0.75)).rgb;
	float heat = max(max(texture_color.r, texture_color.g), texture_color.b);
	float embers = smoothstep(0.16, 0.78, heat);
	vec3 warning = mix(vec3(0.64, 0.095, 0.038), vec3(1.0, 0.65, 0.38), embers);
	ALBEDO = warning;
	EMISSION = warning * embers * intensity * 0.25;
	ALPHA = feather * (0.37 + embers * 0.63) * (0.50 + intensity * 0.44);
}

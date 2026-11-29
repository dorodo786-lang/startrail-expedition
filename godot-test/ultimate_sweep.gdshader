shader_type canvas_item;
render_mode unshaded;

uniform sampler2D flow_map : source_color, repeat_enable, filter_linear_mipmap;
uniform vec4 accent : source_color = vec4(1.0);
uniform float progress;
uniform float reveal;
uniform float band_lift = 0.0;

void fragment() {
	float cross_section = UV.y + band_lift + (UV.x - 0.5) * 0.085;
	float top = 0.303;
	float bottom = 0.554;
	float band = smoothstep(top - 0.010, top, cross_section)
		* (1.0 - smoothstep(bottom, bottom + 0.012, cross_section));
	band *= 1.0 - smoothstep(reveal * 1.13, reveal * 1.13 + 0.13, UV.x);
	float center = (cross_section - top) / (bottom - top);
	vec3 ink = texture(flow_map, vec2(UV.x * 1.45 + progress * 0.94, center * 0.73)).rgb;
	float texture_light = max(max(ink.r, ink.g), ink.b);
	float highlights = smoothstep(0.30, 0.94, texture_light);
	float portrait_glow = 1.0 - smoothstep(0.0, 0.54, distance(vec2(UV.x, center * 0.35), vec2(0.24, 0.16)));
	float seams = 1.0 - smoothstep(0.001, 0.006, min(abs(cross_section - top), abs(cross_section - bottom)));
	float flash = 1.0 - smoothstep(0.0, 0.22, progress);
	vec3 background = vec3(0.050, 0.065, 0.103);
	vec3 ribbon = background + accent.rgb * (0.14 + portrait_glow * 0.30);
	ribbon += ink * (0.15 + portrait_glow * 0.13);
	ribbon += accent.rgb * highlights * (0.14 + flash * 0.22);
	ribbon = mix(ribbon, background, smoothstep(0.42, 0.78, UV.x) * 0.44);
	ribbon += accent.rgb * seams * 0.58;
	float dim = 0.23 - band_lift;
	COLOR = vec4(mix(background, ribbon, band), mix(dim, 0.96, band)) * COLOR;
}

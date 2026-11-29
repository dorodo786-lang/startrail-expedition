shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;

void fragment() {
	float radius = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(0.19, 0.14, 0.12);
	ALPHA = (1.0 - smoothstep(0.14, 1.0, radius)) * 0.46;
}

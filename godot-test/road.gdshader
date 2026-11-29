shader_type spatial;
render_mode unshaded, depth_prepass_alpha;

uniform float travel;
uniform float horizon_fraction = 0.33;
uniform sampler2D road_texture : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 soil : source_color = vec4(0.81, 0.80, 0.75, 1.0);
uniform vec4 moss : source_color = vec4(0.49, 0.70, 0.49, 1.0);
uniform vec4 shaded_moss : source_color = vec4(0.35, 0.55, 0.47, 1.0);
uniform vec4 canopy_shadow : source_color = vec4(0.46, 0.56, 0.64, 1.0);
uniform vec4 filtered_sunlight : source_color = vec4(1.0, 0.95, 0.79, 1.0);
varying vec2 ground_uv;

void vertex() {
	ground_uv = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float ground_coverage = smoothstep(horizon_fraction * 0.91, horizon_fraction, SCREEN_UV.y);
	if (ground_coverage <= 0.0) {
		discard;
	}
	float path_z = ground_uv.y - travel;
	float lane = ground_uv.x;
	vec2 path_uv = vec2(path_z, lane);
	vec3 grain = texture(road_texture, path_uv / 8.2).rgb;
	float grain_tone = dot(grain, vec3(0.2126, 0.7152, 0.0722));
	float edge = 0.37 * sin(path_z * 0.54) + 0.19 * sin(path_z * 1.43 + sign(lane));
	float shoulder = smoothstep(7.8, 10.5, abs(lane) + edge + (grain_tone - 0.40) * 2.1);
	vec3 path_color = mix(soil.rgb, grain, 0.82);
	float depth = smoothstep(5.0, 14.0, abs(lane));
	float moss_light = 0.81 + grain_tone * 0.38;
	vec3 verge = mix(moss.rgb, shaded_moss.rgb, depth) * moss_light;
	float canopy = sin(dot(path_uv, vec2(0.64, -0.40))) * cos(dot(path_uv, vec2(0.40, 0.68)));
	canopy += 0.30 * sin(dot(path_uv, vec2(-1.42, 0.87)));
	float shade = smoothstep(0.18, 0.72, canopy);
	float far_shade = 1.0 - smoothstep(-12.0, -3.5, lane);
	vec3 ground_color = mix(path_color, verge, shoulder);
	ground_color = mix(ground_color, canopy_shadow.rgb, shade * 0.12 + far_shade * 0.08);
	float leaf_breakup = sin(dot(path_uv, vec2(2.06, 1.25))) * sin(dot(path_uv, vec2(0.91, -2.18)));
	float sun_patches = smoothstep(0.29, 0.73, -canopy + leaf_breakup * 0.23);
	ALBEDO = mix(ground_color, filtered_sunlight.rgb, sun_patches * mix(0.28, 0.16, shoulder));
	ALPHA = ground_coverage;
}

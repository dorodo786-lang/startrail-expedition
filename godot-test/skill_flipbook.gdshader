shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform sampler2D flipbook : source_color, repeat_disable, filter_linear;
uniform float progress = 0.0;
uniform float opacity = 1.0;
uniform float roll = 0.0;

void vertex() {
	// Face the camera while keeping the burst at a real point in the 3D world.
	vec3 world_scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	float c = cos(roll);
	float s = sin(roll);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4((right * c + up * s) * world_scale.x, 0.0),
		vec4((up * c - right * s) * world_scale.y, 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * world_scale.z, 0.0),
		MODEL_MATRIX[3]);
}

vec3 frame_at(vec2 uv, float frame) {
	vec2 cell = vec2(mod(frame, 4.0), floor(frame * 0.25));
	vec2 half_texel = vec2(0.5) / vec2(textureSize(flipbook, 0));
	vec2 cell_uv = clamp((cell + uv) / vec2(4.0, 2.0), cell / vec2(4.0, 2.0) + half_texel, (cell + 1.0) / vec2(4.0, 2.0) - half_texel);
	return texture(flipbook, cell_uv).rgb;
}

void fragment() {
	float frame = clamp(progress * 8.0, 0.0, 7.0);
	vec3 ink = mix(frame_at(UV, floor(frame)), frame_at(UV, min(floor(frame) + 1.0, 7.0)), smoothstep(0.25, 0.85, fract(frame)));
	float luminance = max(max(ink.r, ink.g), ink.b);
	vec3 pigment = ink / max(luminance, 0.16);
	ALBEDO = mix(pigment * 0.71, ink, smoothstep(0.23, 0.95, luminance));
	EMISSION = ink * 0.59;
	ALPHA = smoothstep(0.012, 0.50, luminance) * (1.0 - smoothstep(0.81, 1.0, progress)) * opacity;
}

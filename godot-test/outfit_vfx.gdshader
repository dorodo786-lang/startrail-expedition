shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 tint : source_color = vec4(1.0);
uniform float opacity = 1.0;
uniform float phase = 0.0;
uniform float roll = 0.0;
uniform int shape = 0;
uniform bool face_camera = true;

void vertex() {
	if (face_camera) {
		vec3 right = INV_VIEW_MATRIX[0].xyz;
		vec3 up = INV_VIEW_MATRIX[1].xyz;
		float c = cos(roll);
		float s = sin(roll);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			vec4((right*c + up*s) * length(MODEL_MATRIX[0].xyz), 0.0),
			vec4((up*c - right*s) * length(MODEL_MATRIX[1].xyz), 0.0),
			INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	}
}

float stroke(float distance, float width) {
	return 1.0 - smoothstep(width, width + max(fwidth(distance), 0.004), abs(distance));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x) + roll + phase * 0.34;
	float ink = 0.0;
	if (shape == 0) {
		// Four tapered points, with a small warm core rather than a solid disc.
		float diamond = pow(abs(p.x), 0.55) + pow(abs(p.y), 0.55);
		ink = (1.0 - smoothstep(0.25, 1.0, diamond)) + exp(-r * 12.0) * 0.25;
	} else if (shape == 1) {
		float rings = stroke(r - 0.84, 0.008) + stroke(r - 0.72, 0.006) * 0.55;
		float dashes = stroke(r - 0.78, 0.025) * smoothstep(0.85, 0.95, cos(a * 24.0));
		float gems = stroke(r - 0.84, 0.065) * pow(max(0.0, cos(a * 8.0)), 36.0);
		float inner = stroke(r - (0.36 + 0.16 * cos(a * 5.0)), 0.008) * 0.65;
		ink = rings + dashes + gems + inner;
	} else if (shape == 2) {
		float rays = pow(max(0.0, cos(a * 12.0)), 30.0);
		ink = rays * smoothstep(0.16, 0.33, r) * (1.0 - smoothstep(0.50, 0.98, r));
		ink += stroke(r - 0.69, 0.008) * 0.42;
	} else {
		// A curved feather / petal with a bright central vein.
		float axis = p.x + 0.25 * p.y * p.y;
		float width = 0.27 * max(0.0, 1.0 - p.y * p.y);
		ink = (1.0 - smoothstep(width * 0.25, max(0.01, width), abs(axis))) * (1.0 - smoothstep(0.65, 0.98, abs(p.y)));
	}
	vec3 color = mix(tint.rgb, vec3(1.0, 0.97, 0.91), clamp(ink * 0.35, 0.0, 0.48));
	ALBEDO = color;
	EMISSION = color * 0.65;
	vec2 edge = min(SCREEN_UV, vec2(1.0) - SCREEN_UV);
	ALPHA = clamp(ink, 0.0, 1.0) * opacity * (1.0 - smoothstep(0.96, 1.0, r)) * smoothstep(0.0, 0.015, min(edge.x, edge.y));
}

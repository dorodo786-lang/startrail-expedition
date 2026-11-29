shader_type canvas_item;
render_mode unshaded;

uniform vec4 accent : source_color = vec4(1.0);
uniform vec2 focus = vec2(0.5);
uniform float aspect = 1.0;
uniform float progress = 0.0;

void fragment() {
	vec2 field = vec2((UV.x - 0.5) * aspect, UV.y - 0.5);
	vec2 from_hit = vec2((UV.x - focus.x) * aspect, UV.y - focus.y);
	float distance_to_hit = length(from_hit);
	float bloom = (1.0 - smoothstep(0.04, 0.50, distance_to_hit)) * (1.0 - smoothstep(0.0, 0.25, progress));
	float crest = mix(0.05, 0.89, 1.0 - pow(1.0 - progress, 2.0));
	float distance_to_crest = (distance_to_hit - crest) / (0.065 + progress * 0.055);
	float ripple = exp(-distance_to_crest * distance_to_crest);
	float direction = atan(from_hit.y, from_hit.x + 0.00001);
	float streaks = 0.46 + 0.36 * pow(0.5 + 0.5 * sin(direction * 11.0 + 0.45), 4.0);
	float edge = smoothstep(0.34, 0.70, length(field));
	float envelope = smoothstep(0.0, 0.09, progress) * (1.0 - smoothstep(0.13, 1.0, progress));
	float rim = edge * (0.16 + ripple * 0.24) * streaks * envelope;
	vec3 tint = mix(accent.rgb, vec3(1.0, 0.98, 0.96), bloom * 0.7 + ripple * 0.15);
	COLOR = vec4(tint, bloom * 0.12 + rim + ripple * streaks * envelope * 0.16);
}

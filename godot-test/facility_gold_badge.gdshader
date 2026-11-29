shader_type canvas_item;
// Clip away the surrounding ribbon paper while retaining the existing painted capsule.
void fragment() {
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE - vec2(1074.0, 143.0);
	vec2 q = abs(pixel - vec2(165.0, 52.0)) - vec2(114.0, 0.0);
	float edge = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - 50.0;
	COLOR.a *= 1.0 - smoothstep(-0.7, 0.7, edge);
}

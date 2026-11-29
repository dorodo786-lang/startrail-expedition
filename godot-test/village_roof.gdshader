shader_type spatial;
uniform vec4 tint : source_color = vec4(0.30, 0.42, 0.43, 1.0);
uniform vec2 tiles = vec2(12.0, 16.0);
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
    vec2 p = UV * tiles;
    p.x += mod(floor(p.y), 2.0) * 0.5;
    vec2 f = fract(p);
    float border = smoothstep(0.025, 0.11, min(f.x, 1.0-f.x));
    float overlap = smoothstep(0.03, 0.18, f.y);
    ALBEDO = tint.rgb * (0.82 + hash(floor(p)) * 0.24) * mix(0.53, 1.0, border * overlap);
    ROUGHNESS = 0.88;
}

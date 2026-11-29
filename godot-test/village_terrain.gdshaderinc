// One coherent painted palette: sunny clover / cool moss / bank / pebbles.
uniform sampler2D terrain_atlas : source_color, repeat_disable, filter_linear_mipmap_anisotropic;

float terrain_creek_center(float z) {
    // Match the bank mesh's 0.25-unit segments so its rim and the ground cut
    // meet exactly, including between vertices, with no sky-visible cracks.
    float segment = (z + 30.0) * 4.0;
    float start = floor(segment) * 0.25 - 30.0;
    float a = 45.0 + 0.65 * sin((start - 2.5) * 0.13);
    float b = 45.0 + 0.65 * sin((start + 0.25 - 2.5) * 0.13);
    return mix(a, b, fract(segment));
}

float terrain_hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float terrain_noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(terrain_hash(i), terrain_hash(i + vec2(1, 0)), f.x),
        mix(terrain_hash(i + vec2(0, 1)), terrain_hash(i + vec2(1, 1)), f.x), f.y);
}
vec3 terrain_tile(vec2 p, vec2 quadrant) {
    // Keep mip derivatives continuous across wrapping and inset atlas edges.
    vec2 uv = (quadrant + vec2(0.006) + fract(p) * 0.988) * 0.5;
    return textureGrad(terrain_atlas, uv, dFdx(p) * 0.494, dFdy(p) * 0.494).rgb;
}
vec3 terrain_paint(vec2 p, vec2 quadrant) {
    vec3 a = terrain_tile(p, quadrant);
    vec3 b = terrain_tile(vec2(-p.y, p.x) * 0.83 + vec2(0.37, 0.61), quadrant);
    float patch = smoothstep(0.24, 0.76, terrain_noise(p * 1.17 + quadrant * 7.3));
    return mix(a, b, patch);
}
float terrain_patch(vec2 p, vec2 center, vec2 radius) {
    float edge = length((p - center) / radius);
    return 1.0 - smoothstep(0.45, 1.0, edge + (terrain_noise(p * 0.73) - 0.5) * 0.22);
}

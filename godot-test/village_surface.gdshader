shader_type spatial;
uniform vec4 tint : source_color = vec4(1.0);
uniform float glow = 0.0;
uniform int pattern = 0;
varying vec3 world;
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
    vec3 pixel = floor(world * 28.0);
    float grain = hash(pixel);
    float broad = hash(floor(world * 2.4));
    float tone = 0.91 + grain * 0.13 + broad * 0.06;
    if (pattern == 1) {
        // Small irregular leaves break up the rounded canopy silhouettes.
        float leaf = hash(floor(world * vec3(12.0, 8.0, 12.0)));
        tone = 0.79 + leaf * 0.31 + grain * 0.10;
    } else if (pattern == 2) {
        float stripe = sin(world.y * 3.0 + sin(world.x * 35.0 + world.z * 23.0) * 2.0);
        tone = 0.86 + smoothstep(-0.7, 0.6, stripe) * 0.14 + grain * 0.09;
    } else if (pattern == 3) {
        float patch = sin(world.x * 0.8 + sin(world.z * 0.9)) * sin(world.z * 0.7);
        tone = 0.87 + patch * 0.09 + grain * 0.16;
    }
    ALBEDO = tint.rgb * tone;
    ROUGHNESS = 0.90;
    EMISSION = tint.rgb * glow;
}

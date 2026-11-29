shader_type spatial;
uniform vec4 water_color : source_color = vec4(0.13, 0.49, 0.48, 1.0);
uniform bool stream = false;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
    vec2 p = (UV - 0.5) * 20.0;
    if (stream) { p = world.xz * 1.6 + vec2(TIME * 0.13, 0.0); }
    float rings = sin(length(p) * 7.0 - TIME * 2.8);
    float ripples = sin(p.x * 2.4 + TIME) * cos(p.y * 2.7 - TIME * 0.7);
    float surface = stream ? sin(p.y * 5.0 + sin(p.x * 0.6 - TIME * 0.5) * 1.1) : rings * 0.5 + ripples * 0.5;
    ALBEDO = water_color.rgb + vec3(0.10, 0.17, 0.14) * smoothstep(stream ? 0.92 : 0.5, 1.0, surface);
    ROUGHNESS = 0.23;
    METALLIC = 0.25;
    NORMAL_MAP = normalize(vec3(ripples * 0.10, rings * 0.08, 1.0)) * 0.5 + 0.5;
}

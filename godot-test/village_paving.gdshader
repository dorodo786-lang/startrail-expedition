shader_type spatial;
render_mode diffuse_burley;
uniform vec4 stone : source_color = vec4(0.59, 0.60, 0.53, 1.0);
uniform vec4 grout : source_color = vec4(0.41, 0.46, 0.39, 1.0);
uniform float scale = 2.1;
varying vec3 world;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
    vec2 p = world.xz * scale;
    p.x += mod(floor(p.y), 2.0) * 0.5;
    vec2 cell = floor(p);
    vec2 local = fract(p);
    float edge = min(min(local.x, 1.0-local.x), min(local.y, 1.0-local.y));
    float bevel = smoothstep(0.025, 0.10, edge);
    float variation = hash(cell);
    vec3 tile = stone.rgb * (0.82 + variation * 0.29);
    tile += vec3(0.035, 0.022, -0.005) * hash(cell + 19.0);
    float grain = hash(floor(world.xz * 65.0));
    ALBEDO = mix(grout.rgb, tile, bevel) * (0.96 + grain * 0.08);
    ROUGHNESS = 0.87;
    NORMAL_MAP = normalize(vec3((0.5-local.x) * (1.0-bevel)*0.22, (0.5-local.y) * (1.0-bevel)*0.22, 1.0)) * 0.5 + 0.5;
}

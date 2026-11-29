shader_type spatial;
render_mode specular_disabled;
#include "res://village_terrain.gdshaderinc"
uniform bool rock = false;
uniform vec3 tint : source_color = vec3(1.0);
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
    vec3 color = terrain_paint(world.xz / 3.8, vec2(0, 1));
    if (rock) {
        vec3 pebble = terrain_tile((world.xz + world.y * 0.4) / 2.4, vec2(1, 1));
        color = mix(vec3(0.72, 0.75, 0.67), pebble, 0.62);
        float moss = smoothstep(0.10, 0.43, world.y) * smoothstep(0.33, 0.65, terrain_noise(world.xz * 3.0));
        color = mix(color, terrain_tile(world.xz / 2.0, vec2(0, 0)), moss * 0.80);
    }
    color *= tint;
    ALBEDO = color * 0.34;
    EMISSION = color * 0.66;
    ROUGHNESS = 0.95;
}

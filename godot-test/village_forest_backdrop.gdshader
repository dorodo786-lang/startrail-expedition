shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D illustration : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
    // A 3:1 panorama occupies 66 x 22 world units. Mirror beyond its edges
    // instead of stretching the final texel into horizontal bands.
    float u = 1.0 - abs(mod(0.5 + world.x / 66.0, 2.0) - 1.0);
    float v = 1.0 - (world.y - 0.14) / 22.0;
    vec3 art = texture(illustration, vec2(u, clamp(v, 0.0, 1.0))).rgb;
    vec3 blue = texture(illustration, vec2(0.50, 0.005)).rgb;
    ALBEDO = mix(blue, art, smoothstep(0.0, 0.10, v));
}

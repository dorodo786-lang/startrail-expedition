shader_type spatial;
render_mode specular_disabled, cull_back;
uniform sampler2D masonry : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 stone_tint : source_color = vec4(1.0);
varying vec3 world;
varying vec3 face_normal;
void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    face_normal = NORMAL;
}
void fragment() {
    vec3 n = abs(face_normal);
    vec2 uv = n.y > 0.5 ? world.xz : (n.x > 0.5 ? world.zy : world.xy);
    vec3 painted_stone = texture(masonry, uv / 2.0).rgb * stone_tint.rgb;
    ALBEDO = painted_stone * 0.55;
    EMISSION = painted_stone * 0.45;
    ROUGHNESS = 1.0;
}

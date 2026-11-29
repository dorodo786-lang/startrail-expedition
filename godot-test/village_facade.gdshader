shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, blend_mix, depth_prepass_alpha;
uniform sampler2D illustration : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform float visibility : hint_range(0.0, 1.0) = 1.0;
void fragment() {
    vec4 art = texture(illustration, UV);
    if (art.a < 0.02) { discard; }
    ALBEDO = art.rgb;
    ALPHA = art.a * visibility;
}

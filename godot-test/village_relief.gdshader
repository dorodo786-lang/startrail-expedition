shader_type spatial;
render_mode cull_disabled, fog_disabled, blend_mix, depth_prepass_alpha, specular_disabled;
uniform sampler2D illustration : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform float visibility : hint_range(0.0, 1.0) = 1.0;
uniform float painted_light : hint_range(0.0, 1.0) = 0.66;
void fragment() {
    vec4 art = texture(illustration, UV);
    if (art.a < 0.02) { discard; }
    ALBEDO = art.rgb * (1.0 - painted_light);
    EMISSION = art.rgb * painted_light;
    ROUGHNESS = 1.0;
    ALPHA = art.a * visibility;
}

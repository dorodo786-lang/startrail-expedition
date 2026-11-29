shader_type spatial;
render_mode cull_disabled, fog_disabled, blend_mix, depth_prepass_alpha, specular_disabled;
uniform sampler2D material_art : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform float visibility : hint_range(0.0, 1.0) = 1.0;
void fragment() {
    vec3 color = texture(material_art, UV).rgb * tint.rgb;
    ALBEDO = color * 0.65;
    EMISSION = color * 0.35;
    ROUGHNESS = 1.0;
    ALPHA = visibility;
}

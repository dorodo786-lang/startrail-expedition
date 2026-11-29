shader_type spatial;
render_mode specular_disabled, cull_back;

uniform sampler2D timber_art : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 timber_tint : source_color = vec4(1.0);

void fragment() {
    vec3 paint = texture(timber_art, UV).rgb * timber_tint.rgb;
    float value = dot(paint, vec3(0.299, 0.587, 0.114));
    paint = mix(vec3(value), paint, 0.68);
    // Keep painted grain readable alongside the village's illustrated facades.
    ALBEDO = paint * 0.75;
    EMISSION = paint * 0.25;
    ROUGHNESS = 0.92;
}

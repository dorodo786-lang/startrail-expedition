shader_type sky;
render_mode disable_fog;
uniform sampler2D sky_art : source_color, repeat_disable, filter_linear_mipmap;
void sky() {
    float u = 1.0 - abs(mod(0.5 + EYEDIR.x * 0.70, 2.0) - 1.0);
    vec2 uv = vec2(u, mix(0.17, 0.0, clamp(EYEDIR.y * 2.5, 0.0, 1.0)));
    COLOR = texture(sky_art, uv).rgb;
}

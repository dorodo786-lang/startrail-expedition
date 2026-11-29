shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D clusters : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec2 quadrant = vec2(0.0);
uniform bool flipped = false;
void fragment() {
    vec2 uv = UV;
    if (flipped) { uv.x = 1.0 - uv.x; }
    vec4 art = texture(clusters, (quadrant + clamp(uv, vec2(.004), vec2(.996))) * .5);
    if (art.a < .38) { discard; }
    ALBEDO = art.rgb;
}

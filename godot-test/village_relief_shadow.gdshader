shader_type spatial;
render_mode cull_disabled;
uniform sampler2D illustration : repeat_disable, filter_linear_mipmap;
void fragment() {
    ALPHA = texture(illustration, UV).a;
    ALPHA_SCISSOR_THRESHOLD = 0.35;
}

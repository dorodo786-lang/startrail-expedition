shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_prepass_alpha;

uniform sampler2D west_art : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D plaza_art : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D east_art : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
varying vec3 world;

void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
    // Original pixels are sampled directly. No regenerated or recolored facades.
    float height = world.y - 0.14;
    vec2 west_uv = vec2((world.x + 45.0) / 34.0, 0.72 - height / (34.0 * 683.0 / 2048.0));
    vec2 plaza_uv = vec2((world.x + 11.0) / 22.0, 0.585 - height / (22.0 * 1024.0 / 1536.0));
    vec2 east_uv = vec2((world.x - 11.0) / 34.0, 0.74 - height / (34.0 * 683.0 / 2048.0));
    vec4 west = vec4(texture(west_art, clamp(west_uv, vec2(0.0), vec2(1.0))).rgb, 1.0);
    vec4 plaza = vec4(texture(plaza_art, clamp(plaza_uv, vec2(0.0), vec2(1.0))).rgb, 1.0);
    vec4 east = vec4(texture(east_art, clamp(east_uv, vec2(0.0), vec2(1.0))).rgb, 1.0);
    // Fade the upper sky margin into a blue sampled from the original artwork.
    // The fade begins inside the canvas so cropped clouds never form vertical streaks.
    vec3 sky_blue = texture(west_art, vec2(0.50, 0.005)).rgb;
    west.rgb = mix(sky_blue, west.rgb, smoothstep(0.0, 0.10, west_uv.y));
    plaza.rgb = mix(sky_blue, plaza.rgb, smoothstep(0.0, 0.10, plaza_uv.y));
    east.rgb = mix(sky_blue, east.rgb, smoothstep(0.0, 0.10, east_uv.y));
    vec4 art = mix(west, plaza, smoothstep(-12.0, -10.0, world.x));
    art = mix(art, east, smoothstep(10.0, 12.0, world.x));
    // Outside the walkable town, reuse the original garden foliage as overscan.
    // This keeps the party visible at wide-screen corners without stretching edge pixels.
    float border_u = 0.51 + (1.0 - abs(fract((abs(world.x) - 44.0) / 13.6) * 2.0 - 1.0)) * 0.19;
    vec3 border = texture(east_art, vec2(border_u, clamp(east_uv.y, 0.0, 1.0))).rgb;
    border = mix(sky_blue, border, smoothstep(0.0, 0.10, east_uv.y));
    art.rgb = mix(art.rgb, border, smoothstep(44.0, 45.0, abs(world.x)));
    ALBEDO = art.rgb;
    ALPHA = 1.0;
    ALPHA_SCISSOR_THRESHOLD = 0.03;
}

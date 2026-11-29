shader_type spatial;
render_mode specular_disabled, fog_disabled;
uniform sampler2D paving : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
#include "res://village_terrain.gdshaderinc"
uniform vec4 courts[12];
uniform vec4 approaches[12];
uniform vec4 garden_beds[16];
uniform bool creek_bank_surface = false;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float box_distance(vec2 p, vec2 center, vec2 half_size) {
    vec2 q=abs(p-center)-half_size;
    return length(max(q,vec2(0.0)))+min(max(q.x,q.y),0.0);
}
float rounded_path(vec2 p,vec2 center,vec2 half_size,float radius) {
    return box_distance(p,center,half_size-vec2(radius))-radius;
}
float join_path(float a,float b,float radius) {
    float h=max(radius-abs(a-b),0.0)/radius;
    return min(a,b)-h*h*radius*.25;
}
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float garden_noise(vec2 p) {
    vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.0-2.0*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment() {
    vec2 p=world.xz;
    // Open the painted ground above the lower flowing stream surface.
    float creek_x=terrain_creek_center(p.y);
    if(!creek_bank_surface && abs(p.x-creek_x)<2.7) { discard; }
    // Rounded joins keep the two-row circulation, while lawns form planted pockets.
    float d=(length((p-vec2(0.0,4.0))/vec2(7.4,5.8))-1.0)*5.8;
    float bend=.22*sin(p.x*.16);
    d=join_path(d,rounded_path(p,vec2(0.0,2.5+bend),vec2(33.5,1.9),.9),.65);
    d=join_path(d,rounded_path(p,vec2(0.0,-2.0),vec2(1.35,10.5),.8),.75);
    d=join_path(d,rounded_path(p,vec2(0.0,9.2),vec2(33.0,1.35),.9),.65);
    d=join_path(d,rounded_path(p,vec2(44.8,2.5),vec2(11.6,2.3),.8),.65);
    d=join_path(d,rounded_path(p,vec2(66.0,5.0),vec2(10.2,8.1),2.1),.7);
    d=join_path(d,rounded_path(p,vec2(66.0,-3.5),vec2(4.6,3.2),1.0),.7);
    for(int i=0;i<12;i++) {
        d=join_path(d,rounded_path(p,courts[i].xy,courts[i].zw,.55),.55);
        d=join_path(d,rounded_path(p,approaches[i].xy,approaches[i].zw,.7),.55);
    }
    float beds=1000.0;
    for(int i=0;i<16;i++) {
        vec4 bed=garden_beds[i];
        beds=min(beds,(length((p-bed.xy)/bed.zw)-1.0)*min(bed.z,bed.w));
    }
    d=max(d,-beds);
    float grain=garden_noise(p*3.7);
    float broad=garden_noise(p*.18);
    vec3 stone=texture(paving,p/6.5).rgb*vec3(1.02,1.01,.97);
    vec3 sunny = terrain_paint(p / 7.2, vec2(0, 0));
    vec3 cool_moss = terrain_paint(p / 6.4 + vec2(3.1, 1.7), vec2(1, 0));
    vec3 bank_paint = terrain_paint(p / 5.2, vec2(0, 1));
    // Designed lawn pockets, not a map-wide random tint on one repeated tile.
    float cool = terrain_patch(p, vec2(-31, -1), vec2(6, 5));
    cool = max(cool, terrain_patch(p, vec2(-8, -7), vec2(9, 4)));
    cool = max(cool, terrain_patch(p, vec2(28, 11), vec2(5, 4)) * 0.75);
    cool = max(cool, terrain_patch(p, vec2(38, -8), vec2(5, 9)));
    cool = max(cool, terrain_patch(p, vec2(53, -5), vec2(5, 9)));
    cool = max(cool, terrain_patch(p, vec2(75, 7), vec2(5, 8)) * 0.7);
    float bank_distance = abs(p.x - creek_x) - 2.7;
    float damp = (1.0 - smoothstep(0.25, 2.9, bank_distance + (grain - 0.5) * 0.65));
    // Small warm soil interruptions live at path shoulders and bridge approaches.
    float worn = (1.0 - smoothstep(0.15, 1.0, abs(d - 0.25))) * smoothstep(0.48, 0.75, garden_noise(p * 0.9 + 13.0));
    worn *= 0.45 + 0.45 * terrain_patch(p, vec2(39, 3), vec2(6, 5));
    vec3 grass = mix(sunny, cool_moss, max(cool * 0.72, smoothstep(.42, .78, broad) * .32));
    grass = mix(grass, bank_paint, clamp(max(damp * 0.84, worn * 0.60), 0.0, 1.0));
    // Open lawns stay luminous; shade changes hue gently instead of turning gray.
    float sun_pool = terrain_patch(p, vec2(-23, 5), vec2(7, 4));
    sun_pool = max(sun_pool, terrain_patch(p, vec2(16, 11), vec2(6, 3)));
    sun_pool = max(sun_pool, terrain_patch(p, vec2(36, 12), vec2(7, 8)));
    grass *= mix(vec3(0.88, 0.96, 1.0), vec3(0.99, 1.01, 0.95), max(broad * 0.7, sun_pool));
    float woodland=max(smoothstep(35.0,48.0,-p.x),smoothstep(80.0,92.0,p.x));
    woodland=max(woodland,smoothstep(16.0,30.0,abs(p.y)));
    grass=mix(grass, mix(grass,cool_moss,0.4)*vec3(.94,.98,1.01),woodland);
    float path=1.0-smoothstep(-.08,.12,d+(grain-.5)*.08);
    float border=1.0-smoothstep(.11,.23,abs(d+.08));
    float moss=(1.0-smoothstep(.16,.52,abs(d)))*smoothstep(.46,.8,grain)*.24;
    vec3 color=mix(grass,stone,path);
    // A narrow warm stone edge and broken moss join paving to planting.
    color=mix(color,stone*vec3(.83,.83,.75),border*.7);
    color=mix(color,grass*.88,moss);
    float bed_inside=1.0-smoothstep(-.25,.12,beds);
    color=mix(color,mix(grass,cool_moss,0.35)*vec3(.95,.99,.95),bed_inside*.65);
    vec2 plaza=p-vec2(0.0,4.0);
    float radial=length(plaza/vec2(6.8,5.2));
    float ring=1.0-smoothstep(.045,.095,abs(radial-1.0)*5.2);
    color=mix(color,stone*vec3(.77,.80,.74),ring*.68);
    float star_radius=1.05+.35*cos(8.0*atan(plaza.y,plaza.x));
    float star=1.0-smoothstep(-.03,.05,length(plaza)-star_radius);
    color=mix(color,stone*vec3(.83,.85,.77),star*.5);
    ALBEDO=color*.70;
    EMISSION=color*.30;
    ROUGHNESS=1.0;
}

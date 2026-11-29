shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://village_terrain.gdshaderinc"
varying vec3 world;
void vertex() { world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
    float center=terrain_creek_center(world.z);
    float bank=abs(world.x-center)/2.7;
    if(bank>1.02) { discard; }
    vec2 still = world.xz;
    vec2 flow = vec2(world.x-center, world.z-TIME*.68);
    // Painted pebbles stay fixed; only the light and water surface move.
    vec3 bed = terrain_paint(still/4.6, vec2(1,1));
    float shallows=smoothstep(.20,.98,bank);
    float pool=.5+.5*sin(world.z*.35+sin(world.x*.7));
    vec3 water=mix(vec3(.075,.43,.52),vec3(.24,.66,.65),shallows);
    water=mix(water,vec3(.14,.54,.64),pool*.24);
    vec3 color=mix(bed*vec3(.70,.94,1.03),water,.80-shallows*.20);
    float wave=sin(flow.y*3.9+sin(flow.x*3.8+flow.y*.30)*1.6);
    float broken=smoothstep(.42,.76,terrain_noise(flow*vec2(2.2,.95)));
    float ribbons=pow(max(0.0,wave),22.0)*broken;
    float light=sin(still.x*5.5+sin(still.y*3.2+TIME*.55))*sin(still.y*4.7-TIME*.4);
    float caustic=smoothstep(.58,.92,light)*(.08+.08*shallows);
    color+=vec3(.48,.66,.53)*caustic;
    color=mix(color,vec3(.80,.96,.94),ribbons*.48);
    float edge=smoothstep(.89,1.0,bank)*smoothstep(.35,.7,terrain_noise(flow*3.1));
    color=mix(color,vec3(.82,.96,.87),edge*.55);
    // Soft painted bridge shade anchors the crossing without making a dark trench.
    float bridge_shade=(1.0-smoothstep(1.5,2.8,abs(world.z-2.6)))*.10;
    color*=1.0-bridge_shade;
    ALBEDO=color*.58;
    EMISSION=color*.42;
    ROUGHNESS=.42;
}

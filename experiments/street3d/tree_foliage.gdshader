shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform float wind=0.0;
void vertex(){
 vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 float sway=sin(TIME*.85+world.x*.55+world.z*.4);
 VERTEX.x+=sway*(.008+wind*.025)*UV.y;
 VERTEX.z+=cos(TIME*.7+world.x*.4)*wind*.012*UV.y;
}
void fragment(){
 float vein=1.0-smoothstep(.025,.08,abs(UV.x-.5));
 ALBEDO=COLOR.rgb*(.88+.12*UV.y)+vec3(.018,.024,.007)*vein;
 ROUGHNESS=.93;
 SPECULAR=.08;
 BACKLIGHT=COLOR.rgb*.16;
}

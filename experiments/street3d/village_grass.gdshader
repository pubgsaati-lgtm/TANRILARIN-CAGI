shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform float snow=0.0;
uniform float wet=0.0;
varying float blade_height;
void vertex(){
 blade_height=UV.y;
 // Shader-only breeze; roots remain fixed and snow flattens the blades.
 vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 VERTEX.x+=sin(TIME*1.3+world.x*.7+world.z*.45)*.018*UV.y*UV.y*(1.0-snow);
 VERTEX.y*=1.0-snow*.70;
}
void fragment(){
 vec3 color=COLOR.rgb*mix(vec3(.48,.55,.38),vec3(1.12,1.08,.83),blade_height);
 ALBEDO=mix(color*(1.0-wet*.22),vec3(.78,.82,.86),snow);
 NORMAL=FRONT_FACING?NORMAL:-NORMAL;
 ROUGHNESS=mix(.94,.72,wet);
 SPECULAR=.12;
}

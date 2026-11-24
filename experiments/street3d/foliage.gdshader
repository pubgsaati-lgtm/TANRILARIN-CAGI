shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform bool grain=false;
uniform float wind=0.;
varying vec3 wp;
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 VERTEX.x+=sin(TIME*1.1+wp.x*.7+wp.z*.6)*.055*(1.+wind*5.)*UV.y;
}
void fragment(){
 vec2 p=fract(UV*vec2(3.,3.))*2.-1.;
 float leaf=1.-smoothstep(.63,.86,length(p*vec2(.85,1.3)));
 if(leaf<.5)discard;
 vec3 col=COLOR.rgb;
 float shade=.8+.2*(1.-abs(p.x));
 ALBEDO=col*shade;
 ROUGHNESS=.92;
 SPECULAR=.12;
 BACKLIGHT=col*.22;
}

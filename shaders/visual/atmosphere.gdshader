shader_type canvas_item;
render_mode unshaded;
uniform float fog_amount = 0.09;
uniform float flash = 0.0;
uniform vec2 drift = vec2(0.0);
// Continuous, domain-warped waves: no rectangular lattice or tile boundaries.
float mist(vec2 p) {
 p += vec2(sin(p.y*1.17+p.x*.31),cos(p.x*.93-p.y*.27))*.75;
 float a=sin(dot(p,vec2(.81,1.13)));
 float b=sin(dot(p,vec2(-1.37,.63))+1.9);
 float c=cos(dot(p,vec2(.47,-1.61))+3.1);
 return smoothstep(-1.6,1.6,a*.75+b*.55+c*.35);
}
void fragment(){
 vec2 p=UV*vec2(6.0,4.0)+drift;
 float cloud=mix(.22,.85,mist(p+vec2(TIME*.019,TIME*.007)));
 float edge=smoothstep(.30,.75,length((UV-.5)*vec2(1.0,.85)));
 vec3 col=mix(vec3(.62,.71,.72),vec3(.01,.025,.04),edge*.8);
 COLOR=vec4(mix(col,vec3(.8,.91,1.0),flash),clamp(cloud*fog_amount+flash*.5,0.0,.8));
}

shader_type canvas_item;
render_mode unshaded;
uniform float fog_amount = 0.09;
uniform float flash = 0.0;
uniform vec2 drift = vec2(0.0);
float hash(vec2 p) {return fract(sin(dot(p,vec2(17.15,43.71)))*4791.35);}
float noise(vec2 p) {
	vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
void fragment(){
	vec2 p=UV*vec2(6.0,4.0)+drift;
	float cloud=noise(p+vec2(TIME*.019,0.0))*.6+noise(p*2.4-vec2(TIME*.032,0.0))*.4;
	float edge=smoothstep(.30,.75,length((UV-.5)*vec2(1.0,.85)));
	vec3 col=mix(vec3(.62,.71,.72),vec3(0.01,.025,.04),edge*.8);
	COLOR=vec4(mix(col,vec3(.8,.91,1.0),flash),clamp(cloud*fog_amount+edge*.24+flash*.5,0.0,.8));
}

shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float snow=0.0;
uniform float wet=0.0;
varying vec3 world_pos;
float hash21(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){
 vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);
}
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec2 p=world_pos.xz;
 vec2 uv=p/3.4;
 float broad=noise2(p*.085);
 float patch=noise2(p*.31+vec2(9.2,4.7));
 float fine=noise2(p*1.7);
 // Cross rotated, incommensurate texture scales hide the square tile rhythm.
 vec2 rotated=mat2(vec2(.8,.6),vec2(-.6,.8))*uv;
 vec3 grass=mix(texture(grass_tex,uv).rgb,texture(grass_tex,rotated*.63+vec2(.37,.19)).rgb,.38);
 vec3 meadow=texture(meadow_tex,rotated*.79+vec2(.17,.53)).rgb;
 float meadow_mix=smoothstep(.30,.72,broad*.55+patch*.45);
 vec3 lawn=mix(grass,meadow,meadow_mix);
 vec3 earth=texture(dirt_tex,uv*.85).rgb;
 // Small exposed-soil pockets sit inside larger irregular growth patches.
 float bare=smoothstep(.62,.84,patch*.75+fine*.25)*.5;
 lawn=mix(lawn,earth,bare);
 lawn*=mix(vec3(.78,.84,.68),vec3(1.08,1.04,.91),broad);
 vec3 gravel=texture(gravel_tex,uv*1.65).rgb;
 vec3 soil=texture(soil_tex,uv).rgb;
 float edge=(fine-.5)*.20;
 float road=clamp(COLOR.r+edge*4.0*COLOR.r*(1.0-COLOR.r),0.0,1.0);
 float field=clamp(COLOR.g+edge*4.0*COLOR.g*(1.0-COLOR.g),0.0,1.0);
 float paving=clamp(COLOR.b+edge*4.0*COLOR.b*(1.0-COLOR.b),0.0,1.0);
 vec3 color=mix(lawn,soil,field);
 color=mix(color,mix(earth,gravel,.15),road);
 color=mix(color,mix(gravel,earth,.22),paving);
 float luminance=dot(color,vec3(.2126,.7152,.0722));
 color=mix(vec3(luminance),color,.73)*(.88+patch*.16);
 ALBEDO=mix(color*(1.0-wet*.19),vec3(.78,.82,.86),snow);
 AO=COLOR.a;
 AO_LIGHT_AFFECT=.35;
 ROUGHNESS=mix(.96,.62,wet);
 SPECULAR=.18;
}

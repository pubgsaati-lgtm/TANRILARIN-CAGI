shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float snow=0.0;
uniform float wet=0.0;
varying vec3 world_pos;
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec2 uv=world_pos.xz/3.8;
 vec3 grass=texture(grass_tex,uv).rgb;
 vec3 dirt=texture(dirt_tex,uv*.8).rgb;
 vec3 soil=texture(soil_tex,uv).rgb;
 float green=smoothstep(-.01,.075,COLOR.g-COLOR.r);
 float dark=smoothstep(.36,.22,COLOR.r);
 vec3 color=mix(mix(dirt,soil,dark),grass,green);
 float macro=texture(dirt_tex,uv*.107).r;
 color*=.83+macro*.3;
 float gray=dot(color,vec3(.2126,.7152,.0722));
 color=mix(vec3(gray),color,.68);
 ALBEDO=mix(color*(1.0-wet*.22),vec3(.78,.83,.88),snow);
 ROUGHNESS=mix(.94,.46,wet);
 SPECULAR=.23;
}

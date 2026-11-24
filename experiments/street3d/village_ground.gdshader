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
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec2 uv=world_pos.xz/3.4;
 float macro=texture(dirt_tex,uv*.13).r;
 vec3 lawn=mix(texture(grass_tex,uv).rgb,texture(meadow_tex,uv*.79+vec2(.37,.19)).rgb,smoothstep(.22,.65,macro));
 vec3 earth=texture(dirt_tex,uv*.85).rgb;
 vec3 gravel=texture(gravel_tex,uv*1.65).rgb;
 vec3 soil=texture(soil_tex,uv).rgb;
 vec3 color=mix(lawn,soil,COLOR.g);
 color=mix(color,mix(earth,gravel,.15),COLOR.r);
 color=mix(color,mix(gravel,earth,.22),COLOR.b);
 float luminance=dot(color,vec3(.2126,.7152,.0722));
 color=mix(vec3(luminance),color,.60)*(.83+macro*.23);
 ALBEDO=mix(color*(1.0-wet*.19),vec3(.78,.82,.86),snow);
 AO=COLOR.a;
 AO_LIGHT_AFFECT=.35;
 ROUGHNESS=mix(.96,.62,wet);
 SPECULAR=.18;
}

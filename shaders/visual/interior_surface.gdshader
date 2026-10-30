shader_type canvas_item;
// Canvas surface model derived from surface.gdshader; deliberately no outdoor snow/rain.
uniform sampler2D color_map : source_color, repeat_enable, filter_linear;
uniform sampler2D normal_map : hint_normal, repeat_enable, filter_linear;
uniform sampler2D roughness_map : hint_default_white, repeat_enable, filter_linear;
uniform sampler2D ao_map : hint_default_white, repeat_enable, filter_linear;
uniform sampler2D height_map : hint_default_black, repeat_enable, filter_linear;
uniform vec2 surface_size = vec2(920.0,422.0);
uniform float tile_size = 160.0;
uniform vec4 surface_tint : source_color = vec4(1.0);
uniform float rotation_angle = 0.0;
uniform float wetness : hint_range(0.0,1.0) = 0.0;
uniform float parallax : hint_range(0.0,0.04) = 0.0;
varying float surface_rough;
varying float wet;
void fragment(){
 float c=cos(rotation_angle);float s=sin(rotation_angle);mat2 turn=mat2(vec2(c,s),vec2(-s,c));
 vec2 coords=turn*(UV*surface_size)/tile_size;
 coords+=vec2(.5,.25)*(texture(height_map,coords).r-.5)*parallax;
 vec4 albedo=texture(color_map,coords)*surface_tint;
 vec3 n=texture(normal_map,coords).rgb;n.xy=turn*(n.xy*2.0-1.0)*.5+.5;
 wet=wetness*(1.0-smoothstep(.08,.36,distance(UV,vec2(.34,.66))));
 surface_rough=clamp(texture(roughness_map,coords).r-wet*.55,.07,1.0);
 albedo.rgb*=texture(ao_map,coords).r;
 albedo.rgb*=mix(vec3(1.0),vec3(.66,.71,.76),wet*.65);
 NORMAL_MAP=n;NORMAL_MAP_DEPTH=1.0;COLOR=albedo;
}
void light(){
 float diffuse=max(dot(NORMAL,LIGHT_DIRECTION),0.0);
 vec3 half_dir=normalize(LIGHT_DIRECTION+vec3(0,0,1));
 float shine=pow(max(dot(NORMAL,half_dir),0.0),mix(90.0,5.0,surface_rough));
 vec3 spec=shine*(1.0-surface_rough)*(.13+wet*.8)*LIGHT_COLOR.rgb;
 LIGHT=vec4((COLOR.rgb*diffuse+spec)*LIGHT_COLOR.rgb*LIGHT_ENERGY,LIGHT_COLOR.a);
}

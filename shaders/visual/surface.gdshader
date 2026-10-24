shader_type canvas_item;
uniform sampler2D normal_map : hint_normal, repeat_enable, filter_linear;
uniform sampler2D ao_map : hint_default_white, repeat_enable, filter_linear;
uniform sampler2D roughness_map : hint_default_white, repeat_enable, filter_linear;
uniform float normal_strength : hint_range(0.0, 3.0) = 1.1;
uniform float ao_strength : hint_range(0.0, 1.0) = 0.55;
uniform float roughness : hint_range(0.05, 1.0) = 0.8;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform float snow_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 season_tint : source_color = vec4(1.0);
uniform bool water = false;
uniform float detail_contrast = 1.0;
uniform float color_saturation = 1.0;
uniform float soil_blend = 0.0;
varying float surface_rough;
varying float wet;

float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p) {
	vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
void fragment() {
	vec4 albedo = COLOR;
	float luminance = dot(albedo.rgb,vec3(.299,.587,.114));
	albedo.rgb = mix(vec3(luminance),albedo.rgb,color_saturation);
	albedo.rgb = (albedo.rgb-vec3(.3))*detail_contrast+vec3(.3);
	vec3 earth = vec3(.34,.255,.17)*(0.85+noise(UV*.8)*.3);
	albedo.rgb = mix(albedo.rgb,earth,soil_blend);
	float ao = texture(ao_map,UV).r;
	vec3 n = texture(normal_map,UV).rgb;
	wet = wetness * smoothstep(0.27,0.65,noise(UV*5.0));
	surface_rough = clamp(roughness*texture(roughness_map,UV).r-wet*.5,0.07,1.0);
	albedo.rgb *= mix(1.0,ao,ao_strength);
	albedo.rgb *= mix(vec3(1.0),vec3(.60,.67,.72),wet*.65);
	albedo.rgb *= season_tint.rgb;
	float snow = smoothstep(.3,.75,noise(UV*9.0)+ao*.22)*snow_amount;
	albedo.rgb = mix(albedo.rgb,vec3(.79,.85,.88),snow*.92);
	if(water) {
		float ripple=sin(length(fract(UV*4.0+vec2(.1,.3))-.5)*48.0-TIME*3.0)*.035;
		n.xy += vec2(ripple,-ripple);
		albedo.rgb=mix(albedo.rgb,vec3(.09,.22,.25),.4)+ripple;
		surface_rough=.09;
		wet=1.0;
	}
	NORMAL_MAP=n;
	NORMAL_MAP_DEPTH=normal_strength;
	COLOR=albedo;
}
void light() {
	float diffuse=max(dot(NORMAL,LIGHT_DIRECTION),0.0);
	vec3 half_dir=normalize(LIGHT_DIRECTION+vec3(0,0,1));
	float shine=pow(max(dot(NORMAL,half_dir),0.0),mix(90.0,5.0,surface_rough));
	vec3 spec=LIGHT_COLOR.rgb*shine*(1.0-surface_rough)*(.13+wet*.8);
	LIGHT=vec4((COLOR.rgb*diffuse+spec)*LIGHT_COLOR.rgb*LIGHT_ENERGY,LIGHT_COLOR.a);
}

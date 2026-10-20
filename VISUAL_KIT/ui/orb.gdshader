shader_type canvas_item;
uniform vec4 liquid_color : source_color = vec4(0.65,0.025,0.055,1.0);
uniform float fill_level : hint_range(0.0,1.0) = 0.8;
void fragment(){
 vec2 p=UV*2.0-1.0;
 float r=length(p);
 float wave=sin(UV.x*13.0+TIME*1.6)*0.018+sin(UV.x*23.0-TIME)*0.008;
 float liquid=step(1.0-fill_level+wave,UV.y);
 float edge=smoothstep(1.0,0.95,r);
 float light=0.5+0.45*sqrt(max(0.0,1.0-r*r));
 vec3 col=mix(vec3(0.018,0.022,0.03),liquid_color.rgb*light,liquid);
 col+=vec3(0.25)*pow(max(0.0,1.0-length(p-vec2(-0.3,-0.4))*1.7),8.0);
 COLOR=vec4(col,edge);
}

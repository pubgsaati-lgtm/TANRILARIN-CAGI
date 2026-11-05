shader_type canvas_item;
uniform sampler2D night_texture : source_color, filter_linear;
uniform float daylight = 1.0;
uniform float rain = 0.0;
uniform vec4 rain_regions[16];
uniform int region_count = 0;
uniform vec4 image_area;
uniform float snow=0.0;
uniform float fog=0.0;
varying vec2 room_position;
void vertex(){room_position=VERTEX;}
void fragment(){
 vec4 base=texture(TEXTURE,UV);
 bool inside=all(greaterThanEqual(room_position,image_area.xy))&&all(lessThanEqual(room_position,image_area.xy+image_area.zw));
 if(inside){
  base=mix(texture(night_texture,UV),base,smoothstep(0.0,0.65,daylight));
  base.rgb*=1.0-rain*daylight*0.18;
  float wet=0.0;
  for(int i=0;i<16;i++){
   if(i>=region_count)break;
   vec2 p=room_position-rain_regions[i].xy;
   if(all(greaterThanEqual(p,vec2(0.0)))&&all(lessThan(p,rain_regions[i].zw)))wet=1.0;
  }
  vec2 p=room_position;
  float column=floor((p.x+p.y*0.20)/7.0);
  float seed=fract(sin(column*12.9898)*43758.5453);
  float stripe=1.0-smoothstep(0.2,1.0,abs(mod(p.x+p.y*0.20,7.0)-3.5));
  float fall=mod(p.y-TIME*(95.0+seed*45.0)+seed*120.0,43.0);
  float drop=stripe*(1.0-smoothstep(6.0,11.0,fall))*step(seed,0.25+rain*0.75);
  base.rgb=mix(base.rgb,vec3(0.67,0.77,0.86),drop*wet*rain*0.55);
  vec2 flake=mod(room_position+vec2(sin(TIME)*3.0,-TIME*22.0),vec2(21.0,29.0))-vec2(10.5,14.5);
  float snow_dot=1.0-smoothstep(1.0,2.2,length(flake));
  base.rgb=mix(base.rgb,vec3(0.9,0.94,1.0),snow_dot*wet*snow*0.8);
  base.rgb=mix(base.rgb,vec3(0.56,0.62,0.69),wet*fog*0.45);
 }
 if(!inside)base=vec4(0.063,0.082,0.102,1.0);
 COLOR=base;
}

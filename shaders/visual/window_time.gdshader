shader_type canvas_item;
uniform vec4 panes[2];
uniform int pane_count=0;
uniform float daylight=1.0;
uniform float rain=0.0;
uniform float snow=0.0;
uniform float fog=0.0;
varying vec2 room_position;
void vertex(){room_position=VERTEX;}
void fragment(){
 vec4 c=COLOR;
 for(int i=0;i<2;i++){
  if(i>=pane_count)break;
  vec4 r=panes[i];
  if(room_position.x>=r.x && room_position.y>=r.y && room_position.x<=r.x+r.z && room_position.y<=r.y+r.w){
   float luminance=dot(c.rgb,vec3(.2126,.7152,.0722));
   vec3 night=vec3(.10,.17,.32)*luminance;
   vec3 day=mix(c.rgb,vec3(luminance)*vec3(.68,.75,.82),rain*.55);
   c.rgb=mix(night,day,daylight);
   vec2 flake=mod(room_position+vec2(sin(TIME)*3.0,-TIME*22.0),vec2(21.0,29.0))-vec2(10.5,14.5);
   float snow_dot=1.0-smoothstep(1.0,2.2,length(flake));
   float streak=(1.0-smoothstep(0.3,1.0,abs(mod(room_position.x+room_position.y*0.2,9.0)-4.5)))*(1.0-smoothstep(5.0,9.0,mod(room_position.y-TIME*110.0,37.0)));
   c.rgb=mix(c.rgb,vec3(0.7,0.8,0.9),rain*streak*0.55);
   c.rgb=mix(c.rgb,vec3(0.9,0.94,1.0),snow*snow_dot*0.8);
   c.rgb=mix(c.rgb,vec3(0.56,0.62,0.69),fog*0.45);
  }
 }
 COLOR=c;
}

shader_type canvas_item;
uniform vec4 panes[2];
uniform int pane_count=0;
uniform float daylight=1.0;
uniform float rain=0.0;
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
  }
 }
 COLOR=c;
}

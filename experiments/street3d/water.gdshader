shader_type spatial;
uniform vec4 water_color : source_color = vec4(.105,.17,.155,1.);
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 float wave=sin(wp.x*2.1+TIME*.7)*cos(wp.z*2.9-TIME*.5);
 ALBEDO=water_color.rgb*(.94+wave*.06);
 NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(cos(wp.x*2.1+TIME*.7)*.045,0.,sin(wp.z*2.9-TIME*.5)*.045,0.)).xyz);
 ROUGHNESS=.27;
 SPECULAR=.5;
}

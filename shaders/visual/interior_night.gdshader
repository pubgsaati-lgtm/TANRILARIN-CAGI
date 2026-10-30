shader_type canvas_item;
render_mode unshaded;
uniform float darkness = 0.0;
uniform int source_count = 0;
uniform vec4 sources[20];
varying vec2 room_position;
void vertex() { room_position = VERTEX; }
void fragment() {
	float light = 0.0;
	for (int i=0; i<20; i++) {
		if (i>=source_count) { break; }
		float reach = 1.0-smoothstep(0.0,sources[i].z,distance(room_position,sources[i].xy));
		light = max(light,reach*sources[i].w);
	}
	COLOR = vec4(0.018,0.023,0.04,darkness*(1.0-clamp(light,0.0,0.94)));
}

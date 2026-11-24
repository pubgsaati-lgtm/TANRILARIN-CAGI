shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Tüm 3D nesneler için ortak malzeme: köşe rengi + ince doku gürültüsü + kar + ıslaklık + gece ışığı.

uniform float snow : hint_range(0.0, 1.0) = 0.0;
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float emission_energy = 0.0;
uniform vec4 emission_color : source_color = vec4(1.0, 0.72, 0.38, 1.0);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void fragment() {
	vec3 col = COLOR.rgb * tint.rgb;
	// 25 cm'lik "piksel" doku gürültüsü: düz yüzeyler canlı görünsün
	float n = hash(floor(wpos * 4.0));
	col *= 0.9 + 0.2 * n;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float up = smoothstep(0.5, 0.8, wn.y);
	float s = snow * up;
	col = mix(col, vec3(0.9, 0.93, 0.97) * (0.95 + 0.05 * n), s);
	col *= 1.0 - wet * 0.28 * (1.0 - s);
	ALBEDO = col;
	EMISSION = emission_color.rgb * emission_energy;
}

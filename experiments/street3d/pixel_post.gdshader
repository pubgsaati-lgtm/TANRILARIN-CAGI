shader_type canvas_item;
// Land & Liege tarzı pixel görünüm: renkleri sınırlı tonlara indirir, geçişlerde 4x4 Bayer dither.
// Dither, ekran pikseline değil dünya pikseline (alt görüntünün pikseline) uygulanır.

uniform float levels : hint_range(4.0, 64.0) = 28.0;   // 14 ton yavaş kayan bulut gölgesinde basamak basamak bant yapıyordu
uniform float dither_strength : hint_range(0.0, 1.0) = 0.55;
uniform float saturation : hint_range(0.0, 2.0) = 0.92;
uniform vec3 warmth = vec3(1.03, 1.0, 0.95);
uniform bool enabled = true;

const float BAYER[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (enabled) {
		vec3 col = c.rgb * warmth;
		float g = dot(col, vec3(0.299, 0.587, 0.114));
		col = mix(vec3(g), col, saturation);
		ivec2 p = ivec2(UV / TEXTURE_PIXEL_SIZE);
		float b = BAYER[(p.y % 4) * 4 + (p.x % 4)] / 16.0 - 0.5;
		col = floor(col * levels + 0.5 + b * dither_strength) / levels;
		c.rgb = clamp(col, 0.0, 1.0);
	}
	COLOR = c;
}

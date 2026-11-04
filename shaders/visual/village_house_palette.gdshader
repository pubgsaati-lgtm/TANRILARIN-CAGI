shader_type canvas_item;
uniform float saturation = 0.62;
uniform float brightness = 0.72;
void fragment() {
    vec4 texel = COLOR;
    float luminance = dot(texel.rgb, vec3(0.2126, 0.7152, 0.0722));
    COLOR = vec4(mix(vec3(luminance), texel.rgb, saturation) * brightness, texel.a);
}

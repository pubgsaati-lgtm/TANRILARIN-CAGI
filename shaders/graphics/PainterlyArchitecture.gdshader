shader_type canvas_item;

// Architectural 2D PBR-lite: individual sprite color silhouettes remain intact.
uniform sampler2D stone_albedo_ao : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D stone_normal_rough : repeat_enable, filter_linear_mipmap;
uniform sampler2D wood_albedo_ao : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D wood_normal_rough : repeat_enable, filter_linear_mipmap;
uniform float art_amount : hint_range(0.0, 1.0) = 0.28;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform float snow_cover : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec4 base = texture(TEXTURE, UV);
    vec2 tile_uv = UV * vec2(1.25, 1.10);
    vec4 stone = texture(stone_albedo_ao, tile_uv);
    vec4 wood = texture(wood_albedo_ao, tile_uv);
    vec4 stone_nr = texture(stone_normal_rough, tile_uv);
    vec4 wood_nr = texture(wood_normal_rough, tile_uv);

    float wood_weight = smoothstep(-0.02, 0.12, base.r - base.b);
    vec3 detailed = mix(stone.rgb, wood.rgb, wood_weight);
    float ao = mix(stone.a, wood.a, wood_weight);
    float rough = mix(stone_nr.a, wood_nr.a, wood_weight);
    vec3 ambient = mix(base.rgb, detailed * 0.96, art_amount);
    ambient *= 1.0 - (1.0 - ao) * 0.22 * art_amount;

    float damp = wetness * (1.0 - rough * 0.65);
    ambient *= 1.0 - damp * 0.21;
    ambient = mix(ambient, vec3(0.82, 0.85, 0.88), snow_cover * 0.18);
    COLOR = vec4(ambient, base.a);

    NORMAL_MAP = mix(stone_nr.rgb, wood_nr.rgb, wood_weight);
    NORMAL_MAP_DEPTH = 0.30;
}

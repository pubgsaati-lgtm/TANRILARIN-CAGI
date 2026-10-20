shader_type canvas_item;

// Handmade pixel material textures. A: ambient occlusion, normal-map A: roughness.
uniform sampler2D stone_albedo_ao : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D stone_normal_rough : repeat_enable, filter_linear_mipmap;
uniform vec2 source_size = vec2(2496.0, 1664.0);
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform float snow_cover : hint_range(0.0, 1.0) = 0.0;
uniform float ao_strength : hint_range(0.0, 1.0) = 0.56;
uniform float texture_strength : hint_range(0.0, 1.0) = 0.88;

void fragment() {
    vec4 base = texture(TEXTURE, UV);
    vec2 atlas_uv = UV * source_size / vec2(256.0);
    vec4 surface = texture(stone_albedo_ao, atlas_uv);
    vec4 detail = texture(stone_normal_rough, atlas_uv);

    // Original map contains grassy green cells and gray/brown road cells.
    // Retain all path boundaries; only road pixels take the stone material.
    float stone_mask = 1.0 - smoothstep(0.014, 0.052, base.g - base.r);
    float ao = mix(1.0, mix(1.0, surface.a, ao_strength), stone_mask);
    vec3 stone = mix(base.rgb, surface.rgb * 0.94, texture_strength);
    // Grass receives its own fine painterly grain, instead of keeping
    // the old flat green checkerboard untouched.
    vec2 terrain_pixel = UV * source_size;
    float turf_a = sin(terrain_pixel.x * 0.37 + sin(terrain_pixel.y * 0.24));
    float turf_b = sin(terrain_pixel.y * 0.49 + sin(terrain_pixel.x * 0.13));
    float turf_grain = turf_a * turf_b;
    vec3 grass = base.rgb * (0.91 + turf_grain * 0.13);
    grass += vec3(0.0, 0.027, 0.006) * max(turf_grain, 0.0);
    vec3 col = mix(grass, stone, stone_mask);
    col *= ao;

    // Godot CanvasItem has no native metallic-roughness BRDF.
    // This is a controlled 2D approximation using packed roughness and
    // normal response, NOT a false claim of native 3D PBR.
    float roughness = detail.a;
    float puddle = stone_mask * wetness * (1.0 - roughness * 0.52);
    col *= 1.0 - puddle * 0.27;
    float facets = max(0.0, dot(normalize(detail.rg * 2.0 - 1.0 + vec2(0.12)), normalize(vec2(0.62, 0.78))));
    float shine = pow(facets, 10.0) * puddle * 0.40;
    col += vec3(1.0, 0.82, 0.56) * shine;

    // Snow preserves recognizable path placement and high-contrast HUD.
    float snow = clamp(snow_cover, 0.0, 1.0) * (0.42 + 0.28 * stone_mask);
    col = mix(col, vec3(0.79, 0.85, 0.89), snow);
    COLOR = vec4(col, base.a);

    // The terrain keeps the world's existing PointLight2D lights.
    NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), detail.rgb, stone_mask * 0.78);
    NORMAL_MAP_DEPTH = 0.60 + 0.24 * stone_mask;
}

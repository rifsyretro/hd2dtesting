shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque, specular_disabled;

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_disable;
uniform sampler2D normal_texture : hint_normal, filter_nearest, repeat_disable;
uniform bool use_normal_map = false;
uniform vec3 light_dir = vec3(0.35, 0.82, 0.45);
uniform float light_wrap : hint_range(0.0, 1.0) = 0.42;
uniform vec4 pal_primary : source_color = vec4(0.24, 0.44, 0.84, 1.0);
uniform vec4 pal_secondary : source_color = vec4(0.83, 0.64, 0.29, 1.0);
uniform vec4 pal_accent : source_color = vec4(0.88, 0.25, 0.38, 1.0);
uniform vec4 pal_hair : source_color = vec4(0.28, 0.19, 0.13, 1.0);
uniform vec4 pal_skin : source_color = vec4(0.94, 0.78, 0.63, 1.0);
uniform vec4 team_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;

const vec3 SRC_OUTLINE = vec3(24.0, 16.0, 32.0) / 255.0;
const vec3 SRC_SKIN = vec3(240.0, 200.0, 160.0) / 255.0;
const vec3 SRC_HAIR = vec3(72.0, 48.0, 32.0) / 255.0;
const vec3 SRC_PRIMARY = vec3(58.0, 106.0, 212.0) / 255.0;
const vec3 SRC_SECONDARY = vec3(212.0, 160.0, 58.0) / 255.0;
const vec3 SRC_ACCENT = vec3(224.0, 64.0, 96.0) / 255.0;
const vec3 SRC_METAL = vec3(192.0, 200.0, 208.0) / 255.0;
const vec3 SRC_SHADOW = vec3(48.0, 36.0, 56.0) / 255.0;
const vec3 SRC_WHITE = vec3(248.0, 248.0, 240.0) / 255.0;
const vec3 SRC_DARK = vec3(16.0, 16.0, 24.0) / 255.0;

vec3 remap_palette(vec3 c) {
	float best = 999.0;
	vec3 outc = c;
	float d;

	d = distance(c, SRC_PRIMARY); if (d < best) { best = d; outc = pal_primary.rgb; }
	d = distance(c, SRC_SECONDARY); if (d < best) { best = d; outc = pal_secondary.rgb; }
	d = distance(c, SRC_ACCENT); if (d < best) { best = d; outc = pal_accent.rgb; }
	d = distance(c, SRC_HAIR); if (d < best) { best = d; outc = pal_hair.rgb; }
	d = distance(c, SRC_SKIN); if (d < best) { best = d; outc = pal_skin.rgb; }
	d = distance(c, SRC_OUTLINE); if (d < best) { best = d; outc = SRC_OUTLINE; }
	d = distance(c, SRC_METAL); if (d < best) { best = d; outc = SRC_METAL; }
	d = distance(c, SRC_SHADOW); if (d < best) { best = d; outc = pal_primary.rgb * 0.45; }
	d = distance(c, SRC_WHITE); if (d < best) { best = d; outc = SRC_WHITE; }
	d = distance(c, SRC_DARK); if (d < best) { best = d; outc = SRC_DARK; }

	if (best > 0.18) {
		return c;
	}
	return outc;
}

vec3 apply_optional_normal_light(vec3 rgb, vec2 uv) {
	if (!use_normal_map) {
		return rgb;
	}
	vec3 n = texture(normal_texture, uv).xyz * 2.0 - 1.0;
	n.y = -n.y;
	float ndotl = clamp(dot(normalize(n), normalize(light_dir)), 0.0, 1.0);
	float shade = mix(light_wrap, 1.12, ndotl);
	return rgb * shade;
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	if (tex.a < 0.1) {
		discard;
	}
	vec3 swapped = remap_palette(tex.rgb);
	swapped = apply_optional_normal_light(swapped, UV);
	swapped *= team_tint.rgb;
	swapped = mix(swapped, vec3(1.0), flash);
	ALBEDO = swapped;
	ALPHA = tex.a;
}

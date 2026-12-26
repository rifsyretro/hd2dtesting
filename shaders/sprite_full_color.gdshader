shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, specular_disabled;

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_disable;
uniform sampler2D normal_texture : hint_normal, filter_nearest, repeat_disable;
uniform bool use_normal_map = false;
uniform vec3 light_dir = vec3(0.35, 0.82, 0.45);
uniform float light_wrap : hint_range(0.0, 1.0) = 0.42;
uniform int tier = 1;
uniform vec4 team_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;

vec3 rgb_to_hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv_to_rgb(vec3 c) {
	vec4 k = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + k.xyz) * 6.0 - k.www);
	return c.z * mix(k.xxx, clamp(p - k.xxx, 0.0, 1.0), c.y);
}

vec3 apply_tier_look(vec3 rgb, int tier_id) {
	if (tier_id <= 1) {
		return rgb;
	}
	vec3 hsv = rgb_to_hsv(rgb);
	// Subtle hue / sat / value shifts so tiers 2-6 stay readable without destroying the painted art.
	float hue_shift = 0.0;
	float sat_mul = 1.0;
	float val_mul = 1.0;
	if (tier_id == 2) {
		hue_shift = 0.045;
		sat_mul = 1.06;
		val_mul = 1.02;
	} else if (tier_id == 3) {
		hue_shift = 0.09;
		sat_mul = 1.10;
		val_mul = 0.98;
	} else if (tier_id == 4) {
		hue_shift = -0.07;
		sat_mul = 1.08;
		val_mul = 1.03;
	} else if (tier_id == 5) {
		hue_shift = 0.14;
		sat_mul = 1.12;
		val_mul = 0.96;
	} else {
		hue_shift = -0.12;
		sat_mul = 1.14;
		val_mul = 1.05;
	}
	hsv.x = fract(hsv.x + hue_shift);
	hsv.y = clamp(hsv.y * sat_mul, 0.0, 1.0);
	hsv.z = clamp(hsv.z * val_mul, 0.0, 1.0);
	return hsv_to_rgb(hsv);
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
	vec3 color = apply_tier_look(tex.rgb, tier);
	color = apply_optional_normal_light(color, UV);
	color *= team_tint.rgb;
	color = mix(color, vec3(1.0), flash);
	ALBEDO = color;
	ALPHA = tex.a;
}

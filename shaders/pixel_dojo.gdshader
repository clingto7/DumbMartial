shader_type spatial;
render_mode unshaded, fog_disabled, depth_test_disabled, cull_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D norm_tex : hint_normal_roughness_texture, filter_nearest;
uniform vec2 pixel_res = vec2(640.0, 360.0);
uniform float slowmo_weight : hint_range(0.0, 1.0) = 0.0;
uniform vec3 outline_color : source_color = vec3(0.10, 0.06, 0.06);
uniform vec3 grade_shadow : source_color = vec3(0.23, 0.25, 0.42);
uniform vec3 grade_light : source_color = vec3(1.0, 0.90, 0.75);
uniform float grade_strength : hint_range(0.0, 1.0) = 0.35;
uniform float levels : hint_range(4.0, 64.0) = 20.0;
uniform float impact_flash : hint_range(0.0, 1.0) = 0.0;
uniform float impact_invert : hint_range(0.0, 1.0) = 0.0;
uniform float chroma_shift : hint_range(0.0, 1.0) = 0.0;

float bayer4x4(ivec2 px) {
	int x = px.x % 4;
	int y = px.y % 4;
	int idx = x + y * 4;
	float m = 0.0;
	if (idx == 0) { m = 0.0; }
	else if (idx == 1) { m = 8.0; }
	else if (idx == 2) { m = 2.0; }
	else if (idx == 3) { m = 10.0; }
	else if (idx == 4) { m = 12.0; }
	else if (idx == 5) { m = 4.0; }
	else if (idx == 6) { m = 14.0; }
	else if (idx == 7) { m = 6.0; }
	else if (idx == 8) { m = 3.0; }
	else if (idx == 9) { m = 11.0; }
	else if (idx == 10) { m = 1.0; }
	else if (idx == 11) { m = 9.0; }
	else if (idx == 12) { m = 15.0; }
	else if (idx == 13) { m = 7.0; }
	else if (idx == 14) { m = 13.0; }
	else { m = 5.0; }
	return (m + 0.5) / 16.0;
}

float linearize_depth(vec2 uv, mat4 inv_proj) {
	float raw_d = texture(depth_tex, uv).x;
	vec4 view_pos = inv_proj * vec4(uv * 2.0 - 1.0, raw_d, 1.0);
	return -view_pos.z / max(view_pos.w, 0.00001);
}

vec3 sample_normal(vec2 uv) {
	vec3 n = texture(norm_tex, uv).xyz * 2.0 - 1.0;
	float len_sq = dot(n, n);
	return len_sq > 0.0001 ? n * inversesqrt(len_sq) : vec3(0.0, 0.0, 1.0);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 safe_res = max(pixel_res, vec2(1.0));
	vec2 texel = 1.0 / safe_res;
	vec2 puv = (floor(SCREEN_UV * safe_res) + 0.5) / safe_res;

	vec3 col = texture(screen_tex, puv).rgb;
	if (chroma_shift > 0.001) {
		vec2 dir = normalize((SCREEN_UV - vec2(0.5)) + vec2(0.0001, 0.0));
		vec2 off = dir * texel * (chroma_shift * 3.8);
		float r_ch = texture(screen_tex, clamp(puv + off, vec2(0.0), vec2(1.0))).r;
		float b_ch = texture(screen_tex, clamp(puv - off, vec2(0.0), vec2(1.0))).b;
		col.r = mix(col.r, r_ch, 0.85);
		col.b = mix(col.b, b_ch, 0.85);
	}

	// Stage palette color grading before ordered dither quantization.
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	vec3 graded = col * mix(grade_shadow, grade_light, clamp(lum * 1.4, 0.0, 1.0)) * 1.18;
	col = mix(col, clamp(graded, 0.0, 1.0), grade_strength);

	// Subtle 4x4 Bayer ordered dither + color quantization.
	ivec2 px = max(ivec2(floor(SCREEN_UV * safe_res)), ivec2(0));
	float dither = 0.5 + (bayer4x4(px) - 0.5) * 0.55;
	col = clamp(floor(col * levels + dither) / levels, 0.0, 1.0);

	// 4-neighbor Sobel edge detection on depth_tex + norm_tex at 1/pixel_res offsets.
	vec2 uv_l = clamp(puv - vec2(texel.x, 0.0), vec2(0.0), vec2(1.0));
	vec2 uv_r = clamp(puv + vec2(texel.x, 0.0), vec2(0.0), vec2(1.0));
	vec2 uv_u = clamp(puv - vec2(0.0, texel.y), vec2(0.0), vec2(1.0));
	vec2 uv_d = clamp(puv + vec2(0.0, texel.y), vec2(0.0), vec2(1.0));

	float raw_c = texture(depth_tex, puv).x;
	float d_c = linearize_depth(puv, INV_PROJECTION_MATRIX);
	float d_l = linearize_depth(uv_l, INV_PROJECTION_MATRIX);
	float d_r = linearize_depth(uv_r, INV_PROJECTION_MATRIX);
	float d_u = linearize_depth(uv_u, INV_PROJECTION_MATRIX);
	float d_d = linearize_depth(uv_d, INV_PROJECTION_MATRIX);

	// One-sided depth gradient keeps silhouettes 1px crisp on the foreground edge.
	float d_gx = max(max(0.0, d_r - d_c), max(0.0, d_l - d_c));
	float d_gy = max(max(0.0, d_d - d_c), max(0.0, d_u - d_c));
	float depth_edge = smoothstep(0.06, 0.16, length(vec2(d_gx, d_gy)) / max(d_c, 0.25));

	float normal_edge = 0.0;
	if (raw_c > 0.0001) {
		vec3 n_c = sample_normal(puv);
		vec3 n_l = sample_normal(uv_l);
		vec3 n_r = sample_normal(uv_r);
		vec3 n_u = sample_normal(uv_u);
		vec3 n_d = sample_normal(uv_d);

		// Tie-break on view-space Z (+X/+Y fallback) for 1px crease outlines.
		float w_l = step(n_l.z + 0.01, n_c.z);
		float w_r = step(n_r.z - 0.01, n_c.z);
		float w_u = step(n_u.z + 0.01, n_c.z);
		float w_d = step(n_d.z - 0.01, n_c.z);

		float n_gx = max(length(n_l - n_c) * w_l, length(n_r - n_c) * w_r);
		float n_gy = max(length(n_u - n_c) * w_u, length(n_d - n_c) * w_d);
		normal_edge = smoothstep(0.55, 0.95, length(vec2(n_gx, n_gy)));
	}

	float outline = clamp(max(depth_edge, normal_edge), 0.0, 1.0);
	col = mix(col, outline_color, outline);

	// Cool slow-mo vignette weighted by slowmo_weight, keeping center crystal clear.
	if (slowmo_weight > 0.001) {
		float radial = length((SCREEN_UV - vec2(0.5)) * vec2(1.0, 0.85)) * 2.0;
		float vig = smoothstep(0.45, 1.15, radial) * clamp(slowmo_weight, 0.0, 1.0);
		vec3 cool_tint = col * vec3(0.62, 0.80, 1.08) + vec3(0.02, 0.06, 0.14);
		col = mix(col, clamp(cool_tint, 0.0, 1.0), vig * 0.6);
	}

	// Sakuga-style 1-2 frame high-contrast ink impact flash.
	if (impact_flash > 0.001) {
		float flash_lum = dot(col, vec3(0.299, 0.587, 0.114));
		float bw = step(0.38, flash_lum);
		vec3 sakuga = mix(vec3(0.05, 0.04, 0.06), vec3(0.99, 0.96, 0.90), bw);
		if (impact_invert > 0.5) {
			sakuga = vec3(1.0) - sakuga;
		}
		col = mix(col, sakuga, clamp(impact_flash, 0.0, 1.0));
	}

	ALBEDO = col;
	ALPHA = 1.0;
}

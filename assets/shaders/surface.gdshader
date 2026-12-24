// 방 벽 · 바닥 · 천장 (1.6.0)
// 실제 크기(미터) 타일 그림에, 벽지 · 장판 폭마다의 이음매와 색 차이, 바닥 쪽 때, 천장 쪽 누렇게 바램,
// 습기 곰팡이, 방 모서리 그늘과 벽 밑 먼지를 위치로 더한다. UV2는 미터 단위 (Build.sheet / wall_holed)
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
// 그림 한 장이 덮는 크기 (m), 그림 시작점 (m)
uniform vec2 tile_m = vec2(0.5, 0.5);
uniform vec2 uv_off = vec2(0.0, 0.0);
uniform vec3 tint : source_color = vec3(1.0);
uniform float rough_mul = 1.0;
uniform float spec = 0.5;
uniform float normal_depth = 1.0;
// 폭 단위 이음매 (벽지 · 장판). 0이면 없음. axis 0 = 가로로 이어 붙임, 1 = 세로
uniform float strip_w = 0.0;
uniform float strip_axis = 0.0;
uniform float strip_var = 0.03;
uniform float seam_dark = 0.25;
uniform float seam_open = 0.0;
// 낡음
uniform vec3 grime_col : source_color = vec3(0.3, 0.24, 0.17);
uniform float grime_low = 0.0;
uniform float grime_h = 0.35;
uniform vec3 age_col : source_color = vec3(0.78, 0.64, 0.4);
uniform float age_top = 0.0;
uniform float blotch = 0.0;
uniform vec3 mold_col : source_color = vec3(0.07, 0.09, 0.06);
uniform float mold = 0.0;
uniform float mold_h = 0.45;
// 방 크기 (가로 반, 높이, 세로 반): 모서리 그늘 · 벽 밑 먼지
uniform vec3 room_half = vec3(1.0, 2.3, 1.0);
uniform float corner_dark = 0.18;
uniform vec3 dust_col : source_color = vec3(0.55, 0.52, 0.47);
uniform float edge_dust = 0.0;
// 바닥 가운데 자주 밟아 광이 죽은 정도
uniform float wear = 0.0;

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash1(float n) {
	return fract(sin(n * 127.1 + 31.7) * 43758.5453);
}

void fragment() {
	vec2 m = UV2 + uv_off;
	vec2 tuv = vec2(m.x, -m.y) / tile_m;
	vec3 base = texture(albedo_tex, tuv).rgb * tint;
	float rough = texture(rough_tex, tuv).r;
	vec3 nmap = texture(normal_tex, tuv).rgb;
	vec3 big = texture(noise_tex, m * 0.29 + vec2(0.13, 0.71)).rgb;
	vec3 mid = texture(noise_tex, m * 1.37 + vec2(0.51, 0.23)).rgb;

	// 폭마다 이음매: 겹친 가장자리의 가는 그늘과 바로 옆의 밝은 턱, 폭마다 약간 다른 색 (다른 롤 · 다르게 바램)
	if (strip_w > 0.0) {
		float s = (strip_axis < 0.5 ? m.x : m.y) / strip_w;
		float id = floor(s);
		float d = abs(fract(s + 0.5) - 0.5) * strip_w;
		float line = 1.0 - smoothstep(0.0003 + seam_open * 0.001, 0.0011 + seam_open * 0.003, d);
		float lip = smoothstep(0.0008, 0.0016, d) * (1.0 - smoothstep(0.0016, 0.004, d));
		base *= 1.0 + (hash1(id) - 0.5) * strip_var * 2.0;
		base *= 1.0 - line * seam_dark + lip * seam_dark * 0.25;
		nmap.x = mix(nmap.x, 0.5 + sign(fract(s) - 0.5) * 0.25, line * 0.6);
		rough = mix(rough, 1.0, line * 0.5);
	}

	// 높이: 벽은 바닥에서, 바닥은 0
	float y = wp.y;
	float dx = room_half.x - abs(wp.x);
	float dz = room_half.z - abs(wp.z);
	float dy0 = y;
	float dy1 = room_half.y - y;
	vec3 an = abs(wn);
	// 이 면이 붙은 평면은 빼고 가장 가까운 다른 면까지 거리 (모서리 · 구석)
	float dc = 9.0;
	if (an.x < 0.5) dc = min(dc, dx);
	if (an.z < 0.5) dc = min(dc, dz);
	if (an.y < 0.5) dc = min(dc, min(dy0, dy1));
	float corner = exp(-dc / 0.09);

	vec3 c = base;
	// 크게 번진 얼룩 (손때 · 담배 · 세월)
	c *= 1.0 - blotch * smoothstep(0.45, 0.8, big.r) * (0.5 + 0.5 * mid.g);
	// 천장 쪽으로 누렇게
	float top = an.y < 0.5 ? smoothstep(room_half.y - 0.9, room_half.y, y) : (wn.y < -0.5 ? 1.0 : 0.0);
	c = mix(c, c * age_col * 1.2, age_top * top * (0.55 + 0.45 * big.g));
	// 바닥 쪽 때 (걸레질 · 발길 · 습기)
	if (an.y < 0.5) {
		float low = 1.0 - smoothstep(0.0, grime_h, y);
		c = mix(c, c * grime_col * 2.0, grime_low * low * (0.6 + 0.4 * big.b));
	}
	// 곰팡이: 세로 구석에서 가장 짙고, 천장 · 바닥 가장자리는 큰 잡음이 고른 군데군데만.
	// 가운데는 거뭇한 막, 바깥으로 갈수록 잔점이 듬성해지고, 그 둘레에 누런 물 번짐
	if (mold > 0.0 && an.y < 0.5) {
		float vc = 9.0;
		if (an.x < 0.5) vc = min(vc, dx);
		if (an.z < 0.5) vc = min(vc, dz);
		float patchy = smoothstep(0.42, 0.78, big.r + (mid.g - 0.5) * 0.4);
		float vcorner = exp(-vc / 0.2) * (0.6 + 0.6 * patchy);
		float hband = (exp(-dy1 / 0.16) * 0.8 + exp(-dy0 / max(mold_h * 0.5, 0.05))) * patchy;
		float zone = clamp(vcorner + hband, 0.0, 1.4);
		vec3 fine = texture(noise_tex, m * 4.3 + vec2(0.37, 0.11)).rgb;
		float spots = smoothstep(0.6, 0.85, fine.b * 0.6 + mid.b * 0.4 + zone * 0.45 - 0.2) * smoothstep(0.05, 0.35, zone);
		float film = smoothstep(0.6, 1.25, zone + (big.g - 0.5) * 0.4);
		float halo = smoothstep(0.12, 0.4, zone) * (1.0 - smoothstep(0.45, 0.9, zone));
		c = mix(c, c * vec3(0.86, 0.78, 0.6), halo * mold * 0.55);
		float k = clamp((spots * 0.7 + film * 0.75) * mold, 0.0, 0.82);
		c = mix(c, mold_col, k);
		rough = mix(rough, 1.0, k);
	}
	// 바닥: 벽을 따라 쌓인 먼지, 가운데 닳은 자리
	if (wn.y > 0.5) {
		float ed = min(dx, dz);
		float dl = (1.0 - smoothstep(0.0, 0.05, ed)) * (0.55 + 0.45 * mid.b);
		c = mix(c, dust_col, edge_dust * dl);
		rough = mix(rough, 1.0, edge_dust * dl);
		float centre = smoothstep(0.25, 0.9, min(dx, dz));
		rough = mix(rough, min(1.0, rough + 0.25), wear * centre * (0.5 + 0.5 * big.g));
	}
	c *= 1.0 - corner_dark * corner;

	ALBEDO = c;
	ROUGHNESS = clamp(rough * rough_mul, 0.04, 1.0);
	METALLIC = 0.0;
	SPECULAR = spec;
	NORMAL_MAP = nmap;
	NORMAL_MAP_DEPTH = normal_depth;
	AO = 1.0 - corner * 0.5;
	AO_LIGHT_AFFECT = 0.0;
}

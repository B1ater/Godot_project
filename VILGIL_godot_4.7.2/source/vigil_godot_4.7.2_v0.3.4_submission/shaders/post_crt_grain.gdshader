shader_type canvas_item;

// 恶魔轮盘 PSX 暗室后处理：扫描线 + 强暗角 + Overlay 混合低频粗颗粒噪点（黑阶干净不泛白 + 亮度保护不糊字）+ 切屏微抖信号干扰
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

uniform float scanline_strength : hint_range(0.0, 0.5) = 0.14;
uniform float scanline_period_px : hint_range(2.0, 6.0) = 3.0;
uniform float vignette_strength : hint_range(0.0, 1.5) = 0.84;
uniform float vignette_softness : hint_range(0.1, 1.0) = 0.52;

uniform float grain_strength : hint_range(0.0, 0.45) = 0.17;
uniform float grain_pixel_size : hint_range(1.0, 4.0) = 2.0;
uniform float grain_fps : hint_range(4.0, 24.0) = 9.0;
uniform float bright_text_protection : hint_range(0.0, 1.0) = 0.78;
uniform float monitor_readability : hint_range(0.0, 1.0) = 0.0;

uniform float bayer_dither_strength : hint_range(0.0, 0.08) = 0.012;

// 切屏瞬间 0.08~0.10s 的极克制 CRT 水平信号微抖与色散（0.0 时完全关闭，静止 100% 锐利）
uniform float glitch_pulse : hint_range(0.0, 1.0) = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float bayer4x4(vec2 frag_coord) {
	int x = int(mod(frag_coord.x, 4.0));
	int y = int(mod(frag_coord.y, 4.0));
	int idx = y * 4 + x;
	const float m[16] = float[16](
		 0.0,  8.0,  2.0, 10.0,
		12.0,  4.0, 14.0,  6.0,
		 3.0, 11.0,  1.0,  9.0,
		15.0,  7.0, 13.0,  5.0
	);
	return (m[idx] / 16.0) - 0.5;
}

vec3 blend_overlay(vec3 base, vec3 blend) {
	return mix(
		2.0 * base * blend,
		1.0 - 2.0 * (1.0 - base) * (1.0 - blend),
		step(0.5, base)
	);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 frag = uv * res;

	// 1. 切屏瞬间极短水平信号微抖与轻微色散
	vec3 col;
	if (glitch_pulse > 0.001) {
		float band = floor(uv.y * 42.0);
		float t_step = floor(TIME * 60.0);
		float n = hash12(vec2(band, t_step)) - 0.5;
		float tear = step(0.68, abs(n) * 2.0) * n * 0.022 * glitch_pulse;
		float chroma = 0.0038 * glitch_pulse;

		vec2 uv_r = clamp(vec2(uv.x + tear + chroma, uv.y), vec2(0.0), vec2(1.0));
		vec2 uv_g = clamp(vec2(uv.x + tear, uv.y), vec2(0.0), vec2(1.0));
		vec2 uv_b = clamp(vec2(uv.x + tear - chroma, uv.y), vec2(0.0), vec2(1.0));
		col = vec3(
			texture(screen_texture, uv_r).r,
			texture(screen_texture, uv_g).g,
			texture(screen_texture, uv_b).b
		);
		float flash_band = smoothstep(0.92, 1.0, hash12(vec2(floor(uv.y * 18.0), t_step + 7.0)));
		col += vec3(0.06, 0.11, 0.08) * flash_band * glitch_pulse;
	} else {
		col = texture(screen_texture, uv).rgb;
	}

	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	float text_guard = 1.0 - smoothstep(0.22, 0.62, luma) * bright_text_protection;
	// Keep the room's darkest tones textured; protect lit controls in close-up.
	float closeup_detail = 1.0 - 0.70 * monitor_readability * smoothstep(0.14, 0.47, luma);

	// 2. 与原版 CSS mix-blend-mode: overlay 等效的粗颗粒胶片噪点（黑阶深沉不泛雪花灰）
	vec2 grain_cell = floor(frag / grain_pixel_size);
	float grain_t = floor(TIME * grain_fps);
	float rnd = hash12(grain_cell + vec2(grain_t * 17.3, grain_t * 9.1));
	float g_v = rnd < 0.5 ? (0.10 + rnd * 0.36) : (0.68 + (rnd - 0.5) * 0.52);
	vec3 grain_col = clamp(vec3(g_v, g_v * 1.03, g_v * 0.92), 0.0, 1.0);
	col = mix(col, blend_overlay(col, grain_col), grain_strength * text_guard * closeup_detail);

	// 3. 暗部极轻 PSX Bayer 4x4 抖动
	float dither = bayer4x4(floor(frag / 2.0));
	col += vec3(dither * bayer_dither_strength * text_guard * smoothstep(0.02, 0.18, luma));

	// 4. CRT 细扫描线（3px 周期，对文字区轻度收敛）
	float scan = step(scanline_period_px - 1.0, mod(frag.y, scanline_period_px));
	col *= 1.0 - scan * scanline_strength * mix(1.0, 0.52, 1.0 - text_guard) * closeup_detail;

	// 5. 四周工业暗室强暗角
	vec2 centered = (uv - 0.5) * vec2(1.15, 1.0);
	float dist = length(centered);
	float vig = smoothstep(0.42, 0.42 + vignette_softness, dist);
	col = mix(col, vec3(0.012, 0.016, 0.012), vig * vignette_strength);

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}

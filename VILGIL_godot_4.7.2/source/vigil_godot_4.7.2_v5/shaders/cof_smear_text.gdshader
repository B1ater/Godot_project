shader_type canvas_item;

// Cry of Fear 风格横向散光 / 水平残影拉丝文字着色器（配合独立透明 SubViewport 使用，无图集串色）
uniform vec4 text_tint : source_color = vec4(0.92, 0.92, 0.92, 1.0);
uniform vec4 smear_tint : source_color = vec4(0.86, 0.88, 0.86, 1.0);
uniform float smear_radius_px : hint_range(0.0, 64.0) = 34.0;
uniform float smear_strength : hint_range(0.0, 1.5) = 0.72;
uniform float shimmer_amount : hint_range(0.0, 0.25) = 0.06;

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec4 base = texture(TEXTURE, UV);

	// 25-tap 高斯衰减水平散光拖尾（左右对称拉丝光晕）
	float smear_a = 0.0;
	float w_sum = 0.0;
	for (int i = -12; i <= 12; i++) {
		float fi = float(i) / 12.0;
		float w = exp(-fi * fi * 2.6);
		vec2 off = vec2(fi * smear_radius_px * px.x, 0.0);
		vec2 suv = clamp(UV + off, vec2(0.0), vec2(1.0));
		smear_a += texture(TEXTURE, suv).a * w;
		w_sum += w;
	}
	smear_a /= max(0.0001, w_sum);

	// 极轻微纵向柔化（1.5px 柔边，贴近 Cry of Fear 老引擎散光感）
	float v_soft = (
		texture(TEXTURE, clamp(UV + vec2(0.0, px.y * 1.4), vec2(0.0), vec2(1.0))).a +
		texture(TEXTURE, clamp(UV - vec2(0.0, px.y * 1.4), vec2(0.0), vec2(1.0))).a
	) * 0.5;
	smear_a = mix(smear_a, max(smear_a, v_soft * 0.65), 0.35);

	float breath = 1.0 + sin(TIME * 2.2 + UV.y * 6.0) * shimmer_amount;
	float halo_a = clamp(smear_a * smear_strength * breath, 0.0, 0.92);

	vec3 col = mix(smear_tint.rgb, text_tint.rgb, clamp(base.a * 1.15, 0.0, 1.0));
	float out_a = max(base.a * text_tint.a, halo_a * smear_tint.a);
	COLOR = vec4(col, out_a);
}

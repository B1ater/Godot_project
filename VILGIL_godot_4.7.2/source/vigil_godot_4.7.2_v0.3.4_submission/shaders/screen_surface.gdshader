shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

// 屏幕内显示面 Shader：保持 SubViewport 文字 100% 锐利，叠加极克制玻璃微反光、四角暗角与 CRT 呼吸微闪
uniform sampler2D screen_tex : source_color, filter_linear;
uniform float emission_strength : hint_range(0.5, 2.5) = 1.08;
uniform float flicker_amount : hint_range(0.0, 0.15) = 0.032;
uniform float flicker_speed : hint_range(0.5, 8.0) = 2.6;
uniform float flicker_phase = 0.0;
uniform float flicker_enabled : hint_range(0.0, 1.0) = 1.0;
uniform float glass_sheen : hint_range(0.0, 0.15) = 0.045;
uniform float hover_glow : hint_range(0.0, 1.0) = 0.0;
uniform float focus_glow : hint_range(0.0, 1.0) = 0.0;
uniform vec3 accent_color : source_color = vec3(0.447, 0.788, 0.494);

void fragment() {
	vec2 uv = UV;
	vec4 src = texture(screen_tex, uv);

	// 极淡的四角显像管玻璃暗角（不弯曲 UV，保证字符边缘完全锐利）
	vec2 c = (uv - 0.5) * 2.0;
	float corner_dim = 1.0 - smoothstep(0.78, 1.38, length(c)) * 0.18;

	// 微弱斜向玻璃暗反光带
	float sheen_band = smoothstep(0.18, 0.0, abs((uv.x * 0.75 + uv.y * 0.55) - 0.36));
	vec3 glass = vec3(0.68, 0.78, 0.72) * sheen_band * glass_sheen;

	// 呼吸微闪
	float pulse = 1.0 - flicker_enabled * flicker_amount * (0.5 - 0.5 * sin(TIME * flicker_speed + flicker_phase));

	// 悬停/聚焦时的极细发光边缘提示
	float edge = max(
		max(step(uv.x, 0.012), step(0.988, uv.x)),
		max(step(uv.y, 0.018), step(0.982, uv.y))
	);
	vec3 border_hi = accent_color * edge * max(hover_glow * 0.75, focus_glow * 1.15);

	vec3 final_col = (src.rgb * corner_dim + glass) * pulse + border_hi;

	ALBEDO = final_col * 0.18;
	ROUGHNESS = 0.24;
	METALLIC = 0.05;
	EMISSION = final_col * emission_strength;
	ALPHA = src.a;
}

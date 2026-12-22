// 合欢宗 · 全屏后处理（v6.5 质感包）：亮部柔光 + 对比/饱和 + 暖调分色 + 暗角 + 胶片颗粒
// 挂在 main.gd 的 CanvasLayer(50) 全屏 ColorRect 上，作用在整幅画面（含 UI）之上
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float u_bloom = 0.20;      // 亮部柔光强度
uniform float u_vignette = 0.30;   // 暗角
uniform float u_grain = 0.016;     // 胶片颗粒（防渐变色带 + 轻微呼吸感）
uniform float u_sat = 1.06;        // 饱和度
uniform float u_contrast = 1.04;   // 对比
uniform float u_warm = 0.022;      // 亮部暖调偏移（负值偏冷）

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 c = texture(screen_tex, uv).rgb;

	// —— 亮部柔光：8 方向 × 双半径取样，只加亮部（阈值以上）
	vec3 glow = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float ang = float(i) * 0.7853982;
		vec2 dir = vec2(cos(ang), sin(ang));
		vec3 s1 = texture(screen_tex, uv + dir * px * 3.0).rgb;
		vec3 s2 = texture(screen_tex, uv + dir * px * 9.0).rgb;
		glow += max(s1 - 0.62, vec3(0.0)) * 0.65;
		glow += max(s2 - 0.55, vec3(0.0)) * 0.35;
	}
	glow /= 8.0;
	c += glow * u_bloom;

	// —— 对比 / 饱和 / 暖调分色（亮部偏暖金，暗部偏冷紫）
	c = (c - 0.5) * u_contrast + 0.5;
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(vec3(l), c, u_sat);
	c += vec3(u_warm, u_warm * 0.45, -u_warm * 0.5) * (l - 0.35);

	// —— 暗角
	vec2 q = (uv - 0.5) * vec2(1.0, 1.12);
	float vd = smoothstep(0.36, 0.88, length(q));
	c *= 1.0 - vd * u_vignette;

	// —— 胶片颗粒：按 24fps 跳帧
	float n = hash12(floor(uv * vec2(1152.0, 720.0)) + floor(TIME * 24.0));
	c += (n - 0.5) * u_grain;

	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}

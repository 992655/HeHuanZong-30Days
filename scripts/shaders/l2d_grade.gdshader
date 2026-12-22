// 合欢宗 · Live2D 部件层统一打光/调色（v6.5 质感包）
// 每个部件（01_body … 13_hand_R）共用同一材质与同一 UV 画布，所以整卡的光向一致：
// 左上暖主光、右下冷影、顶部天光、轻微对比与饱和提升。不碰 alpha 边缘，不会给眼睛/嘴加光圈。
shader_type canvas_item;

uniform vec2 u_light = vec2(-0.55, -0.83);  // 主光方向（左上）
uniform float u_light_amt = 1.0;            // 0 可关掉打光
uniform float u_sat = 1.07;
uniform float u_contrast = 1.035;
uniform float u_top_sheen = 0.055;          // 顶部（发丝/肩线）天光

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	vec3 c = src.rgb;
	vec2 d = UV - vec2(0.5, 0.45);
	float t = clamp(0.5 + dot(d, normalize(u_light)) * 1.15, 0.0, 1.0);
	// 方向光：受光面 ×1.06，背光面 ×0.94
	c *= mix(0.94, 1.06, t);
	// 冷暖分调：亮部加暖金，暗部加一点冷紫
	c += vec3(0.050, 0.028, -0.004) * (t - 0.5) * 2.0 * u_light_amt;
	c += vec3(-0.010, -0.006, 0.026) * (0.5 - t) * 2.0 * u_light_amt * 0.6;
	// 顶部天光
	c += vec3(1.0, 0.95, 0.86) * smoothstep(0.42, 0.0, UV.y) * u_top_sheen * u_light_amt;
	// 对比 + 饱和
	c = (c - 0.5) * u_contrast + 0.5;
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(vec3(l), c, u_sat);
	COLOR = vec4(clamp(c, 0.0, 1.0), src.a);
}

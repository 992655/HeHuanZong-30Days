// 合欢宗 · 双修舞台灯光叠层（v6.5 质感包）：中心暖光呼吸 + 四角压暗 + 高潮脉冲
// 挂在 dual_play.gd 的 heat_rect（476×640 舞台之上的全幅 ColorRect）
shader_type canvas_item;

uniform float u_heat = 0.0;   // 0..1 快感强度
uniform float u_time = 0.0;

void fragment() {
	vec2 p = UV - vec2(0.5, 0.46);
	float r = length(p * vec2(1.10, 0.90));
	float core = smoothstep(0.60, 0.06, r);          // 中心亮区
	float edge = smoothstep(0.42, 0.98, r);          // 边缘暗区
	float pulse = 0.92 + 0.08 * sin(u_time * 2.1);
	// 中心：随快感升温的暖粉光晕；边缘：冷紫压暗
	float a_core = (0.030 + 0.120 * u_heat) * core * pulse;
	float a_edge = (0.10 + 0.22 * u_heat) * edge;
	vec3 c_core = vec3(1.0, 0.36, 0.46);
	vec3 c_edge = vec3(0.05, 0.02, 0.09);
	vec3 col = mix(c_core, c_edge, clamp(edge + core * 0.0, 0.0, 1.0));
	float a = clamp(a_core + a_edge, 0.0, 0.85);
	COLOR = vec4(col, a);
}

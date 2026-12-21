// 合欢宗 · Live2D 情绪特效层：腮红（渐变 + 斜线）、泪光、汗珠
// 用与底图相同的刚性变换 S，所以贴在脸上不会飘、也不会被扭歪。
shader_type canvas_item;
#include "res://scripts/shaders/l2d_common.gdshaderinc"

uniform float u_cheek = 0.0;
uniform float u_tear = 0.0;
uniform float u_sweat = 0.0;
uniform float u_time = 0.0;
uniform vec4 u_cheek_l = vec4(404.0, 331.0, 35.0, 22.0);
uniform vec4 u_cheek_r = vec4(479.0, 336.0, 33.0, 21.0);
uniform vec2 u_tear_l = vec2(416.5, 310.0);
uniform vec2 u_tear_r = vec2(518.0, 316.5);
uniform vec2 u_sweat_pos = vec2(541.0, 268.0);

vec4 over(vec4 dst, vec3 c, float a) {
	return vec4(c * a + dst.rgb * (1.0 - a), a + dst.a * (1.0 - a));
}

float gauss2(vec2 d, vec2 r) {
	vec2 u = d / max(r, vec2(1.0));
	return exp(-dot(u, u) * 1.35);
}

float hatch_stroke(vec2 q, float x0) {
	float dx = abs(q.x - x0);
	float dy = abs(q.y);
	return (1.0 - smoothstep(0.40, 1.25, dx)) * (1.0 - smoothstep(4.2, 6.2, dy));
}

float hatch_cheek(vec2 s, vec2 c) {
	vec2 d = s - c;
	// 向斜下方 28° 的腮红线
	float ca = cos(-0.49);
	float sa = sin(-0.49);
	vec2 q = vec2(d.x * ca - d.y * sa, d.x * sa + d.y * ca);
	float v = 0.0;
	v += hatch_stroke(q + vec2(8.5, 0.0), 0.0);
	v += hatch_stroke(q + vec2(3.2, 1.0), 0.0);
	v += hatch_stroke(q + vec2(-2.2, -0.5), 0.0);
	v += hatch_stroke(q + vec2(-7.6, 0.8), 0.0);
	return clamp(v, 0.0, 1.0);
}

void fragment() {
	vec2 P = UV * u_canvas;
	vec2 S = l2d_warp(P);
	vec4 o = vec4(0.0);

	// ---------- 腮红
	float b = gauss2(S - u_cheek_l.xy, u_cheek_l.zw) + gauss2(S - u_cheek_r.xy, u_cheek_r.zw);
	b = clamp(b, 0.0, 1.0) * u_cheek;
	o = over(o, vec3(1.0, 0.52, 0.60), b * 0.24);
	float hl = min(hatch_cheek(S, u_cheek_l.xy + vec2(-3.0, 1.0)), 1.0)
		+ min(hatch_cheek(S, u_cheek_r.xy + vec2(3.0, 1.0)), 1.0);
	hl = clamp(hl, 0.0, 1.0) * u_cheek;
	o = over(o, vec3(0.93, 0.38, 0.48), hl * 0.13);

	// ---------- 泪光：挂在眼眶下缘 + 周期性滑落的小泪珠
	float a_tear = 0.0;
	vec3 c_tear = vec3(0.80, 0.92, 1.0);
	float wob = 0.9 * sin(u_time * 1.7);
	// 左眼
	vec2 tl = u_tear_l + vec2(0.0, 2.4 + wob);
	a_tear += (1.0 - smoothstep(0.78, 1.0, length((S - tl) / vec2(2.9, 4.0)))) * 0.52;
	// 右眼
	vec2 tr = u_tear_r + vec2(0.0, 2.2 - wob * 0.7);
	a_tear += (1.0 - smoothstep(0.78, 1.0, length((S - tr) / vec2(2.8, 3.8)))) * 0.52;
	// 汇到下睫毛的湿润水线
	a_tear += (1.0 - smoothstep(0.75, 1.0, length((S - u_tear_r - vec2(4.0, -2.0)) / vec2(4.5, 1.6)))) * 0.20;
	a_tear *= u_tear;
	o = over(o, c_tear, clamp(a_tear, 0.0, 0.9));
	// 高光点
	float hlt = 0.0;
	hlt += 1.0 - smoothstep(0.55, 1.0, length((S - tl - vec2(-1.1, -1.5)) / vec2(1.2, 1.3)));
	hlt += 1.0 - smoothstep(0.55, 1.0, length((S - tr - vec2(-1.0, -1.4)) / vec2(1.1, 1.2)));
	o = over(o, vec3(1.0, 1.0, 1.0), clamp(hlt, 0.0, 1.0) * u_tear * 0.50);
	// 滑落泪珠（左右错开时间）
	for (int k = 0; k < 2; k++) {
		float ph = fract(u_time * 0.50 + float(k) * 0.47 + 0.12);
		vec2 base = u_tear_l;
		if (k == 1) {
			base = u_tear_r;
		}
		vec2 pf = base + vec2(-2.0 - 2.6 * ph, 6.0 + 34.0 * ph);
		float da = (1.0 - smoothstep(0.72, 1.0, length((S - pf) / vec2(2.2, 3.4))));
		da *= smoothstep(0.0, 0.12, ph) * (1.0 - smoothstep(0.72, 1.0, ph));
		o = over(o, c_tear, clamp(da * u_tear * 0.52, 0.0, 0.70));
		float hd = 1.0 - smoothstep(0.5, 1.0, length((S - pf - vec2(-0.8, -1.3)) / vec2(0.9, 1.1)));
		o = over(o, vec3(1.0), hd * clamp(da * 4.0, 0.0, 1.0) * u_tear * 0.55);
	}

	// ---------- 汗珠：右太阳穴滑落
	float ps = fract(u_time * 0.24 + 0.40);
	vec2 sp = u_sweat_pos + vec2(4.0 * sin(ps * 3.14159), ps * 44.0);
	float sa = 1.0 - smoothstep(0.74, 1.0, length((S - sp) / vec2(3.0, 4.6)));
	sa *= smoothstep(0.0, 0.12, ps) * (1.0 - smoothstep(0.70, 1.0, ps)) * u_sweat;
	o = over(o, vec3(0.80, 0.91, 1.0), clamp(sa * 0.46, 0.0, 0.6));
	float shl = 1.0 - smoothstep(0.5, 1.0, length((S - sp - vec2(-1.1, -1.7)) / vec2(1.2, 1.7)));
	o = over(o, vec3(1.0), shl * clamp(sa * 5.0, 0.0, 1.0) * u_sweat * 0.50);

	if (o.a < 0.002) {
		discard;
	}
	COLOR = vec4(o.rgb / o.a, clamp(o.a, 0.0, 1.0));
}

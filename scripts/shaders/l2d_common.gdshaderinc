// 合欢宗 · Live2D 式参数模型公共库（凌霜）— 整卡刚性 + 弹性挤压版 v5.0
// 画布坐标固定在 864×1184 原画像素空间。底图与情绪特效层共用同一组变换参数
// （平移 + 绕衣摆支点轻旋转 + 等比/弹性缩放），只做整张画的整体运动，
// 不做任何局部网格扭曲：五官、手指、剑穗、衣纹的像素形状保持不变。
uniform vec2 u_canvas = vec2(864.0, 1184.0);
// 整体变换：画面内容平移（px）、绕支点旋转（弧度）、缩放（x/y 分开，让点击回弹能做轻微 squash & stretch）
uniform vec2 u_shift = vec2(0.0);
uniform float u_rot = 0.0;
uniform vec2 u_scale = vec2(1.0);
uniform vec2 u_pivot = vec2(432.0, 990.0);
// 虹膜区域（视线偏移只在眼睛内部生效）
uniform vec4 u_eye_l = vec4(431.5, 300.5, 16.0, 15.0);
uniform vec4 u_eye_r = vec4(504.5, 306.0, 15.0, 15.0);

// 逆映射：正向为 p' = pivot + scale * R(rot) * (p - pivot) + shift
// 返回「目标像素 p 应当去源图哪里采样」
vec2 l2d_warp(vec2 p) {
	vec2 q = (p - u_shift - u_pivot) / max(u_scale, vec2(0.2));
	float ca = cos(u_rot);
	float sa = sin(u_rot);
	return u_pivot + vec2(q.x * ca + q.y * sa, -q.x * sa + q.y * ca);
}

// 视线偏移只作用于虹膜附近的圆形羽化区，睫毛/眼睑轮廓保持不动
float l2d_gaze_mask(vec2 p) {
	float a = 1.0 - smoothstep(0.42, 1.0, length((p - u_eye_l.xy) / u_eye_l.zw));
	float b = 1.0 - smoothstep(0.42, 1.0, length((p - u_eye_r.xy) / u_eye_r.zw));
	return clamp(a + b, 0.0, 1.0);
}

// 合欢宗 · Live2D 底层（人物主体 cut fg）：整卡刚性变换 + 瞳孔视线
shader_type canvas_item;
#include "res://scripts/shaders/l2d_common.gdshaderinc"

uniform sampler2D u_tex : source_color, filter_linear, repeat_disable;
uniform vec2 u_gaze = vec2(0.0); // 虹膜位移（px）

void fragment() {
	vec2 P = UV * u_canvas;
	vec2 Q = l2d_warp(P);
	Q -= u_gaze * l2d_gaze_mask(Q);
	COLOR = texture(u_tex, Q / u_canvas);
}

# 路线 C · 凌霜真 Live2D 分层源素材（v0.1 草稿，2026-12-21）

目标：给凌霜（`linshuang`）做一份可导入 **Live2D Cubism Editor 5.3** 的分层 PSD，
之后在 Editor 里绑定 Deformer / 参数 / 物理，导出 `.moc3 + .model3.json`，
再接 Godot（Cubism SDK for Native 包 GDExtension）。

> 本目录只放 Live2D 源素材与工具产物，**游戏运行时（Godot）不引用这里**；
> `scripts/live2d_model.gd` 的程序化模型（v5.0）继续照常工作。

## 1. 已产出文件

| 路径 | 内容 |
|---|---|
| `base/linshuang_{0..3}_2048.png` | 超分底图 2048×2806 RGBA（4x-AnimeSharp ESRGAN → Lanczos 2.370×） |
| `linshuang_0/linshuang_0_live2d.psd` | **正装（und 0）12 层 PSD 草稿**，33MB，可直接 Import 进 Cubism Editor |
| `linshuang_0/layers/01_body.png … 12_hand_R.png` | 同上的单层 PNG（全画布 2048×2806，透明区 RGB 已清零） |
| `linshuang_0/_preview_small.jpg` / `_layers_sheet.jpg` | 合成预览 / 12 层联系表 |
| `linshuang_1/` | 外袍褪下（und 1）：12 层 PSD + layers（33.8MB）——已目视核对，剑/双手/头发位置与正装一致 |
| `linshuang_2/`、`linshuang_3/` | 素白中衣 / 薄纱寝衣：12 层 PSD + layers（31.7 / 33.0MB）——已按衣装修正手部 prompt（und2 双手、und3 胸前手），其余层复用正装 |
| `tools/live2d_c/step1_upscale.py` | 超分（分块 tile=384/overlap24，透明区最近邻填色，alpha 也过模型） |
| `tools/live2d_c/step2_build_layers.py` | SAM(vit_b) prompt + 唇色/眉暗线阈值 + inpaint + 切 2048 层 + 写 PSD |
| `tools/live2d_c/step3_pack.py` | 透明 RGB 清零 + PSD 层按 bbox 裁片（163MB → 33MB） |

## 2. 正装（und 0）分层表（PSD 自下而上）

| # | 图层 | 内容 | 864 坐标 bbox | 状态 |
|---|---|---|---|---|
| 01 | `01_body` | 长袍、肩甲、腰封、袖、颈 | (0,50)-(864,1184) | 可用；含少量发丝残留、耳坠/腰饰未拆 |
| 02 | `02_sword` | 剑身、剑格、剑柄、剑穗 | (615,636)-(818,1010) | 可用 |
| 03 | `03_hair_back` | 左侧长发（从顶到腰）+ 部分后发 | (48,53)-(744,864) | 草稿；右侧后发未分出（还在 body） |
| 04 | `04_face` | 脸 + 下巴 + 颈上段 | (391,236)-(528,432) | 草稿；五官洞是 `cv2.inpaint` 填色，**需手绘** |
| 05 | `05_brow_L` | 左眉（暗线阈值 gray<165 + 最大连通块） | (413,276)-(464,300) | 草稿，边缘粗 |
| 06 | `06_brow_R` | 右眉（部分被刘海挡） | (493,278)-(528,304) | 草稿，边缘粗 |
| 07 | `07_eye_L` | 左眼（眼白+虹膜+睫毛整块） | (406,288)-(452,311) | 草稿，未拆白/瞳/睫毛 |
| 08 | `08_eye_R` | 右眼（整块） | (482,294)-(526,316) | 草稿，同上 |
| 09 | `09_mouth` | 唇（R−G>12 阈值） | (447,363)-(480,378) | 草稿；只有闭嘴，无张口/牙/舌 |
| 10 | `10_hair_front` | 发髻+发冠+刘海+右侧垂发（含发饰） | (296,55)-(563,387) | 可用；发冠/簪未单拆 |
| 11 | `11_hand_L` | 左手 | (173,1015)-(254,1184) | 可用（含一点袖口） |
| 12 | `12_hand_R` | 右手（握剑） | (677,705)-(773,845) | 可用 |

分层互斥：`body = fg − 其余全部`；`hair_back/hair_front` 已从 `face` 中扣除。

## 3. 必须补画的部分（进 Editor 前/后都要做）

1. **脸底**（`04_face`）：五官洞现在是 inpaint 的模糊色块。需要重画：眼窝/上眼皮皮肤、下睫毛下缘、唇下皮肤、
   太阳穴被鬓发压住的边（转头会露出来）。
2. **闭眼差分**：`eye_L/R_closed`（或上睫毛下移的闭眼图）——没有这个做不了眨眼。
3. **张口差分**：`mouth_open_half` / `mouth_open_full`（口腔暗部、牙、舌）；现有 `09_mouth` 只有闭唇。
4. **后发**：右侧肩后的发束（在 `01_body` 里）要拆出并入 `03_hair_back`；左侧细发丝边缘补齐。
5. **前发拆分**：`hair_front` 里分出 **刘海** / **鬓发 L** / **鬓发 R** / **发冠+发簪**（发冠不跟头发摆）。
6. **饰物**：耳坠（左右）、腰饰、剑穗（物理摆动）、发带 → 各自一层。
7. **遮挡底面**：任何摆动会露出的背后区域（头后、颈后、肩后、被发遮的衣领）都要补画。
8. ~~**und 2 / und 3**：重新标 landmark~~ —— 已做：实测四套衣装共用同一底图（剑/右手/左手/头发位置相同），
   只有 und2 垂下的左手与握剑右手更靠下、und3 左臂被纱衣遮住改为胸前抓衣的手，故 `UND_OVERRIDE` 只覆盖这两处。

## 4. 工具复现命令（ComfyUI venv，带 torch/CUDA/SAM/psd-tools）

```bat
set PY=D:\ComfyUI\venv\Scripts\python.exe
cd /d E:\Games\HeHuanZong
%PY% tools\live2d_c\step1_upscale.py 0 1 2 3
%PY% tools\live2d_c\step2_build_layers.py 0
%PY% tools\live2d_c\step3_pack.py 0
```

依赖：`spandrel`（加载 `D:/ComfyUI/models/upscale_models/4x-AnimeSharp.pth`）、
`segment_anything` + `D:/ComfyUI/models/sams/sam_vit_b_01ec64.pth`、`psd-tools>=1.28`、opencv、scipy、Pillow。

关键参数：输入 864×1184 → 4x 3456×4736 → `cv2.resize(INTER_LANCZOS4)` → 2048×2806；
`soft_mask_up`: 双线性 0.25..0.75 smoothstep 再乘底图 alpha。

## 5. 下一步 · Cubism Editor 5.3 手工流程（本机已装，启动不能自动化）

启动：`cmd /c "C:\Program Files\Live2D Cubism 5.3\CubismEditor5.bat"`（或开始菜单 Live2D Cubism Editor 5.3）；
Viewer：`CubismViewer5.exe <模型.model3.json>`。

1. `File → Import Photoshop File`（或新建模型后导入 PSD），选 `linshuang_0_live2d.psd`，按图层生成 ArtMesh。
2. 建 Deformer：
   - 根 `Rotation`（`ParamAngleX/Y/Z` + `BodyAngleX`）套 `face+hair_front+五官`；`03_hair_back` 单独挂摆锤
   - `hair_front` 里刘海/鬓发各一套 `Warp`，拉 `ParamEyeSmile/AngleZ` 驱动小幅摆动
   - `01_body`：胸/腰两层 Warp，`ParamBodyAngleZ` + `ParamBreath`
   - `02_sword`、`11_hand_L/R`：随身体选父级；剑穗单独摆锤
3. 参数表（建议初始值，和游戏内程序化模型同一套 CubismBreath 周期）：

| 参数 | 范围 | 备注 |
|---|---|---|
| ParamAngleX | −30..30 | 头左右（周期 6.53s 呼吸微动） |
| ParamAngleY | −30..30 | 头上下（3.53s） |
| ParamAngleZ | −30..30 | 歪头（5.53s） |
| ParamBodyAngleX | −10..10 | 身体重心（15.53s） |
| ParamEyeLOpen / ROpen | 0..1 | 需要闭眼差分（待补画） |
| ParamEyeSmile | 0..1 | 弯眼（需要笑眼差分） |
| ParamMouthOpenY | 0..1 | 需要张口差分（待补画） |
| ParamMouthForm | −1..1 | 微笑/抿嘴 |
| ParamBreath | 0..1 | 呼吸（3.6s，胸廓缩放） |

4. `Physics settings`：发后（摆长 ~18 / 角度 12 / 响应慢）、鬓发（10 / 8）、剑穗（12 / 15）、袖（14 / 6）。
5. `Export → Export for SDK` 出 `linshuang_0.moc3`、`linshuang_0.model3.json`、`linshuang_0.2048/texture_00.png`；
   用 `CubismViewer5.exe linshuang_0.model3.json` 检查。
6. Godot 端（本轮未做）：官方无 Godot SDK。需从 Live2D 官网下载 **Cubism SDK for Native**，
   用 `CubismCore`（`Live2DCubismCore.lib/dll`）+ `CubismNativeFramework` 写一个 GDExtension（CMake/SCons 编出
   `liblive2d_godot.dll`），或用社区 Godot Live2D 插件桥 `.moc3`；之后用 `RenderingServer` 画模型纹理到 CanvasItem。
   工作量约 1~2 天，且有许可条款要读（Live2D Proprietary Software License）。

## 6. 已知坑（已踩）

- `fill_transparent` 的 alpha 阈值是 0..1 的 `8/255`，写成 `> 8` 会把整图当透明 → 超分输出全蓝剪影。
- spandrel 模型 `d.eval()` 包在 `ImageModelDescriptor`（非 nn.Module）上，推理时输入要 `.to(device)`；
  tile 高度不是 8 的倍数要 reflect-pad 再裁。
- SAM 眼睛 prompt 若点在虹膜上的框偏高，会把**眉毛/上眼皮**当眼；`eye` 的 bbox 要卡在
  `(406..452, 288..316)` / `(482..526, 293..320)`。
- 录制/批处理时若窗口可交互且系统鼠标在动：Godot 侧 `root.gui_disable_input = true`。
- 四套衣装的剑/手/头发**位置完全一致**（同底图换衣），不要按「构图不同」给 und1-3 单独重标剑位——
  会给 SAM 一个偏掉的提示框，结果只圈到剑穗或乱切。
- 本机 Cubism Editor 首次启动（`CubismEditor5.bat`）会在 `%APPDATA%/Live2D/Cubism5.3_Editor/` 生成配置；
  许可状态需要打开界面看标题栏（若为 FREE 版，导出 moc3 可用，但有 Free 版功能/商用限制）。

## 7. v0.2（2026-12-21 19:35）：已用 Editor 5.3 实际导出 `linshuang_0.moc3` 并在官方 Viewer 渲染成功

本机 `CubismEditor5.bat` 虽无 CLI，但用 Windows `user32` 鼠标键盘脚本（`SendInput`/`keybd_event`，临时助手已清）把 GUI 点了下来，整条链路已跑通：

1. 启动 `CubismEditor5.bat`（试用版剩余 43 天），窗口里载入 `linshuang_0_live2d`（12 个 ArtMesh，按标准模板自带 27 个参数）。
2. `文件 → 导出运行时文件 → 导出为 moc3 文件... (Ctrl+Alt+S)`：此时直接导出会弹「纹理集生成后调用」。
3. `建模 → 纹理集 → 编辑纹理集... (Ctrl+T)`：新建 纹理0，宽高都改 2048 → 确定 → `自动排版...` → 余量 3px / 布局对象 网格 / 倍率 自动设置 / 允许旋转 勾 → 确定 → 确定。
   - 自动排版把 12 个部件全部塞进 1 页 2048×2048 图集：`linshuang_0.2048/texture_00.png`（2.5MB）。
4. 再 `Ctrl+Alt+S` → 导出设置（输出版 支持SDK 5.3/Cubism5.3，勾 导出UserData(cdi3.json)，输出目标 1/1 2048px）→ 确定 → 保存框地址栏全选后粘贴完整路径 `E://Games//HeHuanZong//art//live2d_src//linshuang_0//linshuang_0.moc3` → 回车。
5. `文件 → 另存... (Ctrl+Shift+S)` → `linshuang_0_live2d.cmo3`（10.7MB，可回 Editor 继续编辑）。
6. 验证：用 `CubismViewer5.bat "E://Games//HeHuanZong//art//live2d_src//linshuang_0//linshuang_0.model3.json"` 打开
   → Viewer 5.3.05 正常载入并按 12 层顺序渲染出完整立绘（实拍：`预览/凌霜Live2D/8_moc3_CubismViewer实拍.jpg`）。

产物（`art/live2d_src/linshuang_0/`）：

| 文件 | 大小 | 说明 |
|---|---|---|
| `linshuang_0.moc3` | 14,976 B | 真 Cubism 5.3 模型（MOC3 头、12 ArtMesh） |
| `linshuang_0.model3.json` | 170 B | 指向 moc3 / texture_00.png / cdi3.json |
| `linshuang_0.cdi3.json` | 2.2KB | 27 个标准参数（ParamAngleX/Y/Z、ParamEyeLOpen/ROpen、ParamMouthOpenY…） |
| `linshuang_0.2048/texture_00.png` | 2.49MB | 2048×2048 RGBA 图集（12 部件自动排版） |
| `linshuang_0_live2d.cmo3` | 10.68MB | Editor 工程（可再改 Deformer/参数/物理后重导出） |

**当前局限（大实话）**：这份 moc3 是「12 张整图按原坐标叠放」，**没有 Deformer、没有参数关键帧绑定**——
27 个参数在，但动任何一个都不会让部件变形/位移；也没有物理。所以它现在等价于「能被 Cubism 运行时载入的静态立绘」。
要真正能动（眨眼/转头/身体摆/发丝物理），还得在 Editor 里做绑定（ArtMesh 挂 Warp / Rotation Deformer、
参数打关键帧、Physics settings）——这部分是纯 GUI 手工活，同样能用鼠标脚本逐步点，但步骤多、每步要截图校准。

## 8. Godot 侧接入（待办）
- 本机 Editor 安装目录只有 `Live2DCubismCoreJNI.dll`（JNI 封装），没有独立 `Live2DCubismCore.dll` 和头文件；
  要在 Godot 用官方 Core 需下载 **Cubism SDK for Native**，用 VS2022 + CMake 写 GDExtension（本机已有 VS2022、CMake）。

## 9. 进 Godot 运行时：v6.0 部件分层（2026-12-21）

moc3 是静态叠图（无 Deformer/绑定）且图集被缩到 ~40%，效果不佳 → 改为把分层直接接入 `scripts/live2d_model.gd`：

- `tools/live2d_c/step4_parts.py`：2048 分层 → `art/live2d_parts/linshuang_{0..3}/*.png`（1024×1403，预乘缩小 + RGB 最近色外扩 + 压边层 alpha dilate 2px）。
- `scripts/live2d_model.gd` v6.0：骨骼树（身体/剑/后发/头/双手）+ 自动眨眼 + RIG_EXPR 表情 + 垫底整图；接口不变。
- 预览台 `l2d_preview.gd` 增 `blink` 滑块；展示视频 `预览/凌霜Live2D/9_部件版_动作展示.{mp4,gif}`。
- Cubism Editor 导出的 moc3 仍保留在 `linshuang_0/` 作路线 C 产物；若要它真正可动，仍需在 Editor 里绑 Deformer/关键帧。

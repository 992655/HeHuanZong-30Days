# AI 分层实验 · ControlNet 对齐验证（2026-12-22）

目标：验证「AI 能不能在凌霜正装 canon（`art/cut/char/linshuang_0_fg.png`，864×1184）上补出像素级对齐的新层（无衣底体）」。
结论：**对齐成立**；颜色/掩码边缘是工程问题，可修。

## 下载与存量

- ControlNet：`xinsir/controlnet-union-sdxl-1.0` 的 `diffusion_pytorch_model.safetensors`
  → `D:/ComfyUI/models/controlnet/controlnet-union-sdxl.safetensors`（2.33 GB，75 秒 @31.7 MB/s，862 tensors）
- 已有：NoobAI-XL-v1.0 checkpoint、`sam_vit_b_01ec64.pth`、cv2/PIL/requests（ComfyUI venv）
- 启动：`D:/ComfyUI/venv/Scripts/python.exe D:/ComfyUI/main.py --listen 127.0.0.1 --port 8188 --disable-dynamic-vram`
- 每个任务实测 **20~29 秒**（864×1184，30 步，euler_ancestral/normal，cfg 5.0）

## 实验 1：Canny 直锁 + img2img（denoise 0.55，CN 0.85）

- 输入：fg 合成浅灰底 + `cv2.Canny(40,110)`（232803 个边缘像素）
- 结果：姿势/剑/头饰/头发位置与 canon **像素级重合**（见 `预览/AI分层实验/1_canny直锁_同图重绘对齐.jpg` 三栏：原图 / canny / 输出）
- 说明：denoise 0.55 只会改画风/肤色/细节，衣服还在——适合做"同姿势重绘"，不适合脱层。

## 实验 2：SAM 衣服掩码 + `SetLatentNoiseMask` 掩码重绘（denoise 1.0，CN 0.8）

- SAM 衣服掩码（box `[150,330,720,1150]` + 7 正点 + 5 负点）→ 373384 px，大半件袍子被囊括，袖摆/下摆有漏
- 管线：`LoadImage → VAEEncode → SetLatentNoiseMask` + `ControlNetApplyAdvanced(canny，mask 内清零) → KSampler(denoise 1.0)`
- 结果：衣服区重画成裸体躯干，**胸/腹/腰/肩位置落在原衣服轮廓内，对齐成立**；头/手/剑像素未动。
- 问题：① 掩码外残留原衣服碎片（袖摆/下摆漏选）；② mask 内颜色偏蓝（v2）；③ 接缝硬。

## 实验 3：掩码膨胀 25px + 暖肤 prompt + 负向禁蓝

- mask 膨胀 + 暖肤色 prompt（`warm peach skin`）+ 负向 `blue skin/blue cloth`：皮肤变暖、躯干完整
- 新问题：头发/头纱被划过 mask 的部分染蓝（v3）；v4 把 mask 顶部 y<340 清零 + 暖肤色填充后头发保住，但 body 外围多出一圈蓝色光环（原图浅蓝透明披帛在掩码边缘被续画成蓝边）

## 复现脚本（gitignore 内 `tools/_probe/`）

- `cn_layer_test.py`：实验 1（直接跑）
- `cn_mask_cloth.py`：SAM 生成衣服掩码 `cn_cloth_mask.npy`
- `cn_inpaint_test.py` / `cn_inpaint_test3.py` / `cn_inpaint_test4.py`：掩码重绘的 3 个版本
- 产物：`tools/_probe/cn_cmp_*.jpg`、`预览/AI分层实验/`（3 张入库）

## 下一步（要把它做成可用的层）

1. 掩码精细：SAM 多框/多 class 合并（裙摆、袖、披帛），并用 alpha 前景减去"头+手+剑"；膨胀后二次腐蚀消除蓝边
2. 两段式：先整衣→裸体底体（denoise 1.0），再用 canon 头/手做 `ImageCompositeMasked` 贴回
3. 产层后按现有管线 `step2`（SAM）拆成部件、`step4` 出 Godot 部件 PNG；或在引擎里直接用整幅底体做"裸体档"

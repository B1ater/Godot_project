# Dark Atelier — 恶魔轮盘工业暗室八屏终端 (Godot 4.7.2 Forward+)

基于 **Godot Engine 4.7.2 (`Forward Plus`)** 与 **GDScript** 完整复刻并质感升级的 2.5D 纸片立体书八屏终端机房工程。

## 快速运行
1. 使用 **Godot 4.7.2** 打开项目管理器，点击「导入」，选择本目录下的 `project.godot`。
2. 首次打开等待数秒自动导入 55 张手绘贴图、7 个无损 `.wav` 音效与中英双语等宽字体。
3. 按 `F5` 运行主场景 `res://scenes/Main.tscn`。

## 操作说明
- **主菜单**：移动鼠标触发 3D 视差；点击「走过去坐下 · 进入房间」或按 `Space / Enter` 沿三次贝塞尔路径走近坐下。
- **坐姿桌前（SEATED）**：
  - 鼠标移向左右边缘可非线性平滑转头与横移，扫视最外侧显示器、左侧服务器机柜与右侧大屁股 CRT 上的 `LT-09` 笔记本。
  - 点击任意屏幕或按数字键 `1~9` 推进留边特写（附 0.09s 极克制切台信号微抖）。
  - 按 `Esc` 起身返回主菜单。
- **单屏特写（FOCUS_MONITOR）**：
  - 直接点击屏幕内按钮即可操作 9 个独立 2x 高清 `SubViewport` 应用（点击相邻屏直接切镜，点击空白处退回桌前）。
  - 无需点击底部输入框即可**直接盲打指令**并按 `Enter` 执行；按 `Tab` 轮切下一屏；按 `Esc` 退回桌前。
  - 物理按键会同步点亮 3D 桌面 104 键机械键盘对应键帽并播放机械按键音效。

## 终端可用指令
- `help`：列出全部指令
- `status`：执行系统诊断（并自动勾选 `M-07` 任务清单第 4 项）
- `open 1` ~ `open 9`：切换镜头聚焦至指定屏幕（`9` 为右侧 CRT 顶笔记本）
- `light dim` / `light glow`：平滑切换极暗模式 / 保留微光模式（联动真灯光与指数雾密度）
- `flicker`：开关屏幕呼吸微闪
- `sanity`：喝一口咖啡（理智值 `+8%`，联动 `M-04` 波形振幅）
- `clear` / `exit`：清空终端日志 / 退回桌前

## 工程目录结构
- `project.godot`：Godot 4.7.2 Forward+ 工程配置
- `scenes/Main.tscn`：主场景（WorldEnvironment / RoomBuilder / Keyboard3D / MonitorRig / Camera3D / PostProcessLayer / HudLayer）
- `scripts/autoload/`：`Config.gd`（坐标/色板/预设）、`GameState.gd`（全局状态与指令）、`AudioManager.gd`（机械按键/UI 提示音/机房电流风扇无缝循环底噪）
- `scripts/scene/`：`RoomBuilder.gd`、`MonitorRig.gd`、`CameraController.gd`、`Keyboard3D.gd`、`Main.gd`
- `scripts/ui/`：`MonitorScreenUI.gd`（9 个屏内应用，含 M-03 动态旋转雷达与 M-04 示波器波形）、`HudLayer.gd`
- `shaders/`：`post_crt_grain.gdshader`（扫描线 + 暗角 + Overlay 亮度保护噪点 + 切屏信号微抖）、`screen_surface.gdshader`
- `assets/`：内嵌中英等宽字体（`DejaVuSansMono-Bold.ttf` + `DroidSansFallbackFull.ttf`）、55 张程序化手绘贴图（含 Normal/Roughness）与 7 个无损 `.wav` 音效

## 常用微调入口
- **后处理强度**：在 `Main.tscn` 选中 `PostProcessLayer/PostProcessRect`，于 Inspector 中直接调整 `grain_strength`、`scanline_strength`、`vignette_strength`、`bright_text_protection`。
- **灯光与曝光**：在 `scripts/scene/RoomBuilder.gd` 的 `_build_lights()` 中调整顶置钠灯 `AreaLight3D` 与八屏漫反射 `AreaLight3D` 能量。
- **机房底噪音量**：在 `scripts/autoload/AudioManager.gd` 中调整 `_ambient_player.volume_db`（默认 `-21.0` dB）。

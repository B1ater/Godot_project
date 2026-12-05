# Vigil 0.3.4 · 工业暗室值班终端

参赛工程使用 Godot 4.7.2。许可与第三方声明见本目录的 `LICENSE` 和 `LICENSES/`。公开发行版使用四段程序合成的原创键音。

基于 **Godot Engine 4.7.2 (`Forward Plus`)** 与 **GDScript** 完整复刻并质感升级的 2.5D 纸片立体书八屏终端机房工程。

## 快速运行
1. 使用 **Godot 4.7.2** 打开项目管理器，点击「导入」，选择本目录下的 `project.godot`。
2. 首次打开时等待 Godot 完成资源导入。工程内含 80 张贴图、27 个 WAV 音频文件与中英文字体，编辑器会在本地生成 `.godot/` 缓存。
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
- 输入模式下，M-06 与已解锁的 LT-09 可用 ↑/↓ 回看各自的有效命令，回到最新一项会恢复当前草稿。F4 在输入与数字键切屏之间切换；登录密码不进入历史。
- `check` 完成当天的自检，结果会记入 M-05 工作清单。
- `status` 查询实体、小车和便携终端的状态。
- `open 1` ~ `open 9`：切换镜头聚焦至指定屏幕（`9` 为右侧 CRT 顶笔记本）
- `light dim` / `light glow`：平滑切换极暗模式 / 保留微光模式（联动真灯光与指数雾密度）
- `flicker`：开关屏幕呼吸微闪
- `wol bot` 启动小车，`halt bot` 关闭小车，`bot eject` 和 `bot dock` 拆装其终端。
- `halt` 关闭桌面八屏。再次登录 M-06 或次日登录时，命令记录从本次问候重新开始。
- `rack` 与 `pump` 分别切换机柜与液冷运行模式。
- `clear` / `exit`：清空终端日志 / 退回桌前

## 音量与舒适度

从主菜单打开「设置」，可分别调节环境声、操作与提示音、音乐。默认均为 100%，即原混音；设为 0% 可单独静音。「恢复默认音量」不会改动日记存档，主菜单总静音也不会抹掉各项音量。首日 CAM-02 漏风仍只在原条件下出现。

「减少闪烁与抖动」默认关闭。开启后，切屏不抖，CRT 微闪暂停，回环用静态文字代替雪花，部分演出减去强闪或晃动。该选项独立于日记档，不改变关卡或 3D 远景；不是无闪光模式。

## 值班操作

- 点击 M-05 右上角「工作清单」，或按 `F2` 从值班桌面和各在线屏幕打开。清单先显示当前事项，停留片刻会给出具体操作。
- 小车穿门后可在出发镜头点击「跟随小车」，或在该镜头按 `F3`；不选的话镜头不会自动切换。
- 日记沿用原有存档，保存先校验临时文件，再替换正式档并保留上一份有效备份。读到备份时会在打开日记时提示。

- 首次登录的第三段引导会移到桌边日记本。左页用于存读档，右页可以记下线索。
- 在 M-01 的配电箱可以从左右任一端点击或拖线，接通另一侧同色端子。
- 首日在 CAM-02 看到挡板脱落后，可去 M-03 雷达点击任务提示，切到小车所在监控；小车未开机时会先切到 M-06（输入 wol bot）。修好 CAM-01 门禁后，从右门进入 CAM-02，切到该监控并开车靠近挡板，按 E。加固后，CAM-02、M-03 和 M-05 右上角清单都会显示完成。按住鼠标左键涂满方形挡板外围，或按回车逐边补齐。两种方式可混用，未涂满不会完成。完成两次后，之后的加固界面仍可以按空格快速完成。第二天如果加固与管道探索同时可用，Shift+E 直接进入管道。
- 在 M-05 的视频通话中输入有效房间号并回车。聊天记录会显示指令及 Lian 的回复，雷达和沿途监控可以看到她逐门移动。

## 工程目录结构
- `project.godot`：Godot 4.7.2 Forward+ 工程配置
- `scenes/Main.tscn`：主场景（WorldEnvironment / RoomBuilder / Keyboard3D / MonitorRig / Camera3D / PostProcessLayer / HudLayer）
- `scripts/autoload/`：`Config.gd`（坐标/色板/预设）、`GameState.gd`（全局状态与指令）、`AudioManager.gd`（机械按键/UI 提示音/机房电流风扇无缝循环底噪）
- `scripts/scene/`：`RoomBuilder.gd`、`MonitorRig.gd`、`CameraController.gd`、`Keyboard3D.gd`、`Main.gd`
- `scripts/ui/MonitorScreenUI.gd` 管理屏幕共用的供电覆层、缩放和光标时钟。`MonitorRig.gd` 根据 `Config.monitor_specs` 为九块屏幕选择应用。
- `scripts/ui/monitors/` 包含五类屏幕。五路监控共用 `CctvScreen.gd`，M-03 雷达、M-05 桌面、M-06 主终端和 LT-09 笔记本各有自己的脚本。M-05 的窗口与工作清单位于 `scripts/ui/VigilDesktopUI.gd`。
- `scripts/story/StoryDialogue.gd` 保存剧情与结局对白。`scripts/terminal/TerminalCommandRules.gd` 定义 M-06 的命令语法与纠错提示。`scripts/scene/PipeMap.gd` 管理管道路径和雷达坐标。
- `shaders/`：`post_crt_grain.gdshader`（扫描线 + 暗角 + Overlay 亮度保护噪点 + 切屏信号微抖）、`screen_surface.gdshader`
- `assets/` 存放字体、贴图、音频与界面主题。文件旁的 `.import` 保存 Godot 的导入设置。

## 运行路线回归测试

在工程根目录执行以下命令，使用与运行游戏相同版本的 Godot。测试覆盖日记存档、终端输入、工作清单、雷达、管道维修和九屏界面。剧情检查点的用法见 `tests/DEV_CHECKPOINTS.md`。

```sh
godot --headless --import
godot --headless --script res://tests/route_smoke.gd
```

## 常用微调入口
- **后处理强度**：在 `Main.tscn` 选中 `PostProcessLayer/PostProcessRect`，于 Inspector 中直接调整 `grain_strength`、`scanline_strength`、`vignette_strength`、`bright_text_protection`。
- **灯光与曝光**：在 `scripts/scene/RoomBuilder.gd` 的 `_build_lights()` 中调整顶置钠灯 `AreaLight3D` 与八屏漫反射 `AreaLight3D` 能量。
- **机房底噪音量**：在 `scripts/autoload/AudioManager.gd` 中调整 `_ambient_player.volume_db`（默认 `-21.0` dB）。

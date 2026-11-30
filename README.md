# Godot_project

## Godot 项目

[VILGIL_godot_4.7.2](./VILGIL_godot_4.7.2/) 存放各版完整 ZIP。[source](./VILGIL_godot_4.7.2/source/) 下每个子目录的名称都是对应 ZIP 去掉 `.zip` 后的文件名。选择所需版本，使用 Godot 导入该目录下的 `project.godot`。

| 仓库发布版 | 下载工程 ZIP | 查阅对应源码 |
| --- | --- | --- |
| [v1](https://github.com/B1ater/Godot_project/releases/tag/v1) | [vigil_godot_4.7.2_v5.zip](https://github.com/B1ater/Godot_project/releases/download/v1/vigil_godot_4.7.2_v5.zip) | [source/vigil_godot_4.7.2_v5/](./VILGIL_godot_4.7.2/source/vigil_godot_4.7.2_v5/) |

包名中的 `v5` 是工程原有的版本号，对应仓库的首个发布版 `v1`。

每个工程版本使用唯一的 ZIP 名称，大小写差异视为同名。PR 若覆盖、改名或删除已有 ZIP，或者新增重名版本，合并检查会拦截。

## Godot 工程迭代日志

下面是目前所有已交付项目压缩包的迭代日志：

**文件名：** `dark_atelier_godot_4.7.2.zip`\
**第几版:** 第 1 版（初始移植版）\
**增加了什么：** 完成 HTML 原型到 Godot 4.7.2 的 1:1 移植，搭建 2.5D 纸片立体书暗室机房、低照度 `AreaLight3D` 灯光、Overlay CRT 胶片颗粒、9 块 `SubViewport` 高清屏、104 键机械键盘联动与基础音频系统。

**文件名：** `vigil_godot_4.7.2.zip`\
**第几版:** 第 2 版（Vigil 核心玩法累计版）\
**增加了什么：** 更名为 Vigil 并重塑左侧 *Cry of Fear* 散光主菜单与黄金螺旋透视；修复顶部布线与笔记本/桌面穿模；重构 5 路 Sector-B 监控、示波器风格 2D 雷达与黑色瘦高怪物 AI（管道穿行与单次低概率突脸）；加入跨八屏复古屏保、12 秒无按键自动唤醒、M-06 登录与黄色密码便签、分批 BIOS 自检、桌面 8 屏缩放、右键返回；新增左下角绿色边框存档日记本（10 页×5 槽 + 绕开涂鸦随笔）、M-06 `halt` 关机指令、M-05 `备忘录.txt` 与只读怪物档案、进出主菜单微弱风声及机械键盘音效。

**文件名：** `vigil_godot_4.7.2_fix.zip`\
**第几版:** 第 3 版（报错修复版）\
**增加了什么：** 修复 `GameState.gd` 第 379 行 `get_desk_monitor_stage()` 中误植 `delta` 导致的解析报错，建立全工程静态作用域与 `res://` 路径自检，并启用独立版本文件名规避缓存。

**文件名：** `vigil_godot_4.7.2_v2.zip`\
**第几版:** 第 4 版\
**增加了什么：** 为左下角存档本增加二次点击确认「删除」存档功能；将 M-05 备忘录追加内容与十页随笔日记绑定至各自存档的独立世界线；进出主菜单风声音量下调 50%；从参考视频提取 4 组按键采样并做 900Hz 重度低沉滤波。

**文件名：** `vigil_godot_4.7.2_v3.zip`\
**第几版:** 第 5 版\
**增加了什么：** 将四组键盘音效彻底替换为参考视频的无滤波原始按键声（收窄音高浮动以贴近原声）；将进出主菜单的微弱风声音量再次减弱 15%（至 `-21.9 dB`）。

**文件名：** `vigil_godot_4.7.2_v4_1.zip`\
**第几版:** 第 6 版（架构重构版）\
**增加了什么：** 将 M-05 桌面抽离重构为独立 `VigilDesktopUI`，修复备忘录光标闪烁强行滚回底部、权限弹窗点击穿透与窗口遮挡，支持多窗口并存、点击置顶、拖顶栏移动、拖右下角缩放及打开文本窗口时滚轮优先滚动文档；将 `Main.gd` 的输入拆分为独立的鼠标输入流（`PointerInputController`）与键盘输入流（`KeyboardInputController`），并修正 `SubViewport` 拖拽坐标映射。

**文件名：** `vigil_godot_4.7.2_v5.zip`\
**第几版:** 第 7 版（当前最新）\
**增加了什么：** 在 M-05 桌面右上角新增常态隐藏、靠近滑出的工作清单（离开收回，支持固定）；新增第 1/2 天独立的「完成设备的自检」任务及 M-06 `check` 指令（已写入备忘录说明），完成后自动打绿勾；第 1 天完成后滑出「打卡下班」，点击播放全屏 `1 ▶▶ 2 ▶▶ ...` 像素时间轴过场动画并回到主菜单重置登录；游戏内时间改为与电脑系统时间同步，第 2 天日期由 `2048.11.29` 切为 `2048.11.30`，且第 2 天完成清单暂不弹出打卡下班按钮。

## 只读 HTML

[查阅 HTML 源码](https://github.com/B1ater/Godot_project/blob/reference/dark_atelier_dora_ssr.html) · [下载 HTML](https://github.com/B1ater/Godot_project/releases/download/v1/dark_atelier_dora_ssr.html)

HTML 原件保存在锁定的 `reference` 分支。下载后用浏览器打开，即可查看页面效果。

## 提交更新与下载旧版

1. 在新分支或 fork 中，把上一版源码复制到新的版本目录，例如 `VILGIL_godot_4.7.2/source/vigil_godot_4.7.2_v6/`，在新目录内修改。
2. 将该版本打包为同名 ZIP（例如 `vigil_godot_4.7.2_v6.zip`），放入 `VILGIL_godot_4.7.2/`。在同一个 PR 中提交新 ZIP、对应源码和上表中的新版本链接，保留历版文件。合并前，自动检查会比对 ZIP 和源码目录的文件路径与内容。
3. 合并后，在 [Releases](https://github.com/B1ater/Godot_project/releases) 为该提交创建新的发布版（例如 `v2`），将新 ZIP 加到草稿附件后发布。

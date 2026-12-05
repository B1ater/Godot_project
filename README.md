<a href="https://2026gamejam.osgame.org/"><img src="https://atompie.osgame.org/api/v1/promotions/9/revisions/14/image?file_id=2963" alt="2026 开源游戏开发大赛" width="100%" /></a>

# Vigil

![Godot 4.7.2](https://img.shields.io/badge/Godot-4.7.2-478CBF?style=for-the-badge)
[![代码许可 MIT](https://img.shields.io/badge/License-MIT-527A35?style=for-the-badge)](LICENSE)
[![原创资产 CC BY 4.0](https://img.shields.io/badge/Assets-CC%20BY%204.0-647B36?style=for-the-badge)](LICENSES/CC-BY-4.0.txt)

## 游戏介绍

你在一间地下设施的主控室值夜班。通过八块桌面终端和一台笔记本查看监控、雷达及值班任务，远程操纵巡检机器人修复设施，并从日记、终端和通话中拼出不断重演的夜班故事。场景采用 2.5D 纸片布景，操作发生在实时渲染的 3D 屏幕中。

## 操作说明

1. **Windows 10 / 11 x64**。下载 [Vigil-Windows-x64.zip](https://github.com/B1ater/Godot_project/releases/download/v3/Vigil-Windows-x64.zip)，完整解压后双击 `Vigil.exe`。请将同目录的游戏数据及配套文件一起保留。
2. **正常退出**。在桌前按 `Esc` 返回主菜单，选择「退出游戏」。也可以关闭游戏窗口。
3. **从源码启动**。使用 Godot 4.7.2 标准版导入 [参赛工程的 project.godot](./VILGIL_godot_4.7.2/source/vigil_godot_4.7.2_v0.3.4_submission/project.godot)，等待资源导入后按 `F5`。工程附有 `Windows Desktop` 导出预设，使用 Godot 对应版本的 Windows x64 发布模板即可导出。

| 操作 | 按键或鼠标 |
| --- | --- |
| 开始值班 | 点击「继续游戏」或按 `Enter` / `Space` |
| 环顾、查看与操作屏内按钮 | 移动鼠标，左键点击 |
| 切换屏幕、回桌前 | `1`–`9` 聚焦屏幕，`0` 回桌前，`Tab` 轮切屏幕 |
| 放大与返回 | 鼠标滚轮缩放，右键或 `Esc` 退回上一级视角 |
| 终端操作 | 输入指令后按 `Enter`，`↑` / `↓` 浏览命令历史，`F4` 切换输入与数字导航 |
| 任务清单与小车跟随 | `F2` 打开工作清单，`F3` 在可用的监控上跟随小车 |
| 控制小车与交互 | 在小车所在监控用 `WASD` 移动，靠近互动项按 `E` 或按画面提示点击 |
| 维修与管道 | 左键接线，校准环节按 `Space`。加固与管道入口同时可用时，`Shift+E` 进入管道 |
| 文档、日记与通话 | 在对应窗口点击、输入或滚动，日记本用于手动存档 |

详细控制和测试流程见[工程说明](./VILGIL_godot_4.7.2/source/vigil_godot_4.7.2_v0.3.4_submission/README.md)。

## 开源协议

| 范围 | 许可 | 署名 |
| --- | --- | --- |
| Vigil 0.3.4 参赛工程中团队有权授权的代码与工程配置 | [MIT](LICENSE) | Vigil 项目贡献者 |
| Vigil 0.3.4 参赛工程中团队有权授权的原创美术、文字和音效，包括参赛版合成键音 | [CC BY 4.0](LICENSES/CC-BY-4.0.txt) | Vigil 项目团队。复用时注明项目来源、许可和改动情况 |

## 第三方素材与组件

| 素材或组件 | 作者与来源 | 许可 | 用途 |
| --- | --- | --- | --- |
| Godot Engine 4.7.2 运行时 | [Godot Engine 及其贡献者](https://godotengine.org/license/) | [MIT](LICENSES/Godot-MIT.txt) 与[依赖声明](LICENSES/Godot-third-party.txt) | 场景、GDScript、渲染和输入音频 |
| DejaVu Sans Mono Bold 2.37 | [Bitstream、DejaVu 团队](https://github.com/dejavu-fonts/dejavu-fonts/tree/version_2_37) | [Bitstream Vera Fonts Copyright 与 DejaVu 声明](LICENSES/DejaVu-Sans-Mono.txt) | 终端等宽字形 |
| Droid Sans Fallback 1.00c | Google、Ascender Corporation、Steve Matteson | [Apache-2.0 和字体署名](LICENSES/Droid-Sans-Fallback-Apache-2.0.txt) | 中文字形回退 |
| Open Sans 等引擎内置字体 | [Godot 原始依赖声明](LICENSES/Godot-third-party.txt) | [Open Sans 的 SIL OFL 1.1](LICENSES/OFL-1.1-Open-Sans.txt)，其余见依赖声明 | 引擎默认与回退字形 |

本版沿用 Dark Atelier HTML 原型的场景构想和 Vigil 前序工程，开发记录中的 HTML 至 Godot 移植始于 2026 年 11 月 29 日。按参赛工程单独引入的图像、音频和字体文件计，当前核对到的第三方素材为 2 个字体文件，占 109 个文件的约 **1.8%**。Godot 及其内置资源在上表列出。

早期工程的四段键盘音效取样自 [dazidazi.com](https://dazidazi.com/)。该来源的再分发许可尚未核实，本版四个对应文件使用程序合成的原创键音。

## AIGC 声明

| 工具 | 使用内容 | 人工修改与核对 |
| --- | --- | --- |
| Google Gemini | 分析 HTML 原型并协助移植，起草和调试 GDScript、界面交互、场景及剧情演出，生成部分分镜和游戏贴图候选，协助整理开发日志 | 开发者确定玩法、交互及画面方向，对图像和分镜逐轮选用、修改或弃用，通过编辑器运行和反馈修正问题 |
| OpenAI Codex | 本次参赛版本的仓库整理、说明撰写、授权文件归档、原创键音合成、Windows 导出和校验 | 按开发者提供的工程、素材来源和授权方向制作，在 Godot 4.7.2 中核对回归测试和打包结果 |

[Gemini 开发过程记录](https://share.gemini.google/r0Mn0inEtEsC)

## Godot 项目

[VILGIL_godot_4.7.2](./VILGIL_godot_4.7.2/) 存放各版完整 ZIP。[source](./VILGIL_godot_4.7.2/source/) 下每个子目录的名称都是对应 ZIP 去掉 `.zip` 后的文件名。选择所需版本，使用 Godot 导入该目录下的 `project.godot`。

| 仓库发布版 | 下载工程 ZIP | 查阅对应源码 |
| --- | --- | --- |
| [v1](https://github.com/B1ater/Godot_project/releases/tag/v1) | [vigil_godot_4.7.2_v5.zip](https://github.com/B1ater/Godot_project/releases/download/v1/vigil_godot_4.7.2_v5.zip) | [source/vigil_godot_4.7.2_v5/](./VILGIL_godot_4.7.2/source/vigil_godot_4.7.2_v5/) |
| [v2](https://github.com/B1ater/Godot_project/releases/tag/v2) | [`vigil_godot_4.7.2_v14_clean.zip`](https://github.com/B1ater/Godot_project/releases/download/v2/vigil_godot_4.7.2_v14_clean.zip) | [`source/vigil_godot_4.7.2_v14_clean/`](./VILGIL_godot_4.7.2/source/vigil_godot_4.7.2_v14_clean/) |
| [v3](https://github.com/B1ater/Godot_project/releases/tag/v3) | [Vigil 0.3.4 参赛工程 ZIP](https://raw.githubusercontent.com/B1ater/Godot_project/v3/VILGIL_godot_4.7.2/vigil_godot_4.7.2_v0.3.4_submission.zip) | [参赛工程源码](./VILGIL_godot_4.7.2/source/vigil_godot_4.7.2_v0.3.4_submission/) |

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
**第几版:** 第 7 版\
**增加了什么：** 在 M-05 桌面右上角新增常态隐藏、靠近滑出的工作清单（离开收回，支持固定）；新增第 1/2 天独立的「完成设备的自检」任务及 M-06 `check` 指令（已写入备忘录说明），完成后自动打绿勾；第 1 天完成后滑出「打卡下班」，点击播放全屏 `1 ▶▶ 2 ▶▶ ...` 像素时间轴过场动画并回到主菜单重置登录；游戏内时间改为与电脑系统时间同步，第 2 天日期由 `2048.11.29` 切为 `2048.11.30`，且第 2 天完成清单暂不弹出打卡下班按钮。

**文件名：** `vigil_godot_4.7.2_v14_clean.zip`\
**第几版:** 第 8 版\
**增加了什么：** 这次修改增加了一些东西如下：

工作清单与天数过场：在 M-05 桌面右上角新增常态隐藏、靠近滑出的工作清单（支持固定），游戏时间改为与电脑系统时间同步；第 1 天清单包含「完成设备的自检（新增 check 指令）」「用指令启动小车」「控制小车修复门禁电源」「前往 CAM-04 房间修复控电柜螺丝」「给小车关机」共 5 项，全部完成后滑出「打卡下班」并播放全屏对称时间轴（... ▶▶▶ 1 ▶▶▶ 2 ▶▶▶ ...）过场动画回到主菜单重置登录，日期从 2048.11.29 切换为 2048.11.30。

六轮巡检机器人与傲娇台词：在 M-01 引入可远程操控的六轮机器人，支持在 M-06 终端通过 wol bot / halt bot 开关机（三套不重复轮换的「本尊」风格颜文字语录）及 bot eject / bot dock 拆装外置橙屏终端；开机后在 M-03 雷达显示实时绿点，聚焦对应监控可用 WASD 驾驶，10 秒无操作冒乱糟糟气泡、20 秒在房内自动巡游，重新操控即停并冒开心气泡。

场景交互、小任务与透视优化：在 M-01 后门旁新增门禁配电箱（靠近泛橙光按 E 或点击进入 4 线修理，通电后 CAM-01 绿灯亮起并解锁 Lv.2 绿门穿梭，红门禁入）；在 CAM-04 右侧斜墙挡板后新增控电柜（空格定时「润滑修复老旧螺丝」小任务）；修正全部侧墙绿灯透视并为所有门刷上带透视的红色斜体房名涂鸦；支持数字键 1~9 切屏（9 为笔记本）、0 回桌面及小车跨房 7 秒双行提示；M-06 密码登录新增按时段问候祝语；存档本小黑涂鸦旁新增 214748\*\*\*\* 气泡。

小黑互顶、击飞与第 2 天纸条彩蛋：修复小车与小黑的纵深图层排序并加入碰撞互顶（静止被顶冒 > < ! 气泡）；靠近小黑泛橙框按 E 可轻跳击飞（击飞后房内逃跑、3/5 次主动钻管道离房、6 秒未续击恢复原逻辑）；第 1 天小黑突脸改为仅桌面视角连续停留 5 秒或 10 秒触发且整局仅一次；第 2 天第 2/3 次赶走小黑掉落纸条，靠近按 E 切特写查看「密码：2147483648」并自动写入 M-05 备忘录只读栏与终端播报。

第 2 天主线剧情、管道探索与守护战：第 2 天点击「打卡下班」弹出硬锁红框警告并置灰按钮，随后依次触发「观察雷达（M-03 停留 3 秒后额外绿标在管道跳变 3+1 次并弹窗追加排查任务）」与五房橙光管道交互；按 E 进入 2D 第一人称管道探索（右上角迷你雷达），在异常管道停留 3 秒触发鱼眼静止系 MAD、麦克风弹窗、摇晃 MAD 与 guy/lian 相认；带出房间后触发当前真实房间背景的无声小黑钻管静止系 MAD 与宝可梦式回合制守护战（40HP/20HP、防御减伤反伤、第 4 回合必杀技击退）。

Lian 视频通话与时间重塑：战后 Lian 取走含 Lv.2 权限的便携终端（小车耗尽关机），M-03 雷达新增绿色 LIAN 图标，M-05 弹出挂断会生气弹回（8 秒后自动消气）的 Lian 视频通话窗口（统一左眼白色医用眼罩，监控小人同步佩戴，叠加实时房间背景与每 10 秒摆 3 秒动作的微笑/比耶/歪头思索动态演出），支持直连键盘输入房间号指挥她转移；若小黑撞见 Lian，则播放无声静止系 MAD 并冻结暂停其余所有画面，点击「时间重塑」后播放纯净白噪音与全屏白雪花复位。

## 只读 HTML

[查阅 HTML 源码](https://github.com/B1ater/Godot_project/blob/reference/dark_atelier_dora_ssr.html) · [下载 HTML](https://github.com/B1ater/Godot_project/releases/download/v1/dark_atelier_dora_ssr.html)

HTML 原件保存在锁定的 `reference` 分支。下载后用浏览器打开，即可查看页面效果。

## 提交更新与下载旧版

1. 在新分支或 fork 中，把上一版源码复制到新的版本目录，例如 `VILGIL_godot_4.7.2/source/vigil_godot_4.7.2_v6/`，在新目录内修改。
2. 将该版本打包为同名 ZIP（例如 `vigil_godot_4.7.2_v6.zip`），放入 `VILGIL_godot_4.7.2/`。在同一个 PR 中提交新 ZIP、对应源码和上表中的新版本链接，保留历版文件。合并前，自动检查会比对 ZIP 和源码目录的文件路径与内容。
3. 合并后，在 [Releases](https://github.com/B1ater/Godot_project/releases) 为该提交创建新的发布版（例如 `v2`），将新 ZIP 加到草稿附件后发布。

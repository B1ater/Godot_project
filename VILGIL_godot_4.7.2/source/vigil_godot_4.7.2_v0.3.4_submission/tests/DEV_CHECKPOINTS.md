# 《Vigil》开发跳转与统一验收

开发入口只在隔离工程生效，不在正式菜单出现。普通项目或发布版会拒绝执行。快速查看节点不能替代从开局跑一遍。

1. 解开定版 ZIP 到一个临时新目录。不要覆盖原工程。
2. 在副本的 `project.godot` 的 `[application]` 下，用唯一名字替换 `config/name`，例如 `"Vigil-DevQA-20261205-A"`；加上 `config/use_custom_user_dir=true`，以及同名的 `config/custom_user_dir_name="Vigil-DevQA-20261205-A"`。
3. 用 Godot 导入该副本，再从副本目录执行：`godot --path . --script res://tests/dev_checkpoint.gd -- pipe`。可用 `pipe`（第二天管段）、`rescue`（M-05 指挥 Lian）、`danmaku`（弹幕战）、`corridor`（终章走廊）、`loop`（回环分岔）、`water`（真结局水域）。普通验收从副本主场景启动，不加跳转参数。

## 常用键
数字 1–9 切屏，Tab 轮切，Esc 退一层；F2 工作清单，F3 可选跟车，F4 切换终端输入/切屏；小车 WASD，E 交互。挡板加固可左键拖动或回车逐边补齐。终章自动镜头无需输入；病房用点击或回车继续，水域 WASD + 鼠标，Esc 打开离场菜单。

## 放行顺序
先无窗口跑 `tests/route_smoke.gd`，再从空档实际走完整路线与同一回环的双结局，参照 `PLAYTEST_ENDINGS.md`。最后用同一硬件和窗口尺寸记录桌前九屏、监控特写和终章的帧率/卡顿；只针对测到的瓶颈优化。
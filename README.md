# Godot_project

## Godot 项目

[VILGIL_godot_4.7.2](./VILGIL_godot_4.7.2/) 存放各版完整 ZIP。[source](./VILGIL_godot_4.7.2/source/) 是供 PR 审查的工程源码。使用 Godot 打开其中的 `project.godot`，运行步骤见[工程说明](./VILGIL_godot_4.7.2/source/README.md)。

仓库首个发布版为 [v1](https://github.com/B1ater/Godot_project/releases/tag/v1)，对应原始压缩包 [vigil_godot_4.7.2_v5.zip](https://github.com/B1ater/Godot_project/releases/download/v1/vigil_godot_4.7.2_v5.zip)。包名中的 v5 是工程原有的版本号。

## 只读 HTML

[查阅 HTML 源码](https://github.com/B1ater/Godot_project/blob/reference/dark_atelier_dora_ssr.html) · [下载 HTML](https://github.com/B1ater/Godot_project/releases/download/v1/dark_atelier_dora_ssr.html)

HTML 原件保存在锁定的 `reference` 分支。下载后用浏览器打开，即可查看页面效果。

## 提交更新与下载旧版

1. 在新分支或 fork 中修改 `VILGIL_godot_4.7.2/source/`，向 `main` 提交 PR，由仓库所有者或受邀协作者合并。
2. 准备发布新版时，在同一个 PR 中把新 ZIP 以独立文件名加入 `VILGIL_godot_4.7.2/`，保留目录中已有的 ZIP。
3. 合并后，在 [Releases](https://github.com/B1ater/Godot_project/releases) 为该提交创建新的版本标签（例如 `v2`），将新 ZIP 加到草稿附件后发布。每个已发布版本都有独立下载页。

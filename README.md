# Godot_project

## Godot 项目

[VILGIL_godot_4.7.2](./VILGIL_godot_4.7.2/) 存放各版完整 ZIP。[source](./VILGIL_godot_4.7.2/source/) 下每个子目录的名称都是对应 ZIP 去掉 `.zip` 后的文件名。选择所需版本，使用 Godot 导入该目录下的 `project.godot`。

| 仓库发布版 | 下载工程 ZIP | 查阅对应源码 |
| --- | --- | --- |
| [v1](https://github.com/B1ater/Godot_project/releases/tag/v1) | [vigil_godot_4.7.2_v5.zip](https://github.com/B1ater/Godot_project/releases/download/v1/vigil_godot_4.7.2_v5.zip) | [source/vigil_godot_4.7.2_v5/](./VILGIL_godot_4.7.2/source/vigil_godot_4.7.2_v5/) |

包名中的 `v5` 是工程原有的版本号，对应仓库的首个发布版 `v1`。

每个工程版本使用唯一的 ZIP 名称，大小写差异视为同名。PR 若覆盖、改名或删除已有 ZIP，或者新增重名版本，合并检查会拦截。

## 只读 HTML

[查阅 HTML 源码](https://github.com/B1ater/Godot_project/blob/reference/dark_atelier_dora_ssr.html) · [下载 HTML](https://github.com/B1ater/Godot_project/releases/download/v1/dark_atelier_dora_ssr.html)

HTML 原件保存在锁定的 `reference` 分支。下载后用浏览器打开，即可查看页面效果。

## 提交更新与下载旧版

1. 在新分支或 fork 中，把上一版源码复制到新的版本目录，例如 `VILGIL_godot_4.7.2/source/vigil_godot_4.7.2_v6/`，在新目录内修改。
2. 将该版本打包为同名 ZIP（例如 `vigil_godot_4.7.2_v6.zip`），放入 `VILGIL_godot_4.7.2/`。在同一个 PR 中提交新 ZIP、对应源码和上表中的新版本链接，保留历版文件。合并前，自动检查会比对 ZIP 和源码目录的文件路径与内容。
3. 合并后，在 [Releases](https://github.com/B1ater/Godot_project/releases) 为该提交创建新的发布版（例如 `v2`），将新 ZIP 加到草稿附件后发布。

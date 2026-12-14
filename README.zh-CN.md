# 间谍任务循环 · Spy Repeat

[![Steam 创意工坊当前订阅人数及公开评分](https://raw.githubusercontent.com/civs6-mods/.github/main/assets/workshop/SpyRepeat.zh-CN.svg)](https://steamcommunity.com/sharedfiles/filedetails/?id=3852443670) [![最新版本](https://img.shields.io/github/v/release/civs6-mods/SpyRepeat?include_prereleases&sort=date&label=%E6%9C%80%E6%96%B0%E7%89%88%E6%9C%AC&color=2563a1)](https://github.com/civs6-mods/SpyRepeat/releases) [![GitHub 下载量](https://img.shields.io/github/downloads-pre/civs6-mods/SpyRepeat/total?label=GitHub%20%E4%B8%8B%E8%BD%BD%E9%87%8F&color=08765f)](https://github.com/civs6-mods/SpyRepeat/releases)

**简体中文** · [English](README.md) · [Steam 创意工坊](https://steamcommunity.com/sharedfiles/filedetails/?id=3852443670) · [下载 v1.0.0](https://github.com/civs6-mods/SpyRepeat/releases/tag/v1.0.0) · [问题反馈](https://github.com/civs6-mods/SpyRepeat/issues)

![间谍任务循环](workshop/media/01-banner.png)

后期间谍多，不必每轮重新安排。开启循环，同一任务自动续派；每名间谍独立开关。

**当前版本：1.0.0 正式版。** 已发布 Steam 创意工坊，GitHub 安装包使用同一套运行文件。

如果它帮你省下了反复安排间谍任务的时间，欢迎点一下右上角的 **⭐ Star**，支持这个开源项目。谢谢！

## 功能

- 同一任务、同一目标自动接下一轮，关闭总览也会继续运行。
- 每名间谍单独控制；关闭循环不打断当前任务。
- 反间谍持续保护你选择的区域。
- 遇到晋升、逃跑、调动或目标失效时暂停，等待你处理；悬停开关可查看状态。

成功率、收益和风险保持原版。模组不会代选晋升或逃跑路线，不会自动关闭结果弹窗，也不会无限重复「获取来源」。

## 实机截图

**抽取资金到期后，自动续派下一轮。**

![进攻任务自动续派](workshop/media/02-offensive-repeat.jpg)

**选中间谍，通过单位栏的小齿轮开关循环。**

![单位栏循环齿轮](workshop/media/03-unit-gear.jpg)

**多名间谍，各自控制。**

![五名间谍总览](workshop/media/04-spy-overview.jpg)

[查看 HD / BES 总览截图](workshop/media/05-hd-switches.jpg) · [图片来源与版本](workshop/media-guide.zh-CN.md)

## 安装与使用

推荐在 [Steam 创意工坊](https://steamcommunity.com/sharedfiles/filedetails/?id=3852443670)订阅，等待下载完成，再到「额外内容 → 模组」启用「间谍任务循环 / Spy Repeat」。

1. 先按原版流程选择并接受任务。
2. 在「间谍活动 → 间谍」中勾选对应间谍的「自动循环」，或选中间谍，点击单位栏的小齿轮。

齿轮金色表示开启，白色表示关闭。从左到右的按钮顺序为「＋｜循环齿轮｜原有操作按钮」。任务简报和反间谍选区不添加勾选框；接受任务不会自行开启循环。

需要手动安装时，下载 [Release 中的 SpyRepeat-1.0.0.zip](https://github.com/civs6-mods/SpyRepeat/releases/tag/v1.0.0)，退出游戏后，将解压出的 `SpyRepeat` 文件夹放入游戏 `Mods` 目录。Windows 常见位置是 `文档/My Games/Sid Meier's Civilization VI/Mods`，确认文件位于 `Mods/SpyRepeat/SpyRepeat.modinfo`。手动安装与工坊订阅任选一种，避免重复安装。

从源码安装则复制仓库的 `mod` 文件夹并重命名为 `SpyRepeat`。安装不需要 Python 或 Node.js。

## 使用与兼容

暂不支持联机及热座。

## 存档与语言

使用过本模组的旧存档可升级并保留循环设置。首次添加本模组，建议新开局。

游戏内支持简体中文、English；工坊页面提供 12 种语言。

## 开发与验证

需要 Python 3.10+ 和 Node.js 20+，在仓库根目录运行：

```sh
npm ci
python scripts/verify.py
python scripts/test.py
python scripts/package.py
```

生成 `dist/SpyRepeat-1.0.0.zip`。`release-manifest.json` 记录正式版 8 个运行文件的 SHA-256；游戏文件保留原有字节和换行。GitHub Actions 自动运行校验、离线回归和打包。

| 目录 | 内容 |
| --- | --- |
| `mod/` | 完整可安装的 Lua/XML 源码 |
| `tests/` | 执行实际源码的离线回归 |
| `scripts/` | 文件校验、测试和打包 |
| `docs/` | 规则、验收记录与历史测试截图 |
| `workshop/` | 已发布的多语言文案、封面及图集 |

[更新记录](CHANGELOG.md) · [循环规则与 UI 适配](docs/BEHAVIOR.zh-CN.md) · [实机与离线验证范围](docs/VERIFICATION.zh-CN.md)

## 反馈与参与

欢迎在工坊评论区或 [GitHub Issues](https://github.com/civs6-mods/SpyRepeat/issues) 反馈，附相关模组、复现步骤及 `Lua.log` / `Modding.log`。翻译、测试和 Lua/UI 改进也欢迎参与，详见[参与说明](CONTRIBUTING.md)。

原创代码采用 [MIT](LICENSE)。游戏素材和截图的权利归各自权利人。本项目不是 Firaxis、2K、Aspyr 或 HD 制作组的官方作品。

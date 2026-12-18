<div align="center">

# mpv-danmaku

**在 mpv 里搜索、加载和管理多源弹幕**

基于 [Tony15246/uosc_danmaku](https://github.com/Tony15246/uosc_danmaku) v2.2.0 的增强分支

[![License](https://img.shields.io/badge/license-MIT-informational?style=flat-square)](LICENSE)
[![Base](https://img.shields.io/badge/base-uosc__danmaku%20v2.2.0-blueviolet?style=flat-square)](https://github.com/Tony15246/uosc_danmaku)
[![UI](https://img.shields.io/badge/UI-uosc-2ea043?style=flat-square)](https://github.com/tomasklaen/uosc)
[![Danmaku](https://img.shields.io/badge/%E5%BC%B9%E5%B9%95-%E5%BC%B9%E5%B9%95play-00ADD8?style=flat-square)](https://www.dandanplay.com/)

</div>

在 mpv 中按 `Ctrl+D` 搜索番剧，选择来源和集数后即可加载弹幕。插件支持原生 mpv 菜单，uosc 可以提供更完整的控制栏按钮。

## 下载

[下载最新版插件 ZIP](https://github.com/Scholarpei/mpv-danmaku/releases/latest/download/mpv-danmaku.zip)

[查看发布记录](https://github.com/Scholarpei/mpv-danmaku/releases)

## 功能概览

![多源弹幕聚合播放示例](images/example.jpg)

### 多源搜索

输入片名，同时搜索弹弹play、B 站、腾讯视频、优酷、爱奇艺、芒果 TV、巴哈姆特、animeko 等来源。结果按来源分组，选好一集后可以返回搜索结果，继续叠加其他来源的弹幕。

<details>
<summary>查看全部来源和搜索后缀</summary>

在片名后加上后缀即可限定搜索范围，例如 `葬送的芙莉莲|bili`。

- 弹弹play 默认参与搜索，多服务器可用 `@备注` 指定。
- B 站 `|bili`、巴哈姆特 `|baha`、animeko `|ako`、AcFun `|acf`
- 腾讯视频 `|tx`、优酷 `|yk`、爱奇艺 `|iq`、芒果 TV `|mg`、埋堆堆 `|mdd`
- ezdmw `|ezd`、girigirilove `|ggl`、爱壹帆 `|ayf`、次元城 `|cyc`、OmoFun `|omf`
- 360kan 电视剧 `|ds`、电影 `|dy`、国漫 `|dm`
- MacCMS 采集站 `|mac`，需先配置 `maccms_servers`

</details>

### 弹幕整理

- 相似弹幕自动合并并显示 `×N`
- 弹幕过密时先缩小字号，再按权重减少数量
- 黑名单、简繁转换、顶部和底部弹幕转滚动都可以在播放中调整

### 换集续载

记录过一次的来源可以按文件夹自动续载。将 `auto_load` 设为 `yes` 后即可启用。B 站多分 P 合集支持粘贴一次链接匹配整季，下一集弹幕还可以提前写入缓存。

### 时间轴与检查

多源弹幕支持时间轴关联、人工校准和分段调整。进度条上方可以显示弹幕密度曲线，点击峰值即可跳转到高能片段。

### 缓存与离线

重播时优先读取本地缓存。网络不可用时，部分来源还能使用过期缓存。

## 快速开始

### 1. 放置插件

退出 mpv，把 ZIP 中的 `uosc_danmaku` 文件夹完整放进当前 mpv 配置目录的 `scripts` 文件夹。最终路径应为 `scripts/uosc_danmaku/main.lua`。

| 环境 | 配置目录中的目标位置 |
| --- | --- |
| Windows 默认配置 | `%APPDATA%/mpv/scripts/uosc_danmaku/` |
| Windows 便携版 | `portable_config/scripts/uosc_danmaku/` |
| Linux / macOS | `~/.config/mpv/scripts/uosc_danmaku/` |

### 2. 搜索和播放

1. 用 mpv 打开视频。
2. 按 `Ctrl+D`，确认或修改预填的片名。
3. 回车搜索，用方向键和回车选择来源、条目和集数。
4. 按 `Ctrl+J` 开关弹幕，`Ctrl+M` 打开弹幕总菜单。

从总菜单也可以添加网络弹幕链接或本地 XML、ASS 文件。

推荐使用带 Lua 和内置 console 的 mpv 0.41 或更新版本。联网搜索需要系统可以运行 `curl`。安装、升级、隐私和排错步骤见 [INSTALL.md](INSTALL.md)。

默认通过项目维护的 API 代理访问弹弹play开放弹幕网络，不需要注册账号或填写 AppId、AppSecret。代理有缓存和访问频率限制，请不要用于批量抓取。

### 3. 可选配置

弹幕合并和智能密度控制默认开启。按 `Ctrl+M` 进入「弹幕过滤」即可调整。

**自动续载**默认关闭。将[示例配置](uosc_danmaku.conf.example)复制到 mpv 配置目录下的 `script-opts/uosc_danmaku.conf`，把 `auto_load=no` 改为 `auto_load=yes`。已有配置时只需修改这一项。请将同一部剧的各集放在单独的文件夹里。

**uosc 控件**可选。在 `script-opts/uosc.conf` 的 `controls` 列表中加入 `button:danmaku` 和 `button:danmaku_menu`，即可从控制栏打开搜索和总菜单。

## 隐私提示

搜索关键词会发送到配置的弹幕服务和所选来源。自动匹配可能使用文件名、时长和视频片段哈希。配置目录中的 `danmaku-history.json` 和 `danmaku-cache` 可能包含观看记录，请不要随项目一起公开。

## 致谢与许可

本项目采用 [MIT 许可证](LICENSE)。感谢 [uosc_danmaku](https://github.com/Tony15246/uosc_danmaku)、[uosc](https://github.com/tomasklaen/uosc) 和[弹弹play](https://www.dandanplay.com/)。弹幕合并与密度控制参考 [pakku.js](https://github.com/xmcp/pakku.js)，时间轴对齐参考 [danmu_api](https://github.com/huangxd-/danmu_api)，拼音字典来自 [pinyin-data](https://github.com/mozillazg/pinyin-data)。

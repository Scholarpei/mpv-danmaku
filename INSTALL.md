# mpv-danmaku 快速安装

推荐带 Lua 和内置 console 的 mpv 0.41 或更新版。在线搜索需要系统能运行 curl，可用 curl --version 检查。无需单独安装 Lua、Python、uosc 或懒人包。

1. 退出 mpv，打开正在使用的配置目录。Windows 默认是 %APPDATA%/mpv，如 mpv.exe 旁已有 portable_config 则用它。Linux 和 macOS 通常用 ~/.config/mpv。缺少 scripts 就新建。
2. 将压缩包里的 uosc_danmaku 文件夹整个放进 scripts，确认文件位置是 scripts/uosc_danmaku/main.lua。不要再套一层文件夹。已有旧版时先将它移出 scripts，保留自定义 black.txt 和历史记录。
3. 用 mpv 打开一集视频，按 Ctrl+D，修改预填片名，回车搜索，用方向键和回车选择来源下的条目和集数，Esc 退出菜单。只搜 B 站可输入 葬送的芙莉莲|bili。
4. Ctrl+M 打开弹幕总菜单，可从源添加本地 XML 或网络链接。Ctrl+J 开关弹幕，J 仍切换字幕。离线试用可将同名 XML 放在超过一分钟的视频旁，首次播放按 Ctrl+J。

自动续载默认关闭。需要时把本目录的 uosc_danmaku.conf.example 复制到配置目录的 script-opts 文件夹，改名为 uosc_danmaku.conf，按注释调整。已有配置请合并所需行。开启自动加载后请保持弹幕开关开启，自动加载会跳过不足 60 秒或低于 23 fps 的视频。

搜索会向第三方服务发送关键词，自动匹配可能发送文件名、时长和视频片段哈希。配置目录下的 danmaku-history.json 和 danmaku-cache 可能包含观看记录，请勿公开。卸载时退出 mpv，移走插件目录，按需清理配置和记录。

按键无响应请检查目录层级、脚本自动加载、内置 console 和自定义 input.conf。搜不到时检查 curl、网络，换中文片名或其他来源。更新请从发布页下载新版。

https://github.com/Scholarpei/mpv-danmaku/releases/latest

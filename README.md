<div align="center">

# mpv-danmaku

**多源弹幕聚合搜索 · 刷屏自动合并 ×N · 文件夹记忆一次配置全季续载**

基于 [Tony15246/uosc_danmaku](https://github.com/Tony15246/uosc_danmaku) v2.2.0 的个人增强分支

[![License](https://img.shields.io/badge/license-MIT-informational?style=flat-square)](LICENSE)
[![Base](https://img.shields.io/badge/base-uosc__danmaku%20v2.2.0-blueviolet?style=flat-square)](https://github.com/Tony15246/uosc_danmaku)
[![Algorithm](https://img.shields.io/badge/%E7%AE%97%E6%B3%95%E5%8F%82%E8%80%83-pakku.js-orange?style=flat-square)](https://github.com/xmcp/pakku.js)
[![UI](https://img.shields.io/badge/UI-uosc-2ea043?style=flat-square)](https://github.com/tomasklaen/uosc)
[![Danmaku](https://img.shields.io/badge/%E5%BC%B9%E5%B9%95-%E5%BC%B9%E5%BC%B9play-00ADD8?style=flat-square)](https://www.dandanplay.com/)

</div>

**[下载最新版插件 ZIP](https://github.com/Scholarpei/mpv-danmaku/releases/latest/download/mpv-danmaku.zip)** · [安装与排错](INSTALL.md) · [版本记录](https://github.com/Scholarpei/mpv-danmaku/releases)

原生 mpv 可直接使用。把 ZIP 里的 `uosc_danmaku` 文件夹放进配置目录的 `scripts`，重新打开视频，按 **Ctrl+D** 搜索。

---

![mpv 多源弹幕聚合播放示例：pakku 合并后的 ×N 刷屏弹幕 + uosc 控制栏](images/example.jpg)

原版 uosc_danmaku 解决了「**在 mpv 里加载弹幕**」；本分支在此基础上继续解决三个问题：

- **弹幕去哪找** → 一个关键词聚合搜索弹弹play + 腾讯 / 优酷 / 爱奇艺 / 芒果 / B站 / 巴哈姆特 / animeko / 埋堆堆 / AcFun / ezdmw / girigirilove / 爱壹帆 / 次元城 / OmoFun 等全部来源，多源弹幕可叠加播放
- **弹幕太多太重复怎么办** → 移植 [pakku.js](https://github.com/xmcp/pakku.js) 的相似度合并引擎与智能密度控制
- **每集都要重新加载怎么办** → 文件夹级弹幕记忆：配过的源换集自动续载，B站多分P合集粘贴一次链接全季自动匹配

合并与密度控制默认开启，文件夹自动续载需设置 `auto_load=yes`，同时提供 uosc「弹幕过滤」菜单在播放中随时调整。

> [!NOTE]
> 插件默认通过项目维护的 API 代理 `https://danmaku-api.152468.xyz` 访问弹弹play开放弹幕网络，普通用户无需注册账号、无需配置 AppId/AppSecret。代理包含缓存和访问频率限制，请勿用于批量抓取。

## 目录

| | |
|---|---|
| [支持的弹幕源](#支持的弹幕源) · [特色功能](#特色功能) | [与上游的关系](#与上游的关系) · [快速上手](#快速上手) |
| [新增配置项速查](#新增配置项速查) | [运行时菜单与脚本消息](#运行时菜单与脚本消息) · [测试](#测试) · [致谢](#致谢) |

---

## 支持的弹幕源

弹幕搜索菜单（默认 <kbd>Ctrl</kbd>+<kbd>d</kbd>）输入关键词即**并发聚合搜索全部来源**、结果按源分组；各源弹幕可同时叠加播放，换集自动续载：

| 弹幕源 | 接入方式 | 单搜后缀 | 备注 |
| --- | --- | --- | --- |
| 弹弹play 开放弹幕网络 | 默认 API 代理，开箱即用 | `@备注` 选服务器 | 走项目维护代理，无需注册；可自设多个 `api_server` 并发先到先用，亦兼容 [danmu-api 自建服务](#自建弹幕服务器danmu-api-兼容)；搜索优先打无 25 条上限的 `/api/v2/search/episodes`（v2），服务器不放行时自动回退 `/api/v2/search/anime`（详见[弹弹play 搜索端点](#弹弹play-搜索端点v2-与回退)） |
| 腾讯视频 | 直连 | `\|tx` | 公开搜索接口，搜剧 → 选集一步到位 |
| 优酷 | 直连 | `\|yk` | 版权内容直连（站外条目自动过滤），花絮 / 预告剔除 |
| 爱奇艺 | 直连 | `\|iq` | 分集列表直接取自搜索响应，超长剧集（1000+ 集）无截断 |
| 芒果TV | 直连 | `\|mg` | 综艺按月分页并发，预告与衍生内容剔除 |
| B站 | 直连 | `\|bili` | WBI 签名搜索（番剧 + 影视两路），PGC 分集仅列正片；投稿 BV 链接可从源添加，URL 在线播放可自动加载 |
| 巴哈姆特动画疯 | 直连 | `\|baha` | 台湾繁体番剧（关键词自动简→繁）；分集接口对大陆时段性开窗，稳定使用需配台湾 / 香港代理 |
| animeko | 直连 | `\|ako` | [open-ani](https://github.com/open-ani/animeko) 社区弹幕（Bangumi 元数据），与弹弹play弹幕池互补，多节点自动降级 |
| 埋堆堆 | 直连 | `\|mdd` | TVB 港剧粤语弹幕，粤语 / 国语版本分列 |
| AcFun | 直连 | `\|acf` | A站 ACG 弹幕（搜索页 BigPipe 解析，合集分P + 多P视频），断网过期缓存兜底 |
| ezdmw | 直连 | `\|ezd` | E站弹幕网在线动漫弹幕站，当季新番同步，B站格式弹幕，多季番按「第N季M集」呈现（集数键 S1=纯集数、S2+=季×10000+集） |
| girigirilove | 直连 | `\|ggl` | girigiri愛動漫繁体向动漫弹幕站，与巴哈繁体弹幕互补；搜索/线路表走站方 SPA 同源 JSON 接口，多线路（繁中/简中/杜比）各自独立弹幕池，选集菜单列首条线路 |
| 爱壹帆 | 直连（App API 逆向） | `\|ayf` | 海外华人流媒体，番剧分区弹幕（该站以影视为主，搜索结果标注媒体类型自挑）；App 签名随版本可能变化，接口域名集中写文件头 |
| 次元城 | 直连 | `\|cyc` | B站风格番剧弹幕站（自研站，弹幕量全直连源第一梯队：热门番单集 800+ 条持续流入）；接口全链零签名仅需 `x-app-name` 头，英文关键词直达；域名轮换看官方发布页 cycity.pro |
| OmoFun | 直连（App API 逆向） | `\|omf` | 番剧弹幕站（弹幕仅 App 端，网页端已下线）；响应体加密（自定义字母表 base64 + AES-256-ECB）与 query 签名均随 App 版本可能变化，域名经 DoH TXT 发现跟随站方轮换，密钥与接口细节集中写 `modules/omofun_parse.lua` 文件头 |
| 360kan | 聚合 | `\|ds` `\|dy` `\|dm` | 电视剧 / 电影 / 国漫三路，覆盖爱腾优芒B站源 |
| MacCMS 采集站 | 需配置 [`maccms_servers`](#弹幕源搜索) | `\|mac` | 搜索采集站收录内容，适合自建影视站（选站要求见[多源聚合搜索](#多源聚合搜索)） |
| dmku 系兜底 | `fallback_server` | — | B站 / 爱腾优条目 extcomment 与直连均失败后的最后兜底；多服务器逗号分隔顺序尝试（公共实例见[下方](#公共兜底服务器)） |

**直连源通用能力**：多源叠加播放 · 文件夹记忆换集续载 · 多源加载状态 OSD 逐源汇总 · 源管理菜单标注真实提供方（腾讯视频 / 优酷 / maccms·某站 等，而非笼统的「用户添加」）。

---

## 特色功能

| 🔍 [多源聚合搜索](#多源聚合搜索) | 📺 [文件夹弹幕记忆](#文件夹弹幕记忆) |
|---|---|
| 关键词并发搜[全部来源](#支持的弹幕源)、结果按源分组，多源弹幕叠加播放 | 配过的源换集自动续载；B站合集粘贴一次链接全季匹配 |
| 🔀 [pakku 弹幕合并](#pakku-式弹幕合并) | 📉 [智能密度控制](#智能密度控制) |
| 四通道相似度合并，重复刷屏收拢为一条 **×N** | 弹幕过密先自动缩小字号，仍超限才按权重丢弃 |
| 🎛️ [弹幕过滤菜单](#弹幕过滤菜单) | 🖥️ [自建弹幕服务器](#自建弹幕服务器danmu-api-兼容) |
| 合并 / 密度 / 简繁 / 黑名单播放中实时调节 | danmu-api 兼容服务一行配置接入 |
| 🔥 [高能时间轴](#高能时间轴) | |
| 淡淡的高能曲线吸附在进度条上方、同进同出（几何/显隐/淡出同步复刻），点击即跳名场面 | |

### 多源聚合搜索

弹幕搜索菜单（默认 `Ctrl+d`）**直接输入关键词即聚合搜索全部来源**（完整列表见[支持的弹幕源](#支持的弹幕源)；未配置 `maccms_servers` 时采集站组自动跳过），结果按来源分组展示、一眼区分不同站；追加 `|` 后缀则只搜单一来源（复刻自 [danmaku-anywhere](https://github.com/Mr-Quin/danmaku-anywhere) 的源实现）：

| 后缀 | 搜索源 |
| --- | --- |
| （无） | 全源聚合：并发搜全部来源，按源分组显示；空结果的组隐藏、失败的组显示错误行，整体 10s 到点齐展示 |
| `\|ds` / `\|dy` / `\|dm` | 360kan 聚合：电视剧 / 电影 / 国漫，覆盖爱腾优芒B站源 |
| `\|tx` | 腾讯视频 |
| `\|yk` | 优酷 |
| `\|iq` | 爱奇艺 |
| `\|mg` | 芒果TV |
| `\|bili` | B站（番剧 + 影视） |
| `\|baha` | 巴哈姆特动画疯 |
| `\|ako` | animeko |
| `\|mdd` | 埋堆堆 |
| `\|acf` | AcFun |
| `\|ezd` | ezdmw（E站弹幕网） |
| `\|ggl` | girigirilove（girigiri愛動漫） |
| `\|ayf` | 爱壹帆（站点 iyf.tv；源标识沿用 yfsp.tv 链接，两种域名粘贴均可识别） |
| `\|cyc` | 次元城（cycani.org） |
| `\|omf` | OmoFun（lanerc.life） |
| `\|mac` | MacCMS 采集站（需配置 [`maccms_servers`](#弹幕源搜索)） |

- 聚合与非 dandanplay 源的条目选中后，弹幕获取自动走现有管线：先尝试各 `api_server` 的 extcomment，失败回退域名直连（腾讯条目即直连腾讯弹幕接口），最后由 `fallback_server`（dmku / danmu.icu 协议，多服务器顺序尝试）兜底；animeko / 埋堆堆 / AcFun / ezdmw / girigirilove / 爱壹帆 / 次元城 / OmoFun 这类弹弹play 不支持的域名会跳过 extcomment 直接直连，不浪费等待
- **弹弹play 搜索无 25 条上限**（v2 端点 + 自动回退）：搜索优先打 `/api/v2/search/episodes?anime=&v2=true`，服务器不放行时按台回退 `/api/v2/search/anime` 并记住能力——详见[弹弹play 搜索端点](#弹弹play-搜索端点v2-与回退)
- **选集菜单多选**：点击集数后菜单保持打开，已添加集数高亮标注（hint 追加「已添加」、底部计数），可点「↩️ 返回搜索结果」换下一个源叠加——一次搜索配齐多源，无需重复搜索；**同源单选**：每个源同一时刻只保留最新选中的一集（换选即替换——旧集弹幕源被驱逐、标记清除，与弹弹play 的按集拉取语义一致），跨源叠加不受影响
- **换集自动续载（多源并行）**：选过的剧记入文件夹历史，换集时全部源一起按集数差自动定位续载，详见[文件夹弹幕记忆](#文件夹弹幕记忆)
- `|tx` 顺手修复了腾讯弹幕颜色恒为白色的问题：接口的 `content_style` 实为字符串化 JSON，渐变弹幕取首色呈现
- `|yk` 顺带给 `sites/youku.lua` 补了 cna 本地生成兜底：优酷弹幕接口不校验 cna 来源，`log.mmstat.com` 被广告 DNS 拦截时不再整源失败
- `|mac` 的采集站地址需自备：在资源站导航 / 站点首页找到形如 `https://caiji.example.com` 的站点根地址填入 `maccms_servers`，脚本自动请求其 `/api.php/provide/vod/` 标准采集接口（MacCMS10 格式）；多站逗号分隔，并发搜索、结果按站点标注；多播放来源组会先出「播放来源」菜单再列集
- **采集站选站注意**：本源的弹幕取自剧集链接对应的平台播放页，公开采集站大多只提供自托管 m3u8 链接（选集后会提示「未获取到任何弹幕」，兜底服务明确不支持 m3u8），因此适合 `vod_play_url` 中带平台播放页链接（`v.qq.com` 等）的站点——常见于自建影视站。验证方法：浏览器打开 `{站根}/api.php/provide/vod/?ac=detail&wd=测试词`，查看返回 JSON 里 `vod_play_url` 是否含平台域名

### 文件夹弹幕记忆

在一个文件夹里配过一次弹幕，之后同文件夹任意一集播放时自动定位续载（随上游 `auto_load` 生效，与全自动弹幕填装同一开关；要求一个文件夹内只有同一部剧）。

**① 全源并行续载 —— 所有弹幕源通用**

```text
第 1 集搜索选中 dandanplay 剧集 + 腾讯 + animeko …
        │
        ▼ 按源各记一条（extras 表，同源覆盖、互不挤占），dandanplay 的集数记录独立保留
        │
播放同文件夹任意一集 ──→ 全部源一起按集数差自动定位续载、弹幕叠加加载
```

- 覆盖弹弹play 与全部直连源（腾讯 / 优酷 / 爱奇艺 / 芒果 / B站 / 巴哈 / animeko / 埋堆堆 / AcFun / ezdmw / girigirilove / 爱壹帆 / 次元城 / OmoFun / 360kan / 采集站），旧格式单源记录自动迁移
- **逐源集数锚点**：各源记录在选择当时所在的文件名（`extras[].fname` / `episodeId_fname`），续载差值按各源自己的锚独立推算——多源异步续载时快源先落盘会把文件夹级锚（`fname`/`episodeNumber`）移到当前集，若共用全局差值，重载 / 换集后慢源会按旧集数加载（落后一集）；老记录无锚自动回退全局差值
- **续载显示 = 源端真实标题**：各源加载成功后，「已关联弹幕」/「弹幕源统计」/ OSD 汇总显示该源实际匹配到的分集标题（弹弹play 分集表 `episodeTitle`、各站剧集列表自己的标题，含副标题），不再显示本地文件名推算的「第N话」冒充——匹配错集一眼可见
- **弹弹play 续载校验**：换集续载不再按 `episodeId + 集数差` 盲算（目标落到源分集表之外时会加载到别的条目却显示成功），而是经服务器分集表（`/api/v2/bangumi`，会话缓存换集零重复请求）按锚点定位真实 episodeId 与标题；目标集不存在（如本地第 26 集而源条目只有 25 集）时如实报错「第N话不存在（该源共M话）」并自动兜底搜索，不写错误记忆；仅分集表拿不到（网络失败）时回退旧算术并标注「（未校验）」
- 多源续载时同一 OSD 位置逐源汇总加载状态：提供方 + 《标题》截断 + 集数 + 条数，未到标等待、失败折 ✗（详见[其它增强](#其它增强)）

**② B站多分P合集智能匹配 —— [`bilibili_series_memory`](#bilibili_series_memory)**

B站多分P合集（多季混排、剧场版夹杂的投稿）不用每集贴一次链接：

```text
第 1 集播放时粘贴一次 https://www.bilibili.com/video/BVxxxx
        │
        ▼ 记入文件夹级记忆（每文件夹最多 3 个视频，按最近使用淘汰）
        │
播放同文件夹任意一集 ──→ 自动匹配对应分P并加载弹幕
```

匹配链按优先级仲裁，任一环节失败都不影响其他弹幕源加载：

| 环节 | 规则 |
| --- | --- |
| ① 分P标题打分 | 解析分P标题中的季/集（`【S3】09`、`第9话`、`24（OVA）`…）与本地文件名比对；显式季与本地季矛盾直接排除；特殊篇（OVA/PV/番外…）降权 |
| ② 时长校验 | 分P时长与本地时长差 ≤120s 加分、>300s 减分，平局时时长裁定；锚点差值落点有 600s 硬门（容纳 BD/WEB 剪辑差异） |
| ③ 集数差锚点 | 以最近一次匹配到的（分P页号, 当时集数）为锚，按集数差推算页号仲裁歧义——应对本地文件名解析不出季数、或合集投稿把多季混排的情况；落点编号按「锚点处分P编号 ↔ 本地集数」的相对偏移校验，两季合并合集（分P按合集内序号、本地文件按全局集数，或反之）亦能对上 |

- 三种模式（[`bilibili_series_memory`](#bilibili_series_memory)）：`off` 关闭 / `add`（默认，与弹弹play弹幕叠加）/ `first`（B站优先，匹配失败自动回退弹弹play）
- 汇总显示B站投稿自己的标题与分P标题（`bilibili《【XX字幕组】某番合集》03 2694条`），核对是否匹配到正确分P：分P标题应与当前集数对应（与其它源显示的 `第N话` 对照）——投稿标题来自B站 view 接口，取不到时回退本地文件夹标题
- 各B站源的延迟与屏蔽状态写入记忆，跨集自动继承
- 在「从源获取弹幕」菜单中删除B站源时自动清除对应记忆；也可绑定快捷键一键清除（[`clear-bilibili-record`](#运行时菜单与脚本消息)）
- 仅支持普通投稿（BV/av 链接）；番剧 `ep`、课程 `cheese` 链接与 `b23.tv` 短链仍按单集添加，不进入记忆

**③ 下一集弹幕预取（追番零等待）—— [`prefetch_next_episode`](#prefetch_next_episode)**

锚点机制既然能算出「下一集各源该加载什么」，就能提前把它拉回来：当前集播到 ~90% 且播放列表下一项在同文件夹时，提前把下一集全部源的弹幕拉进[磁盘缓存](#danmaku_cache)（不渲染、不写 sources/history）；换集时既有加载流程缓存命中秒载。

```text
当前集播放至 90%
        │
        ▼ 按文件夹记忆锚点推算下一集：弹弹play episodeId、各直连源集数、B站合集分P
        │
提前拉弹幕写入磁盘缓存 ──→ 换集时缓存命中秒载（OSD 标注「缓存」）
```

- 取数走各源正式加载的同款接口与缓存键（`ep:` / `ext:` / `cid:` / `ako:` / `mdd:` / `acfmap:`+`acf:` / `ezd:` / `ggl:` / `ayf:` / `cyc:` / `omf:`），换集时必然对得上键；弹弹play 预取与续载同口径经分集表校验定位下一集真实 episodeId，目标越界（源没有该集）不盲预取；预取失败或某源无缓存触点（360kan）时换集照常走网络，不影响加载
- 仅 `auto_load` 与弹幕磁盘缓存均开启时生效；仅本地文件夹场景（URL 播放不预取）；每文件只评估一次
- 覆盖弹弹play、B站合集记忆、腾讯 / 优酷 / 爱奇艺 / 芒果 / B站番剧 / 巴哈 / 采集站（经 extcomment 缓存）、animeko、埋堆堆、AcFun、ezdmw、girigirilove、爱壹帆、次元城、OmoFun

### pakku 式弹幕合并

时间窗口内语义重复的弹幕合并为一条，以 **×N** 显示数量，字号随合并数对数放大——弹幕墙变成一条醒目的大字，而不是 20 条一模一样的小字：

```text
合并前    哈哈哈哈      哈哈哈哈      哈哈哈哈      哈哈哈哈哈
合并后    哈哈哈哈 ×5
```

四条相似度通道，命中任一即合并：

| 通道 | 捕捉场景 | 示例 |
| --- | --- | --- |
| 归一化后完全相同 | 忽略末尾标点、多余空格、全半角差异 | 「太好看了」vs「太好看了！！」 |
| 字符多重集距离 | 重复字符长短不一 | 「哈哈哈哈」vs「哈哈哈哈哈」 |
| 拼音谐音距离 | 同音错别字刷屏 | 「泪目」vs「累目」 |
| 环形二元组余弦 | 同一句话的长短变体 | 任意长度的「2333…」刷屏 |

- 相似度强度四档（[`merge_similarity`](#merge_similarity)）：`off` / `light` / `medium`（默认，对齐 pakku 官方阈值）/ `strong`
- 「2333」「6666」类刷屏可由 [`merge_forcelist`](#merge_forcelist) 规则归一后再合并
- 简繁转换发生在合并**之前**：繁简互为变体的弹幕（「淚目」vs「泪目」）转换后同文，走精确通道稳定合并，不依赖拼音字典恰好覆盖两种字形
- 合并发生在黑名单与密度控制**之前**，×N 计数基于原始弹幕量，屏蔽词不缩水计数
- 加载完成 OSD 提示合并统计：「已合并 N 条相似弹幕（A→B）」
- 拼音谐音通道依赖 `dicts/pinyin_chars.lua`（GB2312 共 6763 字）与补充表 `dicts/pinyin_chars_ext.lua`（GBK 扩展共 14131 字，覆盖咲、凪、雫等日式汉字与繁体字），均由 [pinyin-data](https://github.com/mozillazg/pinyin-data) 生成（`tools/gen_pinyin_dict.py`）；主字典缺失时该通道自动禁用，补充表删除仅收窄覆盖面，其余通道不受影响

### 智能密度控制

弹幕太密时不直接删除，而是 pakku 的两段式策略——**先变小，再消失**：

```text
视觉密度 dispval 超过软阈值 ──→ 等比缩小当条字号（最多缩到 1/√3）
        │
        ▼ 仍超过硬阈值（恒为软阈值的 2 倍）
按概率丢弃：未合并弹幕没有任何保护（先死）
           ×N 合并弹幕受双重保护：合并数 (√N−1)/5 + 全片权重排名（最多再减 0.25）
```

- 视觉密度值综合文本长度与字号，按每条弹幕**真实显示区间**（滚动 `scrolltime` 秒、固定 `fixtime` 秒）滑动窗口累计
- 强度三档（[`density_level`](#density_level)）：`loose`（80/160）/ `medium`（默认，50/100）/ `strict`（30/60）
- 上游原有的「同屏上限 + 随机丢弃」（B站播放器行为）保留为 `simple` 简单模式，`off` 完全关闭
- 加载完成 OSD 提示干预统计：「智能密度：缩小 N 条，丢弃 M 条」

### 高能时间轴

一条**淡淡的弹幕密度平滑曲线**吸附在 uosc 进度条上方，与进度条同进同出——不占注意力，但一眼看清全片哪里在刷屏，找名场面不再靠拖进度条碰运气：

```text
                                            ① 21:20
        ②            ③ ④          ⑤        ▏
▂▄▆▄▂▁▁▂▄████▆▄▂▁▁▂▄▆█▆▄▂▁▁▂▄▆▅▄▂▁▁▂▄▆▆▄▂▁▁▂▄ ← 淡淡的热度曲线
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━ ← uosc 进度条
```

- **与进度条同步吸附**：uosc 不对外暴露时间轴状态，本模块按其源码在本地复刻 Timeline 模型——曲线基线贴进度条条带顶（含边条），横向铺满条带左右缘，尺寸随 `timeline_size` / 全屏 `scale_fullscreen` / 窗口边框等 uosc 配置实时跟随；条带从常驻 progress 线展开到全高时曲线随之升降，如同从进度条里「长出来」
- **显隐同步**：鼠标邻近渐入渐出（`proximity_in/out`，controls 按钮行同计）、`timeline_persistency` 持久化（如暂停常显）同样点亮曲线、uosc 菜单打开（curtain）即隐、无时长（直播）即隐；uosc 缺席时回退「底部条带触发 + 0.4s 宽限」旧模型
- **极简形态**：无面板底/表头/轴刻度/常驻文字——只有低透明度填充曲线、一条细描边、①②③… 峰值小旗标；当前进度由进度条自身指示，不重复。视觉风格三选一（[`density_timeline_style`](#高能时间轴-1)）：**融彩**（默认，去饱和热度渐变：钢灰→雾青→沙金→珊瑚）/ **静墨**（近白单色，透明度编码强度）/ **月白**（淡青单色）
- **鼠标直达**：悬停曲线区出现 1px 提示线与时间浮签（靠近峰值时显示 ①+时间），**点击即跳转到该处**（峰值 16px 内自动吸附）；`m` 切换弹幕量↔视觉密度口径（合并 ×N 计回社区刷屏量），为仅存的键盘操作
- **入口**：随进度条悬停出现（主要）、弹幕设置总菜单「高能时间轴」、`toggle_density_timeline` 脚本消息（可绑 `input.conf`，或设 `density_timeline_key`）固定显示——手动固定不受显隐驱动，但几何仍跟随进度条（收起时曲线落座于常驻 progress 线之上）
- 点击路由与 uosc 兼容：曲线可见期间注册非强制 `MBTN_LEFT` 绑定，uosc 在场时经其点击转发链抵达、缺席时直接命中；点在 uosc 元素上仍由 uosc 处理
- 显隐瞬间取弹幕池快照：播放中调整延迟 / 过滤后，重新唤出即刷新；智能密度控制在极密处的丢弃会低估绝对峰值数，但高能点排名不受影响

### 弹幕过滤菜单

新增的 uosc 子菜单（也可从弹幕设置总菜单进入），播放中随时调整、立即生效，无需改配置重启：

| 菜单项 | 可调值 | 对应配置 |
| --- | --- | --- |
| 弹幕合并 | 开 / 关 | `merge_enabled` |
| 合并时间窗口 | 5 / 10 / 20 / 30 / 60 / 120 秒 | `merge_tolerance` |
| 拼音谐音合并 | 开 / 关 | `merge_pinyin` |
| 相似度强度 | 禁用 / 轻微 / 中等 / 强力 | `merge_similarity` |
| 简繁转换 | 不转换 / 简体 / 繁体 | `chConvert` |
| 顶部弹幕转滚动 | 关 / 全部 / 自动按宽度 | `convert_top_to_scroll` |
| 底部弹幕转滚动 | 关 / 全部 / 自动按宽度 | `convert_bottom_to_scroll` |
| 转换宽度阈值 | 800 ~ 2400 px | `scroll_threshold` |
| 密度控制 | 关闭 / 简单 / 智能 | `density_control` |
| 智能密度强度 | 宽松 / 中等 / 严格 | `density_level` |
| 同屏弹幕上限 | 不限 / 20 ~ 100 | `max_screen_danmaku` |
| 黑名单过滤 | 开 / 关 | `blacklist_enabled` |
| 重载黑名单 / 打开文件位置 | 动作 | `blacklist_path` |

> [!TIP]
> 菜单中的调整仅本次播放生效（与样式菜单一致），长期方案请写入 `uosc_danmaku.conf`。

### 自建弹幕服务器（danmu-api 兼容）

[danmu-api](https://github.com/huangxd-/danmu_api) 聚合爱腾优芒B站等平台弹幕、兼容弹弹play API 规范，本脚本可将其直接作为 `api_server` 使用，零额外代码配置：

```ini
# 先部署服务（Docker 示例，默认端口 9321、默认 token 87654321）：
#   docker run -d -p 9321:9321 logvar/danmu-api:latest
# 再把地址填进 api_server 即可：
api_server=http://192.168.1.5:9321
```

- 端点兼容 `/api/v2/search/anime`、`/api/v2/search/episodes`、`/api/v2/match`、`/api/v2/bangumi`、`/api/v2/comment/{id}`、`/api/v2/extcomment`——本脚本的哈希匹配 / 搜索匹配 / URL 取弹幕全流程可用
- **token 是 URL 路径前缀**：服务端自定义 token 后填 `api_server=http://host:9321/你的token`（默认 token 可省略），URL 拼接方式天然兼容
- 对 `api.dandanplay.net` 的 AppId/Signature 签名头只按域名自动附加，第三方服务器自动免签
- 可与其它服务器逗号分隔混排、`|` / `#` 追加备注，多服务器并发先到先用
- 其 XML 输出为B站格式（本脚本默认请求 JSON，不受影响）
- 其 `/api/v2/search/episodes` 实现无 25 条结果上限且带 `hasMore` 截断标志——作为 `api_server` 时本脚本的弹弹play 搜索自动走 v2 端点（见[弹弹play 搜索端点](#弹弹play-搜索端点v2-与回退)），免探测回退

### 弹弹play 搜索端点（v2 与回退）

弹弹play 搜索按服务器逐台选用端点：

- **优先 `/api/v2/search/episodes?anime={关键词}&v2=true`**——官方 v2 搜索端点，**无 25 条结果上限**（旧 `/api/v2/search/anime` 每次最多 25 条，宽关键词易截断）；`hasMore=true` 表示结果集被截断（该端点无翻页参数，只能收窄关键词），分组尾部会出一行提示
- **不放行的服务器自动回退**：响应形状不含 `animes`/`hasMore` 键（如默认代理对白名单外端点返回 404 `Unsupported API`）即判不支持，立刻改打 `/api/v2/search/anime` 重试该服务器；结论按服务器记入会话级能力记忆——默认代理用户仅首次搜索多一次 404 往返，之后零成本；自建 [danmu-api](#自建弹幕服务器danmu-api-兼容) 已实现 v2 端点，配好即自动生效
- 网络失败 / 超时不算「不支持」证据，不下结论只影响当次（下次仍先探测）；v2 响应内嵌的分集列表有意不用，选集恒走 `/api/v2/bangumi/{id}`（与旧端点同一流程，官方语义下内嵌列表可能截断）
- 兼容性注：官方 `api.dandanplay.net` 整域对本项目测试网络 403（IP 屏蔽），v2 响应形状以 Kazumi / danmu-api 实现交叉核对；`/api/v2/bangumi/bgmtv/{bgmId}`（Bangumi 条目直映射弹弹番剧）因默认代理与自建 danmu-api 均无实现且官方直连不可达，暂不接入

### 公共兜底服务器

`fallback_server`（dmku / danmu.icu 协议）支持**逗号分隔的有序列表**，依次尝试直到任一成功，全部失败才上报失败；默认 `https://dmku.hls.one`。可按需增删以下公共实例（第三方维护，可用性无保证，顺序即优先级；2026-10 实测仅 dmku.hls.one 存活，其余域名解析已失效或拒绝匿名访问，如后续恢复可自行加回）：

| 服务器 | 地址 | 2026-10 实测 |
| --- | --- | --- |
| dmku.hls.one | `https://dmku.hls.one` | ✅ 存活（默认） |
| danmu.icu | `https://api.danmu.icu` | ❌ DNS 已失效 |
| fc.lyz05.cn | `https://fc.lyz05.cn` | ❌ 403 拒匿名 |
| se.678.ooo | `https://se.678.ooo` | ❌ DNS 已失效 |
| danmu.56uxi.com | `https://danmu.56uxi.com` | ❌ DNS 已失效 |
| dm.lxlad.com | `https://dm.lxlad.com` | ❌ DNS 已失效 |

### 其它增强

- **黑名单 2.0**：在合并**之后**按簇过滤——只有簇的显示文本命中规则才整簇丢弃，个别成员含屏蔽词但显示文本干净的簇保留完整 ×N 计数；实际过滤时 OSD 提示「黑名单：过滤 N 条」；匹配前统一繁→简规范化（规则加载时同样规范化），与简繁显示档位解耦——显示「不转换/转繁体」时简体规则依旧生效，繁体书写的规则也能命中简体文本；支持菜单热重载与一键打开文件位置；`blacklist_path` 相对路径解析失败时自动回退到脚本目录（把 `black.txt` 放脚本目录、从任意位置启动 mpv 都能找到），conf 中带引号的路径值亦兼容
- **屏蔽此文本**：「弹幕内容」菜单逐条动作——把选中弹幕（含合并簇显示文本，剥离引擎 ×N 后缀）按整行字面匹配自动转义写入黑名单并热重载，重复屏蔽会提示且不重复写入；内容菜单同时显示合并簇的 ×N 数量，菜单动作按弹幕原始位置精确索引（过滤后不漂移）
- **固定弹幕转滚动**：顶部/底部弹幕可转换为滚动弹幕并加 `↑`/`↓` 前缀（pakku 惯例）；`auto` 模式只转宽度超过阈值的，短弹幕保留原样
- **×N 字号对数增长**：合并数量越多字号越大，但增量递减，并受上限约束——`min(merge_fontsize_max, fontsize + round(merge_fontsize_growth × ln N))`
- **简繁转换运行时切换**：弹幕文本默认转简体显示，可在过滤菜单三态切换；转换在收集阶段进行（合并作用于转换后文本）；黑名单匹配独立规范化为简体，规则用简繁任一体书写均可命中；导出 XML 仍保留原文（源数据不参与转换）
- **弹幕磁盘缓存**：网络弹幕按 episodeId/cid/extcomment URL/animeko episodeId/埋堆堆分集 uuid/巴哈 sn 落盘（[`danmaku_cache_*`](#danmaku_cache)），TTL 内二刷不发网络包秒加载、断网自动用过期缓存兜底；容量超限按最旧淘汰，总菜单可一键清空；配合[下一集预取](#文件夹弹幕记忆)实现追番换集零等待
- **多源加载状态汇总**：多源并行加载 / 续载时，同一 OSD 位置动态汇总各源状态——提供方 + 《标题》截断 + 集数 + 条数，未到标等待、失败折 ✗ 不再各自弹错；手动搜索 / 自动匹配 / URL 播放 / 本地 xml / 重放 / 兜底所有加载路径统一口径
- **弹幕源统计**：弹幕设置总菜单新增「弹幕源统计」——当前视频全部弹幕源逐源呈现（✓ 成功条数 / ○ 合法无数据 / ✗ 失败含具体原因 / … 等待中），点开展开详情子菜单（完整 URL、来源、缓存来源（磁盘/过期兜底/网络）、屏蔽、手动延迟、时间轴校正、错误全文）；顶部汇总源计数与管线统计（合并 / 黑名单 / 智能密度 / 最终渲染条数）。统计台账覆盖全部加载路径（含手动搜索 / 粘贴 URL 的静默会话留痕），站点直连失败的具体原因（如「没有找到弹幕分段」）入库不再 OSD 一闪而过，菜单开着时加载到货原地刷新
- **弹幕源时长对比**：统计列表逐源显示 `时长 24:05（+5秒）`，顶部显示当前 mpv 视频总时长；点开源可查看两端时长和差值。差值 = **源视频总时长 − 当前视频总时长**，`+5秒` 表示源视频更长 5 秒，`-5秒` 表示更短，相同显示 `0秒`。按秒四舍五入，超过一小时显示 `H:MM:SS`。B站（所选分P/番剧/课程）、爱奇艺、优酷、芒果TV、埋堆堆和 AcFun 优先复用元数据，打开统计时为缺失项异步补查；缓存和历史记录可恢复已知时长。爱壹帆经站点 iyf.tv 的网页公开签名播放接口取正片总时长（按链接 videoId 核对分集，站点对同一分集使用不同分集键时仍以 videoId 为准；排除广告/预览）；次元城默认按 agefans Enhance 的公开共享账号流程自动取得会话，通过网页 v2 分集播放接口读取实际媒体时长，无需手动配置；也可用 `cyc_auth_header_file` 覆盖为自己的会话。girigirilove 额外读取播放清单或最多两段各 1 MiB 的 MP4 文件头尾，取得实际媒体时长；animeko 按对应 Bangumi 分集显示 `参考 24:30（+17秒）`，目录参考与源视频实测分开呈现，不写入实际视频时长。未提供可靠视频时长的源显示“时长未知”，详情中的“时长说明”会注明已知原因（如次元城公开播放地址解析失败、OmoFun 加密播放信息尚未接入、弹弹play 聚合池无唯一视频），mpv 总时长不可用时显示“无法比较”。该信息只辅助核对版本，不会自动改变选源、弹幕延迟或时间轴校正。

次元城默认无需额外配置：按 [agefans Enhance（MIT）](https://greasyfork.org/zh-CN/scripts/424023) 的实现，从固定发布地址读取公开账号配置（只解析数据，不执行脚本），自动登录并在内存中复用会话；遇到 401 自动重登一次。首次查询需要访问脚本发布地址；公开账号或接口不可用时会保留“时长未知”并说明原因。令牌不写入项目、历史或磁盘缓存，也不传给媒体 CDN。可选地，在 mpv 配置目录创建 `cyc-auth.headers`，仅写一行 `Authorization: Bearer <你自己的有效令牌>`，在 `script-opts/uosc_danmaku.conf` 中设置 `cyc_auth_header_file=~~/cyc-auth.headers` 以覆盖自动会话；留空即可使用默认自动流程。
- **跨源时间轴对齐与本地校准**：自动建立可靠源间关联，按当前视频单独保存画面锚点和分段校准；支持整组与单源微调、撤销和删除（[`timeline_align`](#timeline_align)）。
- **源历史与菜单升级**：弹幕源历史记录补标题持久化（只补不擦，老记录回退显示 URL）——「从源添加弹幕」菜单以标题为主、URL 缩略为 hint；弹幕设置总菜单顶部逐源列出已关联弹幕（各源一行含条数，超过 4 个折叠显示）；各显示面的集标题取源端真实分集标题并完整保留副标题（如「第26話 橘美也編」不再截成「第26話」）——副标题正是核对匹配正误的信息

---

## 与上游的关系

本分支基于 [Tony15246/uosc_danmaku](https://github.com/Tony15246/uosc_danmaku) v2.2.0（MIT），上游是一个成熟维护的 mpv 弹幕插件：基于 uosc UI 框架与弹弹play API，提供弹幕搜索加载、全自动弹幕填装、文件哈希匹配、网络播放自动加载、弹幕源管理与样式实时调节等完整功能，并自带免密钥的 API 代理。**这些功能本分支全部继承**，上游的安装教程、常见问题与完整配置文档也请移步[上游 README](https://github.com/Tony15246/uosc_danmaku#readme)。

| 能力 | 上游 uosc_danmaku | 本分支 |
| --- | :---: | :---: |
| 弹幕搜索 / 加载 / 记忆 / 哈希匹配 / URL 自动加载 | ✅ | ✅ 全部继承 |
| 搜索来源 | 仅弹弹play | 🔍 多源并发聚合（腾讯/优酷/爱奇艺/芒果/B站/巴哈/animeko/埋堆堆/AcFun/ezdmw/girigirilove/爱壹帆/次元城/OmoFun/360kan/采集站），结果按源分组、加载后源管理标注真实提供方 |
| 重复弹幕 | 仅同文本精确合并 | 🔀 pakku 四通道相似度合并 ×N |
| 弹幕过密 | 同屏上限 + 随机丢弃 | 📉 先缩字号再按权重丢弃，×N 双重保护 |
| 换集弹幕记忆 | dandanplay + 单条 extra | 🔁 全源并行续载：各直连源独立记录、按集数差定位 |
| 追番换集等待 | — | ⚡ 下一集弹幕预取：播到 ~90% 提前 warm 磁盘缓存，换集秒载 |
| B站多分P合集 | 每集手动粘贴链接 | 📺 分P智能匹配（标题打分 / 时长 / 锚点），粘贴一次全季生效 |
| 多源弹幕错位 | — | ⏱️ 源间关联分析＋本地视频校准（支持分段） |
| 黑名单 | 配置文件开关 | 🧩 按簇过滤 + 热重载 + 打开位置 + 路径回退 |
| 固定弹幕遮挡 | — | ↕️ 顶/底转滚动（可按宽度自动） |
| 弹幕磁盘缓存 | — | 💾 按各源标识带 TTL 落盘，二刷秒加载、断网可看 |
| 运行时调节 | 样式 / 延迟菜单 | ➕ 弹幕过滤菜单（合并/密度/简繁/黑名单） |
| 测试 | — | 🧪 单测 + 端到端 + 菜单 handler + 压测 |

<details>
<summary><b>继承自上游的功能一览（点击展开）</b></summary>

- 弹幕搜索与选集加载：搜索弹弹play 剧库并按集数加载弹幕，uosc 菜单交互
- 全自动弹幕填装（`auto_load`）：文件夹内加载过一集，其余集数自动匹配
- 文件哈希匹配：本地/网络文件按哈希自动关联弹幕（需 mpv 基于 LuaJIT 或 Lua 5.2 构建）
- URL 播放自动加载（`autoload_for_url`）：bilibili / 巴哈姆特在线播放自动加载弹幕，兼容 embyToLocalPlayer、tsukimi 等场景
- 弹幕源管理：从网络 URL（B站/巴哈等）或本地文件（xml/ass）添加弹幕，可视化增删、屏蔽、独立延迟
- 弹幕样式实时修改、弹幕保存为本地 XML、简繁转换、手动检查本分支更新
- uosc 不可用时回退 mpv 内置 `mp.input` 渲染菜单（推荐 mpv 0.41 或更新版）

</details>

> [!WARNING]
> 从上游旧版本迁移的用户：本分支移除了旧的精确合并与 `merge_without_style` 选项（其 `yes` 行为已成为 `merge_cross_mode` 的默认值），conf 中残留的该键会被自动忽略，直接使用即可。

---

## 快速上手

### 1. 从空白 mpv 开始

推荐带 Lua 和内置 console 的 mpv 0.41 或更新版。联网搜索需要系统可运行 `curl`。原生菜单可以直接搜索和选集，uosc 可选。

1. [下载 mpv-danmaku.zip](https://github.com/Scholarpei/mpv-danmaku/releases/latest/download/mpv-danmaku.zip)，选择发布附件，跳过 GitHub 自动生成的 Source code。
2. 退出 mpv，将 ZIP 中的 `uosc_danmaku` 放进下表对应的目录。缺少目录可自行新建，最终应为 `scripts/uosc_danmaku/main.lua`。
3. 打开视频，按 **Ctrl+D**，修改预填的片名，回车搜索。用方向键和回车选择条目、集数。按 **Esc** 退出菜单。想只搜 B 站可输入 `葬送的芙莉莲|bili`。
4. **Ctrl+M** 打开总菜单，可从源添加本地 XML 或链接。**Ctrl+J** 开关弹幕。**J** 保留给 mpv 切换字幕。

| 环境 | 插件放置目录 |
|---|---|
| Windows 默认 | `%APPDATA%/mpv/scripts/` |
| Windows 便携版 | mpv.exe 旁已有的 `portable_config/scripts/` |
| Linux / macOS 常规安装 | `~/.config/mpv/scripts/` |

升级前将旧插件移出 scripts，保留自定义 black.txt。详见[安装、隐私与排错](INSTALL.md)。没有内置 TMDB 密钥，建议用中文片名搜索。如需外文译名查询，可在配置中填写自己经 Base64 编码的 `tmdb_api_key`。

### 2. 添加 uosc 控件（可选）

编辑 `script-opts/uosc.conf` 的 `controls`，插入 `button:` 控件：

```
controls=menu,gap,subtitles,<has_many_audio>audio,<has_many_video>video,<has_many_edition>editions,<stream>stream-quality,button:danmaku,button:danmaku_source,button:danmaku_styles,button:danmaku_delay,button:danmaku_menu,cycle:toggle_on:show_danmaku@uosc_danmaku:on=toggle_on/off=toggle_off?弹幕开关,gap,space,speed,space,shuffle,loop-playlist,loop-file,gap,prev,items,next,gap,fullscreen
```

| 控件 | 功能 |
| --- | --- |
| `button:danmaku` | 弹幕搜索 |
| `button:danmaku_source` | 从源添加弹幕（网络 URL / 本地文件） |
| `button:danmaku_styles` | 弹幕样式实时修改 |
| `button:danmaku_delay` | 弹幕源延迟设置 |
| `button:danmaku_menu` | 弹幕设置总菜单（内含弹幕过滤菜单） |
| `cycle:toggle_on:show_danmaku@…?弹幕开关` | 弹幕开关 |

<details>
<summary>旧版 uosc 的控件写法</summary>

旧版 uosc 不支持 `button:` 控件，请改用 `command:` 形式：

```
command:search:script-message open_search_danmaku_menu?搜索弹幕
command:add_box:script-message open_add_source_menu?从源添加弹幕
command:palette:script-message open_danmaku_style_menu?弹幕样式
command:more_time:script-message open_source_delay_menu?弹幕源延迟设置
command:grid_view:script-message open_add_total_menu?弹幕设置
```

</details>

### 3. 可选配置

合并与密度控制默认开启，无需任何配置即可体验。以下是可选的推荐配置，写入 `script-opts/uosc_danmaku.conf`：

```ini
# —— 本分支增强（均已有合理默认值，按口味调整）——
merge_similarity=medium
density_level=medium
bilibili_series_memory=add
chConvert=1
danmaku_cache_ttl_days=7
prefetch_next_episode=90

# —— 常用上游功能 ——
auto_load=yes
```

---

## 新增配置项速查

在 `script-opts/uosc_danmaku.conf` 中配置。**加粗项为本分支新增**，其余为上游既有选项；上游全部选项（API 服务器、代理、样式、保存路径等）见[上游 README](https://github.com/Tony15246/uosc_danmaku#readme)。

### pakku 合并

| 选项 | 默认值 | 说明 |
| --- | --- | --- |
| **`merge_enabled`** | `yes` | 合并总开关 |
| **`merge_tolerance`** | `30` | 合并时间窗口（秒），`0` 禁用 |
| **`merge_similarity`** | `medium` | 相似度强度四档，见下表 |
| **`merge_pinyin`** | `yes` | 拼音谐音通道（依赖 `dicts/` 字典） |
| **`merge_cross_mode`** | `yes` | 跨位置类型合并，合并后按「底 > 顶 > 滚」提升显示模式 |
| **`merge_forcelist`** | `^2333+=>23333\|^666+=>66666` | 合并前套路规则重写，`|` 分隔多条 |
| **`merge_fontsize_growth`** | `8` | ×N 字号对数增长速率（正整数） |
| **`merge_fontsize_max`** | `100` | ×N 字号上限 |

### 密度控制

| 选项 | 默认值 | 说明 |
| --- | --- | --- |
| **`density_control`** | `smart` | `off` / `simple`（同屏上限随机丢弃）/ `smart`（pakku 式） |
| **`density_level`** | `medium` | 智能模式强度三档，见下表 |
| `max_screen_danmaku` | `0` | 同屏弹幕上限，**仅 `simple` 模式生效** |

### 高能时间轴

| 选项 | 默认值 | 说明 |
| --- | --- | --- |
| **`density_timeline_show_on_hover`** | `yes` | 高能曲线随进度条显隐同步出现（uosc 邻近/持久化模型复刻，见[特色功能](#高能时间轴)） |
| **`density_timeline_hover_zone`** | `40` | 仅 uosc 缺席时的回退触发区高度（像素，底部条带）；uosc 在场时不参与 |
| **`density_timeline_style`** | `blend` | 视觉风格：`blend` 融彩（去饱和热度渐变）/ `ink` 静墨（近白单色）/ `moon` 月白（淡青单色） |
| **`density_timeline_key`** | 空 | 可选快捷键（手动固定显示，再次触发关闭）；留空不绑定，亦可绑 `input.conf` 脚本消息 |
| **`density_timeline_bucket`** | `10` | 分桶宽度（秒）；超长视频自动按整倍放宽至 ≤600 桶 |
| **`density_timeline_peaks`** | `5` | 标注的峰值数量（1~10） |

### B站合集记忆

文件夹弹幕记忆的**全源并行续载**（见[特色功能](#文件夹弹幕记忆)）没有独立配置项，随上游 `auto_load` 开关生效；下表选项只控制其中的B站分P智能匹配：

| 选项 | 默认值 | 说明 |
| --- | --- | --- |
| **`bilibili_series_memory`** | `add` | `off` / `add` / `first`，详见下方说明 |

### 弹幕磁盘缓存

| 选项 | 默认值 | 说明 |
| --- | --- | --- |
| **`danmaku_cache_enabled`** | `yes` | 缓存总开关，详见下方说明 |
| **`danmaku_cache_path`** | `~~/danmaku-cache` | 缓存目录（`~~/` 为 mpv 配置目录），不存在时自动创建 |
| **`danmaku_cache_ttl_days`** | `7` | 有效期（天），`0` 永不过期；过期正常走网络刷新 |
| **`danmaku_cache_max_mb`** | `300` | 容量上限（MB），超出按最旧优先淘汰，`0` 不限制 |
| **`prefetch_next_episode`** | `90` | 下一集弹幕预取触发进度（%），`0` 关闭；见[特色功能](#文件夹弹幕记忆) |

### 弹幕整体偏移

在“弹幕设置 → 弹幕整体偏移”中让全部弹幕提前／延后 1 秒，或将整体偏移归零。整体偏移在各源对齐、手动延迟、合并、过滤、密度控制与布局全部完成后统一作用，保留各源之间的时间差。XML 导出与高能时间轴同步偏移。

每次操作显示当前累计偏移：负数提前、正数延后。同一视频内重新加载、增删或屏蔽弹幕源时保留偏移，后来加载的源同样生效；切换视频归零，不保存到历史或永久配置。提前后起点小于 0 的弹幕暂不显示／导出，归零后恢复。

可在自己的 `input.conf`（mpv-lazy 使用 `input_uosc.conf`）添加以下快捷键；按键可自行修改，脚本不默认占用：

```conf
Ctrl+[ script-message-to uosc_danmaku danmaku-global-delay -1
Ctrl+] script-message-to uosc_danmaku danmaku-global-delay 1
```

### 跨源时间轴对齐

| 选项 | 默认值 | 说明 |
| --- | --- | --- |
| **`timeline_align`** | `yes` | 多源叠加时自动对齐各源时间轴，详见下方说明 |
| **`timeline_align_min_match`** | `0.3` | 文本重合率门槛（0~1），重合不足的源跳过对齐（防误对齐）；默认值为实抓校准（见下方说明） |

### 显示与过滤

| 选项 | 默认值 | 说明 |
| --- | --- | --- |
| **`convert_top_to_scroll`** | `no` | 顶部弹幕转滚动：`no` / `yes`（全部）/ `auto`（按宽度） |
| **`convert_bottom_to_scroll`** | `no` | 底部弹幕转滚动，同上，与顶部独立 |
| **`scroll_threshold`** | `1200` | `auto` 模式宽度阈值（px），按一个汉字≈一个字号估算 |
| **`blacklist_enabled`** | `yes` | 黑名单开关 |
| `blacklist_path` | 空 | 屏蔽词文件路径，每行一条 Lua 正则；相对路径解析失败自动回退脚本目录 |
| `chConvert` | `1` | 简繁转换：`0` 不转 / `1` 转简体 / `2` 转繁体 |

### 弹幕源搜索

| 选项 | 默认值 | 说明 |
| --- | --- | --- |
| **`maccms_servers`** | 空 | MacCMS 采集站根地址（`|mac` 搜索源），多个逗号分隔、支持 `\|` / `#` 备注；仅需填站点根地址（如 `https://caiji.example.com`），脚本自动拼接标准采集接口，详见[多源聚合搜索](#多源聚合搜索) |

<a id="merge_similarity"></a><a id="density_level"></a>
<details>
<summary><b>选项详解：merge_similarity / density_level 档位表</b></summary>

**`merge_similarity`** —— 映射合并引擎内部的字符多重集距离阈值（max_dist）与二元组余弦阈值（max_cosine）：

| 档位 | max_dist | max_cosine | 效果 |
| --- | --- | --- | --- |
| `off` | — | — | 禁用相似通道（完全相同的也不再合并） |
| `light` | 2 | 60 | 只合并几乎相同的弹幕 |
| `medium` | 5 | 45 | 默认档，等于 pakku 官方默认阈值 |
| `strong` | 10 | 35 | 激进合并，弹幕总量明显减少，可能误伤 |

**`density_level`** —— 映射智能模式的（收缩阈值, 丢弃阈值）两个 dispval 值：

| 档位 | 收缩阈值 | 丢弃阈值 | 效果 |
| --- | --- | --- | --- |
| `loose` | 80 | 160 | 仅极端弹幕墙干预 |
| `medium` | 50 | 100 | 默认档，舒适满屏即开始收缩 |
| `strict` | 30 | 60 | 约 2/3 满屏即干预，弹幕显著减少 |

标定基准：1080p、`displayarea=0.85` 下约 18 行 50px 弹幕带，一条 10 字弹幕 dispval≈√10≈3.2，舒适满屏 ≈58，故 `medium=50` 恰在舒适满屏触发收缩。档位对 `fontsize` 修改不敏感（基准同步缩放）。

</details>

<a id="merge_forcelist"></a>
<details>
<summary><b>选项详解：merge_forcelist 套路规则语法</b></summary>

在参与合并比较之前，先把匹配规则的弹幕文本统一改写，解决同一刷屏文本长短不一难以合并的问题。多条规则用 `|` 分隔，每条为 `pattern=>replacement`，pattern 使用 **Lua pattern** 语法（不是正则），顺序应用、命中后继续套用后续规则：

```ini
merge_forcelist=^2333+=>23333|^666+=>66666
```

改写只影响合并比较与合并后的显示文本，未被合并的单条弹幕仍显示原文。

</details>

<a id="bilibili_series_memory"></a>
<details>
<summary><b>选项详解：bilibili_series_memory 三种模式与限制</b></summary>

| 模式 | 行为 |
| --- | --- |
| `off` | 关闭B站分P智能匹配（手动添加的B站源仍按原逻辑只作用于当前集；全源并行续载不受影响） |
| `add`（默认） | B站弹幕与自动填装 / 哈希匹配的弹幕**叠加加载**，与逐集手动粘贴行为一致 |
| `first` | B站匹配成功时本次不再进行弹弹play自动匹配（失败自动回退） |

补充行为：

- 匹配失败时 OSD 提示「B站分P未匹配」并跳过该层，不影响其他弹幕源加载
- 分P编号体系与本地集数体系允许差常量偏移（合并多季合集：分P按合集内序号、本地按全局集数，或反之），偏移由锚点推算，切换各集自动跟随
- 合并多季合集建议粘贴带 `?p=` 的链接建立锚点：裸链接若恰好匹配到另一季的同号分P，会记下错位锚点（重贴带 `?p=` 的链接或清除记忆即可纠正）
- 裸链接（不带 `?p=` 参数）匹配失败时按B站惯例记「p1 ↔ 第1集」锚点，不会把锚点带偏到粘贴时的当前集
- 番剧 `ep` 链接、课程 `cheese` 链接、`b23.tv` 短链不支持文件夹记忆（仍可为当前集添加）
- 要求一个文件夹下只有同一部番剧，与 `auto_load` 同理

</details>

<a id="danmaku_cache"></a>
<details>
<summary><b>选项详解：弹幕磁盘缓存</b></summary>

网络拉取的弹幕按 **episodeId**（弹弹play 库）/ **cid**（B站）/ **extcomment URL 哈希**（直连源经弹弹play extcomment 取数）/ **episodeId**（animeko）/ **分集 uuid**（埋堆堆）/ **sn**（巴哈姆特，域名直连路径）/ **videoId + ac号→videoId 映射**（AcFun，两级缓存）/ **videoId**（ezdmw）/ **GVid+线路+集**（girigirilove）/ **mediaKey+videoId**（爱壹帆）/ **videoId+集序号**（次元城）/ **vod_id+集序号**（OmoFun，载荷为解密后明文）落盘缓存（`~~/danmaku-cache/` 下 `ep_*.dcache` / `cid_*.dcache` / `ext_*.dcache` / `ako_*.dcache` / `mdd_*.dcache` / `baha_*.dcache` / `acf_*.dcache` / `acfmap_*.dcache` / `ezd_*.dcache` / `ggl_*.dcache` / `ayf_*.dcache` / `cyc_*.dcache` / `omf_*.dcache`，单文件 = 首行 JSON 元信息 + 原始载荷）：

- **二刷秒加载**：TTL 内再次播放同一集直接读盘，不发任何网络请求（OSD 标注「弹幕加载成功（缓存）」）
- **断网可看**：网络请求失败时自动回退使用过期缓存（OSD 标注「（离线缓存）」）——弹弹play / B站 / animeko / 埋堆堆 / 巴哈姆特（域名直连路径）/ AcFun（映射与弹幕两级均兜底）/ ezdmw（播放页取到但无弹幕播放器=第三方解析源，属确定性无弹幕：如实提示不回退、不落 dmku 兜底）/ girigirilove（线路表 / 弹幕接口 / 接口错误均回退）/ 爱壹帆（密钥引导 / 弹幕接口 / 接口错误均回退）/ 次元城（分集表 / 弹幕接口 / 接口错误均回退；选集超出集数为确定性无弹幕，不回退不落 dmku 兜底）/ OmoFun（域名发现 / 详情 / 播放解析 / 弹幕接口 / 接口错误与解密失败均回退；选集超出集数为确定性无弹幕，不回退不落 dmku 兜底）为网络层失败即回退；extcomment 路径仅当**所有服务器都未响应**（真断网）才回退，有响应但无数据仍照常走站直连/兜底路径
- 过期条目不删除，正常走网络刷新，成功后覆盖并重置时间戳；空弹幕（count==0）不缓存
- **离线覆盖范围**：弹弹play 路径下，只要 `danmaku-history.json` 有该文件夹的 episodeId 记录（加载过一次即有），即可完全离线秒载；B站 URL 在线播放时 **cid 解析本身仍需一次网络**（pagelist/season API 无缓存），断网命中仅覆盖外挂弹幕轨（文件名 `数字-.xml`）、`--cid=传参` 与 URL 内嵌 cid 三种情形
- episodeId 是 dandanplay 全局库 ID，多个兼容服务器共享同一缓存（缓存不区分来源服务器）
- 多个 mpv 实例并发写同一缓存目录时与 history JSON 同为非原子直写，最坏情况单条缓存损坏 → 自动视为未命中走网络
- 缓存目录创建/写入失败时静默退化为不缓存，不影响正常播放；菜单「清空弹幕缓存」（或脚本消息 [`clear-danmaku-cache`](#运行时菜单与脚本消息)）一键清空

</details>

<a id="prefetch_next_episode"></a>
<details>
<summary><b>选项详解：prefetch_next_episode（下一集弹幕预取）</b></summary>

当前集播放进度达到该百分比（默认 `90`，`0` 关闭）且满足以下全部条件时触发一次预取：

- `auto_load` 与弹幕磁盘缓存（`danmaku_cache_enabled`）均开启
- 播放列表存在下一项，且与当前文件在**同一文件夹**（URL 播放不预取）
- 文件夹记忆（`danmaku-history.json` 的文件夹记录）可推算出下一集集数

预取内容与键（与各源正式加载路径完全一致，换集时必然命中）：

| 源 | 缓存键 | 说明 |
| --- | --- | --- |
| 弹弹play | `ep:{episodeId}` | 按 `episodeId_fname` 锚推算并经服务器分集表校验定位下一集真实 ID（越界跳过） |
| 腾讯/优酷/爱奇艺/芒果/B站番剧/巴哈/采集站 | `ext:{URL哈希}` | 各源解析下一集播放页 URL 后经 extcomment 取数 |
| B站合集记忆 | `cid:{cid}` | 分P匹配下一集后直拉弹幕 XML |
| animeko | `ako:{episodeId}` | 解析下一集 episodeId 后节点降级直拉 |
| 埋堆堆 | `mdd:{分集uuid}` | 解析下一集分集 uuid 后直拉 |
| AcFun | `acfmap:{ac号}:{part}` + `acf:{videoId}` | 解析合集分P / 多P 序后两级直拉 |
| ezdmw | `ezd:{videoId}` | 解析下一集 videoId 后先取播放页 nk+sign 再直拉（sign 每请求轮换不可缓存） |
| girigirilove | `ggl:{GVid}-{线路}-{集}` | 解析下一集线路集后取线路表按线路集定位播放地址再直拉 |
| 爱壹帆 | `ayf:{mediaKey}:{videoId}` | 解析下一集 uniqueID 后经 App 签名直拉（密钥经 home/config 引导内存缓存 30 分钟） |
| 次元城 | `cyc:{videoId}-{集序号}` | 解析下一集 section_id 后直拉（分集表会话级缓存，同番换集零重复请求） |
| OmoFun | `omf:{vod_id}-{集序号}` | 弹幕参数即 (vod_id, 集序号) 无需中间解析，详情会话级缓存同番换集单跳直拉 |

- 预取**只写缓存**：不渲染、不写 `DANMAKU.sources`、不写 history，对当前播放零影响；单项失败静默放弃，换集时该项照常走网络
- 360kan 的加载路径未接磁盘缓存，暂不预取（换集行为不变）
- 每文件只评估一次（防进度回调重入）；触发与结果见控制台日志（`预取下一集弹幕：…`）

</details>

<a id="timeline_align"></a>
<details>
<summary><b>选项详解：跨源时间轴对齐</b></summary>

自动分析只负责判断**各弹幕源之间的时间关系**，不会把弹幕最多的源当成本地视频的正确时间轴。总时长差也不等于延迟：多出的内容可能在片头、片尾或正片内部；时长相差 2 秒内仅提示“疑似同版本”。

- **源间分析**：逐源对比共同文本的多个出现时间，限制重复短句的贡献，按 2 秒容差聚类并检查独立文本、顺序、支持跨度和分区稳定性。可靠关系组成关联组，允许通过桥接源关联；证据不足、候选接近或环路矛盾时不强行合并。
- **本地校准**：打开“弹幕设置 → 时间轴校准”，选择一个源，再选一句与画面有关的原始弹幕。关闭菜单并定位对应画面，重新打开“时间轴校准 → 继续校准”，确认这句应在当前画面出现，也可以直接输入目标视频秒数。关联组中的可靠源一起校准，独立组分别处理。
- **整体与单源微调**：菜单明确区分“整组”和“仅此源”，支持提前／推迟及自定义小数秒。选“从当前画面位置开始”时会换算为原始源时间；对应关系不唯一时改用选句作为分段起点。
- **分段剪辑**：前中后区段出现不同稳定偏移时，自动标记“疑似分段”，不套用一个全片延迟。在“源间关联与分段分析”查看区段证据，输入第一个源原始时间轴上的剪辑边界；多个边界用英文逗号分隔，数量比稳定区段少一。确认后按区段映射，无对应画面的插入区段不传播到另一版本。
- **状态与记忆**：源间关联与本地视频确认分开显示：菜单汇总已关联、独立和已确认的源数；源详情列出弹幕数量、同文重合与偏移集中程度，说明未自动关联的原因。未确认本地视频的源仍正常播放，可靠源间偏移也照常应用；“本地视频已人工校准”只在用户确认画面对应后出现。校准、分段确认和微调只记当前视频，重播恢复、下一集不继承；来源内容改变后失效的锚点会提示复核。可撤销最近操作、删除某项、清除组校准或单源微调。
- **旧延迟兼容**：原有历史延迟保留，新操作独立记录，不再使用会合并附近起点的旧规则。输入 `0` 不会清空校准或切换自动模式；请使用明确的清除操作。`danmaku-delay` 脚本消息继续可用，正数推迟、负数提前，指定的时间参数是播放器时间。
- **一致的时间处理**：播放、XML 导出与密度时间轴共用映射。关闭 `timeline_align` 仅停用自动源间关联，保留人工记录；此时跨源传播停止，各源自己的人工设置仍生效。
- **默认门槛**：`timeline_align_min_match=0.3` 保留为源对文本重合率门槛；另要求至少 6 种独立文本、5% 有效支持、50% 候选集中度、25% 支持跨度和 80% 顺序一致性，竞争候选达到最佳候选的 80% 时拒绝自动关联。

第一版不分析音视频指纹或字幕，也不按总时长比例拉伸弹幕。选句校准表达的是你希望该句出现的画面时刻。

</details>

---

## 运行时菜单与脚本消息

除 uosc 控件外，所有功能都可通过 `input.conf` 绑定脚本消息调用。默认键位为 `Ctrl+d` 搜索、`Ctrl+m` 总菜单、`Ctrl+j` 开关。可在[示例配置](uosc_danmaku.conf.example)中查看对应选项。

| 脚本消息 | 功能 |
| --- | --- |
| `open_search_danmaku_menu` | 弹幕搜索 |
| `show_danmaku_keyboard` | 弹幕开关 |
| `open_timeline_calibration_menu` | 时间轴校准（原始弹幕选句、整组／单源调整、分段确认） |
| `open_add_source_menu` | 从源添加弹幕（网络 URL / 本地 xml·ass 文件） |
| `open_filter_danmaku_menu` | 🆕 弹幕过滤菜单 |
| `open_danmaku_style_menu` | 弹幕样式菜单 |
| `open_global_danmaku_delay_menu` | 全部弹幕最终整体偏移菜单（提前、延后、归零） |
| `danmaku-global-delay <秒>` | 叠加整体偏移，负数提前、正数延后，换视频归零 |
| `danmaku-global-delay-reset` | 将整体偏移恢复为 0，保留各源已有校准 |
| `open_source_delay_menu` | 弹幕源延迟菜单 |
| `open_add_total_menu` | 弹幕设置总菜单 |
| `open_source_stats_menu` | 🆕 弹幕源统计（逐源状态/条数/失败原因/缓存来源 + 合并·黑名单·密度·渲染管线统计） |
| `toggle_density_timeline` | 🆕 高能时间轴（弹幕密度曲线，亦随底部悬停出现） |
| `show_danmaku_count` | 显示弹幕加载状态汇总（各源条数） |
| `clear-bilibili-record` | 🆕 清除当前文件夹的B站弹幕记忆 |
| `clear-danmaku-cache` | 🆕 清空弹幕磁盘缓存（总菜单亦有入口） |
| `clear-source` | 清空当前视频手动添加的弹幕源 |
| `immediately_save_danmaku` | 保存当前弹幕为 XML |
| `check-update` | 检查本仓库新版本，仅提示下载，不覆盖文件 |
| `danmaku-delay <秒> [时间点]` | 叠加调整弹幕延迟，`0` 重置 |

> [!TIP]
> 可读写 `user-data/uosc_danmaku/` 下的属性与其他脚本联动：`danmaku-global-delay`（当前整体偏移）、`danmaku-delay`（原延迟接口累计值）、`has-danmaku`（是否有弹幕显示）、`danmaku-switch-on`（开关状态）、`danmaku-count`（弹幕池总数）。

---

## 测试

本分支为全部新增模块配备了自断言测试，在仓库根目录用 mpv 运行即可（输出含 `FAIL` 或退出码非 0 即失败）：

| 测试 | 覆盖内容 | 运行 |
| --- | --- | --- |
| `tests/pakku_merge_test.lua` | 合并引擎四通道、归一化、×N、forcelist | `mpv.com --idle=once --no-config --script=tests/pakku_merge_test.lua` |
| `tests/pakku_density_test.lua` | dispval、先缩后丢、×N 保护 | `mpv.com --idle=once --no-config --script=tests/pakku_density_test.lua` |
| `tests/bilibili_match_test.lua` | 分P标题解析、匹配打分、锚点仲裁 | `mpv.com --idle=once --no-config --script=tests/bilibili_match_test.lua` |
| `tests/bilibili_autoload_test.lua` | B站合集文件夹记忆自动加载（历史恢复的空壳源就地装载不依赖 addon_danmaku 重放、已到货/被屏蔽零网络、无既有源走规范化 URL、源显示标题用B站投稿标题且 view 会话缓存零重复请求） | `mpv.com --idle=once --no-config --script=tests/bilibili_autoload_test.lua` |
| `tests/e2e_pipeline_test.lua` | 模式转换→合并→黑名单→密度→布局全管线（黑名单夹具 `tests/black_e2e.txt` 自足加载，script-opts 传 `blacklist_path` 可覆盖） | `mpv.com --idle=once --no-config --script=tests/e2e_pipeline_test.lua` |
| `tests/menu_handler_test.lua` | 过滤菜单各项回调、内容菜单索引映射与屏蔽、延迟菜单合计口径 | `mpv.com --idle=once --no-config --script=tests/menu_handler_test.lua` |
| `tests/menu_multiselect_test.lua` | 选集菜单多选 helper（remember/mark 打标、幂等、计数 footnote、注册表恢复、exclusive 单选互斥、未命中静默、dandanplay load-danmaku 全链路打标 + latest_menu_anime 重嵌、reset 换集清空、remove_same_provider_sources 同源驱逐） | `mpv.com --idle=once --no-config --script=tests/menu_multiselect_test.lua` |
| `tests/menu_multiselect_site_test.lua` | 站点 add-event 多选改造回归（tencent + maccms + acfun + ezdmw + girigirilove + aiyifan + cyc：添加集数后不发 close-menu、add_danmaku_source 记参、同源换选驱逐旧集源 + exclusive 标记替换、update-menu 原地刷新、ezdmw 多季第二季复合集数键换选（第2季13集）） | `mpv.com --idle=once --no-config --script=tests/menu_multiselect_site_test.lua` |
| `tests/danmaku_cache_test.lua` | 缓存读写/TTL/断网兜底/容量淘汰（B站路径的缓存读写由本测试覆盖） | `mpv.com --idle=once --no-config --script=tests/danmaku_cache_test.lua` |
| `tests/danmaku_cache_fetch_test.lua` | 弹弹play 拉取链路缓存命中不发网络（B站下载函数为模块内局部，由单测+手动场景覆盖）；台账口径（命中/stale 标 e.cache、count==0 记 empty、断网无兜底记 failed 含网络失败原因） | `mpv.com --idle=once --no-config --script=tests/danmaku_cache_fetch_test.lua` |
| `tests/extcomment_cache_test.lua` | extcomment 直连源拉取链路缓存（命中零网络 / 未命中写缓存 / 损坏条目回网络重写 / 空结果走兜底不缓存 / 断网回退过期缓存 / 键稳定性） | `mpv.com --idle=once --no-config --script=tests/extcomment_cache_test.lua` |
| `tests/sites_cache_test.lua` | animeko / 埋堆堆 / 巴哈姆特 / AcFun / ezdmw / girigirilove / 爱壹帆 站点直连加载器缓存（命中零网络 / 未命中写缓存 / 断网回退过期缓存 / 合法空不缓存 / 巴哈主端口失败降级端口同写缓存 / AcFun 两级缓存与分页游标聚合 / ezdmw 播放页 nk+sign→getData 链路、主域失败降级备用域、播放页无弹幕播放器（第三方解析源）按确定性无弹幕处理（no_data 判定跳过兜底） / girigirilove 线路表 get_detail 定位播放地址→getScrolling 链路、线路 2 独立播放地址、备用域同键命中与接口错误/合法空两口径 / 爱壹帆 home/config 密钥引导→签名 GetBarrages 链路与签名头校验、老链接缺 videoId 补齐、接口错误强刷密钥重试一次、断网不重试、预取伴生函数同键 / 次元城分集表定位 section_id→GET danmaku 链路与 x-app-name 头校验、分集表会话缓存同番换集单跳、长番串行翻页取满 pager.total、集数越界确定性无弹幕（no_data 不消费过期缓存）、粘贴网页 URL 带 ?from= 同键命中 / OmoFun DoH TXT 域名发现→详情→弹幕链路与签名复算（ts 首段 + / 前缀 payload）、弹幕参数 vid=vod_id&vod=集序号、换集单跳、集数越界确定性无弹幕、合法空（越界集序号同口径）不缓存、断网与接口错误回退、DoH 失败走内置兜底 base）+ 失败原因第三参透传（ezd 无播放器 no_data 带原因 / ggl 接口错误 / ako 断网）与缓存命中 e.cache 台账标注 | `mpv.com --idle=once --no-config --script=tests/sites_cache_test.lua` |
| `tests/acfun_parse_test.lua` | AcFun 搜索页 BigPipe / 视频页 pageInfo / 合集页分P排序 / 弹幕分页解析与缓存载荷 roundtrip（实抓 fixtures） | `mpv.com --idle=once --no-config --script=tests/acfun_parse_test.lua` |
| `tests/ezdmw_parse_test.lua` | ezdmw 搜索页 some_drama 区（不闭合注释标题）/ 详情页主线线路集数升序 / 详情页多季「季-集」span 与复合集数键 / 播放页 nk+sign 提取（评论区 iframe 不误取、第三方解析源无弹幕播放器实抓）/ 弹幕 B站 XML 解析与实体反转义（实抓 fixtures） | `mpv.com --idle=once --no-config --script=tests/ezdmw_parse_test.lua` |
| `tests/ggl_parse_test.lua` | girigirilove 搜索 get_list JSON（同 id 去重、年份/备注）/ 线路表 get_detail 多线路集数（`$$$` 对齐、首 `$` 切标签与地址、非法地址跳过、线路代码标签映射、m3u8/mp4 两种地址）/ 弹幕 JSON mode 映射（2顶→5/3底→4）、8 位色剥 alpha 与畸形条目跳过（实抓 fixtures） | `mpv.com --idle=once --no-config --script=tests/ggl_parse_test.lua` |
| `tests/ggl_resume_flow_test.lua` | girigirilove 历史续载回调不崩溃、真实标题与特殊标签、线路回退、弹幕落源及多源渲染、设置菜单生成、越界与网络失败上报 | `mpv.com --idle=once --no-config --script=tests/ggl_resume_flow_test.lua` |
| `tests/aiyifan_parse_test.lua` | 爱壹帆 App 签名（固定向量）与 query 构造（GET 按序/POST 回退 _t）/ 密钥引导 pConfig 解析 / 搜索媒体类型标注 / 选集 uniqueID≠episodeId 分叉与剧场版 videoType=0 / 详情补齐 / 弹幕 position 0滚动/1顶/2底映射与畸形条目跳过（实抓 fixtures） | `mpv.com --idle=once --no-config --script=tests/aiyifan_parse_test.lua` |
| `tests/omofun_parse_test.lua` | OmoFun 签名（真机 HAR 实抓向量：ts 首段 + `/` 前缀 payload）/ DoH TXT 域名解密（实抓记录→完整 API URL）/ 响应体解密（自定义字母表 base64 数字段置换 0523496781 + AES-256-ECB，八份实抓密文逐一与明文比对）/ 信封 code 201 成功与 400 data 空串错误两口径 / 搜索（多季独立条目/空结果/畸形跳过）/ 详情选集（video_play_list 首个非空线路/元数据透传）/ 弹幕（167 条与 App 真机 165 条两组键序互换样本、五色换算、position 0滚/1顶、升序、畸形跳过、无效 vid 空数组合法）（实抓 fixtures） | `mpv.com --idle=once --no-config --script=tests/omofun_parse_test.lua` |
| `tests/cyc_parse_test.lua` | 次元城搜索（多季独立条目/剧场版 total=1/空结果与 code≠0 两口径）/ 分集单页（长番 pager.total 翻页依据、剧场版单集）/ 弹幕全量单次返回（十进制色原样、mode normal/防御性 top/bottom 映射、乱序防御性升序、畸形条目跳过、合法空与接口错误区分）（实抓 fixtures） | `mpv.com --idle=once --no-config --script=tests/cyc_parse_test.lua` |
| `tests/fallback_multi_test.lua` | fallback_server 多服务器顺序尝试（失败续试 / 成功即止 / 全失败上报一次 / 空配置零请求并上报直连失败 / 单服务器与 xml 分支不变 / ezdmw no_data 判定跳过兜底轮改记 empty 而网络失败仍走兜底 / 直连失败原因软记录与终态拼接 / 兜底链网络错误续试下一台——旧实现静默中断的回归锚点） | `mpv.com --idle=once --no-config --script=tests/fallback_multi_test.lua` |
| `tests/prefetch_plan_test.lua` | 下一集预取任务规划纯函数（锚点推算镜像 dandanplay_flow：慢源独立锚 / 锚==下一集 / 无锚回退 / 重播 / 集数剪裁 / 站点缓存源 ako/mdd 任务 / B站合集推算与回退 / 防御输入） | `mpv.com --idle=once --no-config --script=tests/prefetch_plan_test.lua` |
| `tests/prefetch_flow_test.lua` | 下一集预取集成（触发门槛：auto_load/缓存/无下一项/异文件夹/无记忆；全链路五类任务入缓存且键与正式加载一致；TTL 命中零网络；armed 每文件一次；B站记忆 off 剪裁；断网静默） | `mpv.com --idle=once --no-config --script=tests/prefetch_flow_test.lua` |
| `tests/tencent_parse_test.lua` | 腾讯搜索/剧集/弹幕条目解析（MainNeed 优先、预告过滤、content_style 字符串化 JSON 与渐变首色） | `mpv.com --idle=once --no-config --script=tests/tencent_parse_test.lua` |
| `tests/tencent_items_test.lua` | 腾讯搜索条目构建（MbSearch 响应 → 菜单条目） | `mpv.com --idle=once --no-config --script=tests/tencent_items_test.lua` |
| `tests/maccms_parse_test.lua` | MacCMS 采集接口解析（`$$$` 分组、`#` 分集、`标题$链接` 切分、字段类型容错） | `mpv.com --idle=once --no-config --script=tests/maccms_parse_test.lua` |
| `tests/maccms_items_test.lua` | MacCMS 搜索条目构建（采集命中 → 菜单条目，含 remarks 集数标注） | `mpv.com --idle=once --no-config --script=tests/maccms_items_test.lua` |
| `tests/extra_360kan_items_test.lua` | 360kan 搜索条目构建（响应 → 菜单条目） | `mpv.com --idle=once --no-config --script=tests/extra_360kan_items_test.lua` |
| `tests/youku_items_test.lua` | 优酷搜索/分集解析（版权过滤、黑名单词、`seq==stage` 正片判定、电影/综艺/剧标题格式化；fixture 为实抓响应） | `mpv.com --idle=once --no-config --script=tests/youku_items_test.lua` |
| `tests/mgtv_items_test.lua` | 芒果搜索/分集解析（站外过滤、综艺黑名单、按月合并与期数编号） | `mpv.com --idle=once --no-config --script=tests/mgtv_items_test.lua` |
| `tests/bilibili_items_test.lua` | B站 WBI 签名（确定性参考值）与搜索/PGC 分集解析（`section_type==0` 正片、season_id 去重） | `mpv.com --idle=once --no-config --script=tests/bilibili_items_test.lua` |
| `tests/bahamut_items_test.lua` | 巴哈搜索解析（info 年份）、分集双深度形态/各层断层受限识别、真实窗口期样本、sn 条目形状 | `mpv.com --idle=once --no-config --script=tests/bahamut_items_test.lua` |
| `tests/animeko_items_test.lua` | animeko 搜索/MAIN 过滤/弹幕解析（顶层 `danmakuList`、location→mode 映射） | `mpv.com --idle=once --no-config --script=tests/animeko_items_test.lua` |
| `tests/maiduidui_items_test.lua` | 埋堆堆签名确定性、分组搜索/分集/弹幕解析（颜色兜底） | `mpv.com --idle=once --no-config --script=tests/maiduidui_items_test.lua` |
| `tests/iqiyi_items_test.lua` | 爱奇艺搜索/分集解析（站外与短剧频道过滤、videos 分集提取与排序、专访/坏条目剔除） | `mpv.com --idle=once --no-config --script=tests/iqiyi_items_test.lua` |
| `tests/search_hub_test.lua` | 聚合搜索纯函数（分组构建含 hasMore 截断提示行 / 进度行 / provider 标签映射 / 弹弹play v2+旧端点搜索响应解析归一——animeId→bangumiId 字符串归一、Unsupported API 判不支持、畸形条目跳过；fixtures：代理实抓 ×2 + danmu-api 形状合成 ×2） | `mpv.com --idle=once --no-config --script=tests/search_hub_test.lua` |
| `tests/search_hub_flow_test.lua` | 聚合搜索编排流（stub 各源 fetch，验证聚合 / 超时 / 取消 / @备注过滤） | `mpv.com --idle=once --no-config --script=tests/search_hub_flow_test.lua` |
| `tests/ddp_search_fallback_test.lua` | 弹弹play 搜索 v2 端点探测/回退流（stub parallel_requests：探测轮→不支持即时回退轮/会话级能力记忆不支持只探一次·支持恒走 v2/网络失败不回退不下结论/混合能力两轮并行分拣/跨服务器跨端点 bangumiId 去重/has_more 透传与截断行/取消传导迟到丢弃/进度分母随回退扩大/全错口径/零服务器守卫） | `mpv.com --idle=once --no-config --script=tests/ddp_search_fallback_test.lua` |
| `tests/ddp_resume_select_test.lua` | 弹弹play 续载校验纯函数（episodeId=bangumiId×10000 拆分实测约定 / 缓存键含 server / 主策略=锚在数组位置±delta：负 delta、delta=0 自洽、超 1000 集回绕救回、集号缺失、越界话数文案不编造 / 次策略=锚不在数组按集号等值：小数集号不误中、重复取首 / 双失败 reason 文案 / 防御性输入） | `mpv.com --idle=once --no-config --script=tests/ddp_resume_select_test.lua` |
| `tests/ddp_resume_flow_test.lua` | 弹弹play 续载校验流程（stub 网络直打 resume_dandanplay_episode：命中→真实 episodeId/episodeTitle 进 write_history·meta·台账全链、占位 extra:ddp 换键为 comment URL / 越界→不写 history·台账留痕·兜底搜索消息·缓存命中零网络 / bangumi 网络失败→回退旧算术标注（未校验） / 迟到回调换集放弃 / 坏锚如实失败） | `mpv.com --idle=once --no-config --script=tests/ddp_resume_flow_test.lua` |
| `tests/history_merge_test.lua` | 文件夹记忆多源合并（旧 extra 迁移、同 kind 替换、dandanplay/直连源互不挤占、残留防护） | `mpv.com --idle=once --no-config --script=tests/history_merge_test.lua` |
| `tests/source_status_test.lua` | 多源加载状态聚合器（会话生命周期、逐源汇总格式化；静默会话自动建会话/单行 OSD 口径保留且入库、合并分支（台账∪未入会话源去重排序）、empty 终态与 settle 翻转、note_error 软记录、note_cache、remove、snapshot 隔离、set_on_change 容错） | `mpv.com --idle=once --no-config --script=tests/source_status_test.lua` |
| `tests/source_stats_menu_test.lua` | 弹幕源统计菜单（build 纯函数：台账∪源表合并、计数、排序稳定性（状态迁移不重排）、字形/hint、详情子行（URL/延迟/校正/错误全文）、管线两态、空态；打开/原地刷新链路与未开零消息、无 uosc 回退） | `mpv.com --idle=once --no-config --script=tests/source_stats_menu_test.lua` |
| `tests/cyc_duration_test.lua` | 次元城脚本账号静态解析、零配置自动登录、并发去重、401 重登与失败退避 | `mpv.com --idle=once --no-config --script=tests/cyc_duration_test.lua` |
| `tests/aiyifan_duration_test.lua` | 网页签名、正片总时长、广告排除、错集/预览/登录响应保护、站点分集别名按 videoId 放行 | `mpv.com --idle=once --no-config --script=tests/aiyifan_duration_test.lua` |
| `tests/aiyifan_domain_test.lua` | 爱壹帆站点域名 iyf.tv：iyf.tv / yfsp.tv 链接分派直连、同缓存键、提供方标注、时长查询两域名均识别且网页请求只发 iyf.tv、原生链接先补齐 uniqueID 再核对分集、网络层失败原因不伪报为签名问题 | `mpv.com --idle=once --no-config --script=tests/aiyifan_domain_test.lua` |
| `tests/media_duration_test.lua` | 有限 MP4 头尾（mvhd v0/v1、次元城大型 moov 的完整 mvhd）与完整 HLS 时长、直播拒绝、请求大小限制 | `mpv.com --idle=once --no-config --script=tests/media_duration_test.lua` |
| `tests/source_duration_test.lua` | 时长字段、缓存有效期、查询去重/超时/失败降级、会话与源身份隔离 | `mpv.com --idle=once --no-config --script=tests/source_duration_test.lua` |
| `tests/source_duration_sites_test.lua` | 六站元数据补查、分集选择、秒/毫秒单位转换与未知源零请求 | `mpv.com --idle=once --no-config --script=tests/source_duration_sites_test.lua` |
| `tests/source_duration_history_test.lua` | 时长历史保存/恢复、旧记录兼容、补查不新增关联 | `mpv.com --idle=once --no-config --script=tests/source_duration_history_test.lua` |
| `tests/timeline_align_test.lua` | 跨源时间轴对齐（投票/四重门槛含支持跨度/归一化/基准选择/双重校正防护/skip 固定/片尾附加内容防护 + 管线集成、手动微调 pin 流程与 XML 导出） | `mpv.com --idle=once --no-config --script=tests/timeline_align_test.lua` |
| `tests/timeline_align_real_test.lua` | 真实多源场景（弹弹play+巴哈+animeko 同集实抓 fixtures：门槛实抓校准、模拟片头差异校正、双源共享文本收敛；bilibili 官方番剧片头差异 E09 实抓：-5s 漂移检出与 +5s 收敛） | `mpv.com --idle=once --no-config --script=tests/timeline_align_real_test.lua` |
| `tests/density_timeline_test.lua` | 高能时间轴（分桶/双指标/自适应放宽/峰值检测与回贴、ASS 渲染确定性与淡出、uosc 时间轴同步复刻纯函数、回退/在场两种 UI 冒烟、实抓 fixture 行为固定） | `mpv.com --idle=once --no-config --script=tests/density_timeline_test.lua` |
| `tests/rebuild_sched_test.lua` | 重建调度器（trailing 防抖/滑动窗口合并/run_now/idle/cancel/三连合并/未 setup 兜底） | `mpv.com --idle=once --no-config --script=tests/rebuild_sched_test.lua` |
| `tests/render_equiv_test.lua` | 渲染等价性（预计算 bake + 坐标插值 vs 旧每帧正则实现：刁钻数据经真实管线构建后 pos 采样逐字节比对，样式参数变化后仍等价） | `mpv.com --idle=once --no-config --script=tests/render_equiv_test.lua` |
| `tests/pakku_bench.lua` | 万条弹幕合并性能压测 + 渲染 tick 微基准（新渲染路径 vs 内嵌旧实现参考对照，稀疏/高密度双场景） | `mpv.com --idle=once --no-config --script=tests/pakku_bench.lua` |

---

## 致谢

- **[Tony15246/uosc_danmaku](https://github.com/Tony15246/uosc_danmaku)** —— 上游本体，本分支基于其 v2.2.0，安装与使用的绝大部分基础设施来自它
- **[pakku.js](https://github.com/xmcp/pakku.js)**（by xmcp, GPLv3）—— 弹幕合并与密度控制算法的行为复刻参考（独立 Lua 实现，未复制其源码或数据）
- **[danmu_api](https://github.com/huangxd-/danmu_api)**（by huangxd-, AGPL-3.0）—— 跨源时间轴对齐的算法思想参考（独立 Lua 实现，未复制其源码）
- **[pinyin-data](https://github.com/mozillazg/pinyin-data)**（MIT）—— 拼音谐音合并字典的数据源
- 以及上游依赖的 [弹弹play](https://www.dandanplay.com/) API、[uosc](https://github.com/tomasklaen/uosc)、[OpenCC](https://github.com/BYVoid/OpenCC)、[DanmakuConvert](https://github.com/timerring/DanmakuConvert)、[lua-inflate](https://github.com/TohruMKDM/lua-inflate) 等

---

<div align="center">

**MIT License** · 基于 [Tony15246/uosc_danmaku](https://github.com/Tony15246/uosc_danmaku) · 算法参考 [pakku.js](https://github.com/xmcp/pakku.js)

</div>

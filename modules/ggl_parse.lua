-- girigirilove（girigiri愛動漫）搜索/线路表/弹幕 JSON 的纯解析函数
-- （除 mp.utils 零 mp 依赖，单测直打；照 modules/acfun_parse.lua 同款口径）
-- 调用方：apis/ggl_search.lua、sites/ggl.lua
--
-- 接口形态（站方前端 SPA 同源接口，均在 https://m3u8.girigirilove.com/api.php 下，
-- JSON，成功 code=1；见 tests/fixtures/ggl_*.json）：
--   搜索 GET /Vod/get_list?vod_name=<kw>&offset=0&limit=24 ——
--     {"code":1,"msg":"获取成功","info":{"offset":0,"limit":24,"total":N,
--     "rows":[{"vod_id":GV号,"vod_name","vod_year","vod_remarks",…}]}}；无结果 total=0 rows=[]。
--   线路表 GET /Vod/get_detail?vod_id=<GV号> —— info.vod_play_from 为 "$$$" 分隔的线路
--     代码串（cht=繁中 / chs=简中 / DB=杜比，其余原样作标签），info.vod_play_url 为
--     "$$$" 分隔的线路集串，按索引对齐；每线路集以 "#" 分隔，每集 "标签$播放地址"
--     （标签形如 先行01/02/1080P/OVA；播放地址为 akua.girigirilove.com/…/playlist.m3u8
--     或 ana.girigirilove.com/…/NN.mp4）。getScrolling 按该地址取池——
--     ⚠️ 多线路为独立弹幕池（繁/简同集载荷不同），缓存键带线路 src 不串台。
--   弹幕 POST /Scrolling/getScrolling 头 Content-Type: application/json，body
--     {"play_url":"<播放地址>"} —— CORS 全开 curl 直达，无需 referer。响应
--     {"code":1,"info":[{"scroll_id":…,"scroll_json":{"stime":0,"mode":1,"text":"",
--     "color":"","time":秒(float),"content":"文本","style":{"color":"#ffffff"},"duration":8}}]}。
--     ⚠️ 文本在 content（text 恒空）、色在 style.color（hex，有 8 位 #ffffffff 变体
--     ——剥 alpha 取前 6 位）；mode 1滚动/2顶部/3底部（APlayer.min.js modeName 实锤，
--     →B站 1/5/4），duration 滚动 8 / 顶底 4；time 非有序。
--     合法空 = code=1 且 info=[]（该集确无弹幕）；code≠1/非 JSON = 接口错误。
-- 域名（维护备忘）：网页 ani.girigirilove.com 为 SPA 壳（播放路由 /play/{vodId}），本插件
--   规范 URL playGV{GV}-{线路}-{集}/ 仅作源识别键；海外备用 anime.girigirilove.icu
--   （仅 URL 识别用）；接口与弹幕 m3u8.girigirilove.com；播放 CDN akua./ana.；
--   www.girigirilove.com 重定向到无关站 girilove.com（勿用）。

local utils = require("mp.utils")

local M = {}

-- ============ 内部小工具 ============

-- hex 色 → 整数 RGB：接受 "#ffffff" 与 8 位 "#ffffffff"（剥 alpha 取前 6 位）；
-- 缺失/非法定义为白 0xFFFFFF
local function hex_color(s)
    if type(s) ~= "string" then return 0xFFFFFF end
    local h = s:match("^#(%x%x%x%x%x%x)")
    if not h then return 0xFFFFFF end
    return tonumber(h, 16)
end

-- 首尾空白裁剪
local function trim(s)
    return (s:match("^%s*(.-)%s*$"))
end

-- 播放地址合法性：http(s) 绝对地址，且不含控制字符/空白/引号/反斜杠
local function is_media_url(url)
    return type(url) == "string" and url:match("^https?://[^%c%s\"\\]+$") ~= nil
end

-- ============ 搜索（Vod/get_list 响应 JSON）============

-- → { ok=bool, items={ {gv_id, title, year, remarks} } }
-- ok 仅表示完成了解析流程（含无结果的空表）；code≠1 / 非 JSON 为接口错误 ok=false
function M.parse_search(json_string)
    local result = { ok = false, items = {} }
    if type(json_string) ~= "string" then return result end
    local data = utils.parse_json(json_string)
    if type(data) ~= "table" or tonumber(data.code) ~= 1 then return result end
    local info = type(data.info) == "table" and data.info or {}
    if type(info.rows) ~= "table" then
        result.ok = true
        return result
    end
    local seen = {}
    for _, row in ipairs(info.rows) do
        if type(row) == "table" and row.vod_id ~= nil then
            local id = tostring(row.vod_id)
            if id ~= "" and not seen[id] then
                seen[id] = true
                result.items[#result.items + 1] = {
                    gv_id = id,
                    title = type(row.vod_name) == "string" and row.vod_name or "",
                    year = row.vod_year ~= nil and tostring(row.vod_year) or "",
                    remarks = type(row.vod_remarks) == "string" and row.vod_remarks or "",
                }
            end
        end
    end
    result.ok = true
    return result
end

-- ============ 线路表（Vod/get_detail 响应 JSON）============

-- 线路代码 → 标签（小写比对）；未收录代码原样作标签，空代码兜底「线路N」
local LINE_LABELS = { cht = "繁中", chs = "简中", db = "杜比" }

-- 按 "$$$" 切分（线路分隔符，照站方前端 vod_play_from.split('$$$') 口径）
local function split_groups(s)
    local out = {}
    for group in (s .. "$$$"):gmatch("(.-)%$%$%$") do
        out[#out + 1] = group
    end
    return out
end

-- → { ok=bool, lines={ {label, episodes={ {gv, src, ep, label, url} }} } }
-- lines 按 vod_play_from 顺序（与 vod_play_url 按索引对齐；src = 线路索引，集数越界/非法
-- 播放地址的条目跳过）；episodes 按接口顺序编号 ep=1..n（实测升序即正片序）；
-- ok = 至少一条线路有集
function M.parse_detail(json_string)
    local result = { ok = false, lines = {} }
    if type(json_string) ~= "string" then return result end
    local data = utils.parse_json(json_string)
    if type(data) ~= "table" or tonumber(data.code) ~= 1 or type(data.info) ~= "table" then
        return result
    end
    local info = data.info
    if info.vod_id == nil or type(info.vod_play_from) ~= "string"
        or type(info.vod_play_url) ~= "string" then
        return result
    end
    local gv = tostring(info.vod_id)
    local groups = split_groups(info.vod_play_url)
    for idx, raw_from in ipairs(split_groups(info.vod_play_from)) do
        local group = groups[idx]
        if group and group ~= "" then
            local code = trim(raw_from)
            local line = {
                label = LINE_LABELS[code:lower()] or (code ~= "" and code) or ("线路" .. idx),
                episodes = {},
            }
            -- 每集 "标签$播放地址"：首个 $ 为分隔（其后全部归地址）；无 $ 时整条作地址
            for item in group:gmatch("[^#]+") do
                local name, url = item:match("^(.-)%$(.*)$")
                if not url then
                    name, url = "", item
                end
                if is_media_url(url) then
                    line.episodes[#line.episodes + 1] = {
                        gv = gv, src = idx, ep = #line.episodes + 1,
                        label = trim(name), url = url,
                    }
                end
            end
            if #line.episodes > 0 then
                result.lines[#result.lines + 1] = line
            end
        end
    end
    result.ok = #result.lines > 0
    return result
end

-- ============ 弹幕（getScrolling 响应 JSON）============

-- → { ok=bool, comments={ {time=秒, color=整数RGB, mode=1/4/5, text} } }
-- mode 映射：1滚动→1、2顶部→5、3底部→4（APlayer modeName 实锤），其余按滚动兜底；
-- ok=false = 接口错误（code≠1 / 非 JSON）；code=1 且 info=[] = 合法空（ok=true 零条）；
-- 畸形单条（缺 time/mode/content）跳过不击穿整批
local MODE_MAP = { [1] = 1, [2] = 5, [3] = 4 }

function M.parse_danmaku(json_string)
    local out = { ok = false, comments = {} }
    if type(json_string) ~= "string" then return out end
    local data = utils.parse_json(json_string)
    if type(data) ~= "table" or tonumber(data.code) ~= 1 then return out end
    out.ok = true
    if type(data.info) ~= "table" then return out end
    for _, e in ipairs(data.info) do
        local j = type(e) == "table" and e.scroll_json or nil
        if type(j) == "table" then
            local text = type(j.content) == "string" and j.content or ""
            local t = tonumber(j.time)
            local m = tonumber(j.mode)
            if text ~= "" and t and m then
                out.comments[#out.comments + 1] = {
                    time = t,
                    mode = MODE_MAP[m] or 1,
                    color = hex_color(type(j.style) == "table" and j.style.color or nil),
                    text = text,
                }
            end
        end
    end
    return out
end

return M

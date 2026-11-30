-- girigirilove 搜索/线路表/弹幕 JSON 解析单元测试
-- （基于 2026-11-30 实抓的 tests/fixtures/ggl_*.json 样本）
-- 运行：mpv.com --idle=once --no-config --script=<本文件路径>
-- 退出码非 0 或输出含 FAIL 即失败

local script_path = debug.getinfo(1, "S").source:sub(2)
local script_dir = script_path:match("^(.*)[/\\]") or "."
local root = script_dir:match("^(.*)[/\\]") or "."
package.path = root .. "/?.lua;" .. package.path

local gparse = require("modules/ggl_parse")
local utils = require("mp.utils")

local function read_file(name)
    local f = assert(io.open(script_dir .. "/fixtures/" .. name, "rb"))
    local content = f:read("*all")
    f:close()
    return content
end

local failures = 0
local function check(name, cond, detail)
    if cond then
        print("PASS " .. name)
    else
        failures = failures + 1
        print("FAIL " .. name .. (detail and ("  [" .. tostring(detail) .. "]") or ""))
    end
end

do -- parse_search：JOJO 关键词 Vod/get_list（8 条，vod_id 即 GV 号）
    local parsed = gparse.parse_search(read_file("ggl_search.json"))
    check("搜索 ok", parsed.ok)
    check("搜索条目数=8", #parsed.items == 8, ("got %d"):format(#parsed.items))
    check("首条目 gv_id=26868", parsed.items[1].gv_id == "26868", tostring(parsed.items[1].gv_id))
    check("首条目标题/年份/备注", parsed.items[1].title == "JOJO的奇妙冒险 飙马野郎"
        and parsed.items[1].year == "2026" and parsed.items[1].remarks == "完结",
        utils.format_json(parsed.items[1]))
    check("第二条目 gv_id=765", parsed.items[2].gv_id == "765", tostring(parsed.items[2].gv_id))
    check("末条目 gv_id=7141", parsed.items[8].gv_id == "7141", tostring(parsed.items[8].gv_id))
    -- 备注可为空串（岸边露伴一动也不动）
    check("备注可为空串", (function()
        for _, it in ipairs(parsed.items) do
            if it.gv_id == "25450" then return it.remarks == "" and it.year == "2020" end
        end
        return false
    end)())
    -- 无结果：code=1 total=0 rows=[] → ok 且空表（与接口错误区分）
    local empty = gparse.parse_search(read_file("ggl_search_empty.json"))
    check("空结果按无结果处理", empty.ok and #empty.items == 0)
    -- code≠1 为接口错误
    check("code≠1 接口错误", gparse.parse_search('{"code":0,"msg":"参数错误"}').ok == false)
    check("非 JSON（SPA 壳）安全",
        gparse.parse_search('<!doctype html><html lang="zh-CN"><head></head></html>').ok == false)
    check("空入参安全", gparse.parse_search("").ok == false)
    check("非字符串安全", gparse.parse_search(nil).ok == false)
    -- 同 id 去重
    local dup = gparse.parse_search(
        '{"code":1,"info":{"rows":[{"vod_id":1,"vod_name":"a"},{"vod_id":1,"vod_name":"b"}]}}')
    check("同 id 去重", dup.ok and #dup.items == 1 and dup.items[1].title == "a")
    -- 缺 rows 视为无结果（code=1 已表示流程成功）
    local norows = gparse.parse_search('{"code":1,"info":{}}')
    check("缺 rows 按无结果处理", norows.ok and #norows.items == 0)
end

do -- parse_detail：JOJO 飙马野郎线路表（2 线路 繁中/简中 × 11 集）
    local parsed = gparse.parse_detail(read_file("ggl_detail.json"))
    check("线路表 ok", parsed.ok)
    check("线路数=2", #parsed.lines == 2, ("got %d"):format(#parsed.lines))
    check("线路标签 繁中/简中（cht/chs 映射）",
        parsed.lines[1].label == "繁中" and parsed.lines[2].label == "简中",
        parsed.lines[1].label .. "/" .. tostring(parsed.lines[2] and parsed.lines[2].label))
    check("首线路 11 集", #parsed.lines[1].episodes == 11,
        ("got %d"):format(#parsed.lines[1].episodes))
    local e1 = parsed.lines[1].episodes[1]
    check("首集 gv/src/ep=26868/1/1", e1.gv == "26868" and e1.src == 1 and e1.ep == 1,
        utils.format_json(e1))
    check("首集标签 先行01", e1.label == "先行01", tostring(e1.label))
    check("首集播放地址（繁中 m3u8）", e1.url
        == "https://akua.girigirilove.com/zijian/oldanime/2026/04/cht/JoJosBizarreAdventureS6CHT/01/playlist.m3u8",
        tostring(e1.url))
    check("第2集标签 02", parsed.lines[1].episodes[2].label == "02",
        tostring(parsed.lines[1].episodes[2].label))
    check("次线路 src=2 同 11 集", #parsed.lines[2].episodes == 11
        and parsed.lines[2].episodes[1].src == 2 and parsed.lines[2].episodes[1].ep == 1,
        utils.format_json(parsed.lines[2].episodes[1]))
    -- 简中线路首集地址无 cht 段——两线路播放地址不同（弹幕接口按地址取池，独立池；
    -- 缓存键带线路 src 不串台）
    check("次线路首集播放地址（简中 m3u8，与繁中不同）", parsed.lines[2].episodes[1].url
        == "https://akua.girigirilove.com/zijian/oldanime/2026/04/JoJosBizarreAdventureS6/01/playlist.m3u8"
        and parsed.lines[2].episodes[1].url ~= e1.url, tostring(parsed.lines[2].episodes[1].url))
    -- 接口顺序升序即正片序（集数号递增）
    check("全线路集数升序", (function()
        for _, line in ipairs(parsed.lines) do
            for i = 2, #line.episodes do
                if line.episodes[i].ep <= line.episodes[i - 1].ep then return false end
            end
        end
        return true
    end)())
end

do -- parse_detail：罗梅莉亚战记（简中 9 集 + 繁中 3 集，标签纯数字 01/02…）
    local parsed = gparse.parse_detail(read_file("ggl_detail_cold.json"))
    check("冷门番 ok", parsed.ok)
    check("冷门番 2 线路 简中 9 集 / 繁中 3 集", #parsed.lines == 2
        and #parsed.lines[1].episodes == 9 and #parsed.lines[2].episodes == 3,
        ("lines %d"):format(#parsed.lines))
    local e1 = parsed.lines[1].episodes[1]
    check("冷门番首集 gv/src/ep=27224/1/1 标签 01",
        e1.gv == "27224" and e1.src == 1 and e1.ep == 1 and e1.label == "01",
        utils.format_json(e1))
    -- 线路顺序随接口 vod_play_from（chs 在前），src 即线路索引
    check("冷门番线路顺序随接口（chs 在前）",
        parsed.lines[1].label == "简中" and parsed.lines[2].label == "繁中",
        parsed.lines[1].label .. "/" .. tostring(parsed.lines[2].label))
    local e23 = parsed.lines[2].episodes[3]
    check("繁中线路末集 ep=3 地址", e23.src == 2 and e23.ep == 3 and e23.url
        == "https://akua.girigirilove.com/zijian/oldanime/2026/10/cht/RomeliaSenkiCHT/03/playlist.m3u8",
        utils.format_json(e23))
end

do -- parse_detail：剧场版 银魂 吉原大炎上（2 线路 × 1 集，标签 1080P）
    local parsed = gparse.parse_detail(read_file("ggl_detail_movie.json"))
    check("剧场版 ok", parsed.ok)
    check("剧场版 2 线路各 1 集", #parsed.lines == 2
        and #parsed.lines[1].episodes == 1 and #parsed.lines[2].episodes == 1)
    local e1 = parsed.lines[1].episodes[1]
    check("剧场版首集 gv=27164 标签 1080P",
        e1.gv == "27164" and e1.src == 1 and e1.ep == 1 and e1.label == "1080P",
        utils.format_json(e1))
    -- 剧场版：单集无 {集} 段
    check("剧场版 m3u8 无集数段", e1.url
        == "https://akua.girigirilove.com/zijian/oldanime/2026/07/cht/GintamaYoshiwarainFlamesCHT/playlist.m3u8",
        tostring(e1.url))
end

do -- parse_detail：异兽魔都 第一季（单线路 13 集含 OVA，mp4 地址）
    local parsed = gparse.parse_detail(read_file("ggl_detail_mp4.json"))
    check("单线路 ok", parsed.ok and #parsed.lines == 1 and parsed.lines[1].label == "简中",
        ("lines %d"):format(#parsed.lines))
    check("单线路 13 集", #parsed.lines[1].episodes == 13,
        ("got %d"):format(#parsed.lines[1].episodes))
    check("首集 mp4 地址", parsed.lines[1].episodes[1].url
        == "https://ana.girigirilove.com/zijian/anime/2024/0219/Dorohedoro/01.mp4",
        tostring(parsed.lines[1].episodes[1].url))
    check("末集标签 OVA", parsed.lines[1].episodes[13].label == "OVA"
        and parsed.lines[1].episodes[13].ep == 13, utils.format_json(parsed.lines[1].episodes[13]))
end

do -- parse_detail：合成边界
    check("空入参安全", gparse.parse_detail("").ok == false)
    check("非字符串安全", gparse.parse_detail(nil).ok == false)
    check("非 JSON（SPA 壳）安全", gparse.parse_detail("<html><body>SPA</body></html>").ok == false)
    check("code≠1 接口错误", gparse.parse_detail('{"code":0,"msg":"error","info":{}}').ok == false)
    check("缺 vod_id 不认", gparse.parse_detail(
        '{"code":1,"info":{"vod_play_from":"cht","vod_play_url":"01$https://a.test/1.m3u8"}}').ok == false)
    check("空线路串不认", gparse.parse_detail(
        '{"code":1,"info":{"vod_id":9,"vod_play_from":"","vod_play_url":""}}').ok == false)
    -- 线路代码未收录原样作标签；空代码兜底「线路N」；DB 映射杜比且 src 为线路索引
    local codes = gparse.parse_detail(
        '{"code":1,"info":{"vod_id":9,"vod_play_from":"$$$DB","vod_play_url":"01$https://a.test/1.m3u8$$$1080P$https://a.test/2.m3u8"}}')
    check("空代码兜底线路1 / DB 映射杜比", codes.ok and #codes.lines == 2
        and codes.lines[1].label == "线路1" and codes.lines[2].label == "杜比"
        and codes.lines[2].episodes[1].src == 2, utils.format_json(codes.lines))
    local unknown = gparse.parse_detail(
        '{"code":1,"info":{"vod_id":9,"vod_play_from":"xyz","vod_play_url":"01$https://a.test/1.m3u8"}}')
    check("未知代码原样作标签", unknown.ok and unknown.lines[1].label == "xyz")
    -- 非法播放地址条目跳过，集数按保留条目重新编号
    local junk = gparse.parse_detail(
        '{"code":1,"info":{"vod_id":9,"vod_play_from":"cht","vod_play_url":"01$javascript:;#02$#03$ftp://a.test/3#04$https://a.test/4.m3u8"}}')
    check("非法地址跳过并重编号", junk.ok and #junk.lines[1].episodes == 1
        and junk.lines[1].episodes[1].ep == 1 and junk.lines[1].episodes[1].label == "04"
        and junk.lines[1].episodes[1].url == "https://a.test/4.m3u8",
        utils.format_json(junk.lines))
    -- 无 $ 条目整条作地址、标签留空
    local nodollar = gparse.parse_detail(
        '{"code":1,"info":{"vod_id":9,"vod_play_from":"cht","vod_play_url":"https://a.test/1.m3u8#02$https://a.test/2.m3u8"}}')
    check("无 $ 条目整条作地址", nodollar.ok and #nodollar.lines[1].episodes == 2
        and nodollar.lines[1].episodes[1].label == ""
        and nodollar.lines[1].episodes[1].url == "https://a.test/1.m3u8"
        and nodollar.lines[1].episodes[2].label == "02",
        utils.format_json(nodollar.lines))
    -- 线路串与集串长度不齐：仅按有集串的线路出表，src 仍为线路索引
    local misaligned = gparse.parse_detail(
        '{"code":1,"info":{"vod_id":9,"vod_play_from":"cht$$$chs","vod_play_url":"01$https://a.test/1.m3u8"}}')
    check("线路/集串不齐只出有集线路", misaligned.ok and #misaligned.lines == 1
        and misaligned.lines[1].episodes[1].src == 1, utils.format_json(misaligned.lines))
    -- 地址含引号/空白/反斜杠等不合法即跳过
    check("地址含引号拒绝", gparse.parse_detail(
        '{"code":1,"info":{"vod_id":9,"vod_play_from":"cht","vod_play_url":"01$https://a.test/x\\"y.m3u8"}}').ok == false)
    check("地址含空白拒绝", gparse.parse_detail(
        '{"code":1,"info":{"vod_id":9,"vod_play_from":"cht","vod_play_url":"01$https://a.test/x y.m3u8"}}').ok == false)
    -- 地址含查询串合法
    local query = gparse.parse_detail(
        '{"code":1,"info":{"vod_id":9,"vod_play_from":"cht","vod_play_url":"01$https://a.test/1.m3u8?token=abc&x=1"}}')
    check("地址含查询串合法", query.ok
        and query.lines[1].episodes[1].url == "https://a.test/1.m3u8?token=abc&x=1",
        tostring(query.lines[1] and query.lines[1].episodes[1].url))
end

do -- parse_danmaku：JOJO ep1（266 条，mode 1滚动/2顶/3底 → B站 1/5/4）
    local parsed = gparse.parse_danmaku(read_file("ggl_danmaku.json"))
    check("弹幕 ok", parsed.ok)
    check("条数=266", #parsed.comments == 266, ("got %d"):format(#parsed.comments))
    local n1, n4, n5 = 0, 0, 0
    for _, c in ipairs(parsed.comments) do
        if c.mode == 1 then n1 = n1 + 1 elseif c.mode == 4 then n4 = n4 + 1
        elseif c.mode == 5 then n5 = n5 + 1 end
    end
    check("mode 映射分布 1×262/4×1/5×3", n1 == 262 and n4 == 1 and n5 == 3,
        ("1:%d 4:%d 5:%d"):format(n1, n4, n5))
    -- 首条：文本在 content（text 字段恒空）、色在 style.color
    local first = parsed.comments[1]
    check("首条形状", first.time == 31.018983 and first.mode == 1
        and first.color == 16777215 and first.text == "没有弹幕嘛",
        utils.format_json(first))
    -- 8 位色 #ffffffff：剥 alpha 取前 6 位
    local alpha_ok = false
    for _, c in ipairs(parsed.comments) do
        if c.time == 2219 and c.text == "脚力这么大？" then
            alpha_ok = c.color == 16777215
            break
        end
    end
    check("8 位色剥 alpha（#ffffffff→16777215）", alpha_ok)
    -- 顶部弹幕（mode 2→B站 5）带非白颜色 #ff33ff
    local top_ok = false
    for _, c in ipairs(parsed.comments) do
        if c.time == 41.271802 and c.mode == 5 and c.color == 16724991
        and c.text:sub(1, 4) == "jooo" then
            top_ok = true
            break
        end
    end
    check("顶部弹幕 mode 2→5 与 hex 色换算", top_ok)
    -- 非白颜色 #a0ee00 → 10546688
    local color_ok = false
    for _, c in ipairs(parsed.comments) do
        if c.time == 1341.125773 and c.text == "這時代是否沒替身使者？" then
            color_ok = c.color == 10546688
            break
        end
    end
    check("hex 色换算 #a0ee00→10546688", color_ok)
    -- time 可为整数（JSON int）
    check("整数 time 透传", (function()
        for _, c in ipairs(parsed.comments) do
            if c.time == 2219 then return true end
        end
        return false
    end)())
end

do -- parse_danmaku：剧场版 银魂 吉原大炎上（18 条稀疏样本，全滚动）
    local parsed = gparse.parse_danmaku(read_file("ggl_danmaku_movie.json"))
    check("剧场版弹幕 ok", parsed.ok)
    check("剧场版条数=18", #parsed.comments == 18, ("got %d"):format(#parsed.comments))
    check("剧场版首条", parsed.comments[1].time == 205
        and parsed.comments[1].text == "要是我把这片街都烧了呢？",
        utils.format_json(parsed.comments[1]))
    local all_mode1 = true
    for _, c in ipairs(parsed.comments) do
        if c.mode ~= 1 then all_mode1 = false break end
    end
    check("剧场版全为滚动弹幕", all_mode1)
end

do -- parse_danmaku：合法空 / 接口错误 / 畸形单条（两口径区分：空≠错误）
    check("合法空（code=1 info=[]）ok 零条",
        gparse.parse_danmaku('{"code":1,"msg":"success","info":[]}').ok
        and #gparse.parse_danmaku('{"code":1,"msg":"success","info":[]}').comments == 0)
    check("code≠1 接口错误", gparse.parse_danmaku('{"code":0,"msg":"error"}').ok == false)
    check("非 JSON 安全", gparse.parse_danmaku("<html>err</html>").ok == false)
    check("空入参安全", gparse.parse_danmaku("").ok == false)
    check("非字符串安全", gparse.parse_danmaku(nil).ok == false)
    -- 畸形单条（缺 time / 空 content / 缺 scroll_json）跳过不击穿整批
    local mixed = gparse.parse_danmaku('{"code":1,"info":['
        .. '{"scroll_json":{"mode":1,"time":"x","content":"畸形","style":{"color":"#ffffff"}}},'
        .. '{"scroll_json":{"mode":1,"time":1.5,"content":"","style":{"color":"#ffffff"}}},'
        .. '{"other":1},'
        .. '{"scroll_json":{"mode":2,"time":2.5,"content":"顶","style":{"color":"#ff33ff"}}}]}')
    check("畸形条目跳过不击穿", mixed.ok and #mixed.comments == 1
        and mixed.comments[1].text == "顶" and mixed.comments[1].mode == 5
        and mixed.comments[1].color == 16724991)
    -- 缺 style / mode 未知 → 白色 / 滚动兜底（APlayer modeName default=scroll 同口径）
    local edge = gparse.parse_danmaku('{"code":1,"info":['
        .. '{"scroll_json":{"mode":9,"time":3.5,"content":"未知模式"}}]}')
    check("未知 mode 按滚动兜底", edge.ok and #edge.comments == 1
        and edge.comments[1].mode == 1 and edge.comments[1].color == 16777215)
    -- code 为字符串数字亦认
    check("字符串 code 认可", gparse.parse_danmaku('{"code":"1","info":[]}').ok == true)
end

print(failures == 0 and "ALL PASS" or (failures .. " FAILED"))
-- os.exit 直杀：mpv 正常 quit 的关机路径在 Windows 控制台代理下偶发挂起（测试环境已知问题）
os.exit(failures > 0 and 1 or 0)

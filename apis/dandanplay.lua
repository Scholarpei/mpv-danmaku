local duration_info = require("modules/source_duration")
local msg = require('mp.msg')
local utils = require("mp.utils")
local dcache = require("modules/danmaku_cache")
local source_status = require("modules/source_status")
local ddp_resume = require("modules/ddp_resume")

local function extract_url(url)
    local path = url:match("^https?://[^/]+(/[^%?]*)")
    return path
end

local function generateXSignature(url, time, appid, app_accept)
    local url_path = extract_url(url)
    if not url_path then
        return nil
    end

    local dataToHash = string.format("%s%d%s%s", AES.ECB.decrypt(KEY, Base64.decode(appid)),
    time, url_path, AES.ECB.decrypt(KEY, Base64.decode(app_accept)))
    local hash = Sha256(dataToHash)
    local base64Hash = Base64.encode(hex_to_bin(hash))
    return base64Hash
end

-- 写入history.json
-- 读取episodeId获取danmaku
-- meta: {anime=, episode=} 标题快照（调用方同步段捕获，供源状态汇总显示）
function set_episode_id(input, from_menu, api_server, meta)
    from_menu = from_menu or false
    meta = meta or {}
    -- 台账占位换键：续载会话 begin() 预登记的 "extra:ddp" 等待行在 fetch_danmaku 的
    -- ensure 处换键为真实 comment URL；各调用方不传 kind，统一在此注入避免逐点遗漏
    if meta.kind == nil then meta.kind = "ddp" end
    DANMAKU.source = "dandanplay"
    local selected_server = api_server
    for url, source in pairs(DANMAKU.sources) do
        if source.from == "api_server" then
            if not source.from_history then
                DANMAKU.sources[url] = nil
                -- 统计台账同步移除（该源已彻底驱逐；from_history 分支保留条目，settle 可接管）
                source_status.remove(url)
            else
                DANMAKU.sources[url]["data"] = nil
            end
        end
    end

    if not api_server then
        if DANMAKU.api_server ~= nil then
            selected_server = DANMAKU.api_server
        else
            local servers = get_api_server_list(options.api_server)
            if servers and #servers > 0 then
                selected_server = servers[1]
            end
        end
    end

    DANMAKU.api_server = selected_server

    local episodeId = tonumber(input)
    write_history(episodeId, selected_server)
    set_danmaku_button()
    fetch_danmaku(episodeId, from_menu, selected_server, meta)
end

-- 回退使用额外的弹幕获取方式
function get_danmaku_fallback(query)
    -- direct_reason：站点直连失败原因（无直连分支命中时为 nil），拼进终态上报
    local function do_fallback(direct_reason)
        -- 逗号分隔多服务器顺序尝试（与 api_server 多值惯例一致），任一成功即止；
        -- 全部失败才上报失败状态
        local servers = {}
        for s in tostring(options.fallback_server or ""):gmatch("[^,]+") do
            s = s:gsub("^%s+", ""):gsub("%s+$", "")
            if s ~= "" then servers[#servers + 1] = s end
        end
        if #servers == 0 then
            source_status.mark_failed(query,
                direct_reason and ("直连失败（" .. direct_reason .. "）且未配置备用服务器")
                or "直连失败且未配置备用服务器", "备用服务器")
            return
        end

        local function attempt(i)
            local server = servers[i]
            if not server then
                source_status.mark_failed(query,
                    direct_reason and ("直连失败（" .. direct_reason .. "），备用服务器无数据或返回格式不正确")
                    or "无数据或返回格式不正确", "备用服务器")
                return
            end
            local url = server .. "/?ac=dm&url=" .. query
            msg.verbose("尝试获取弹幕：" .. url)

            local args = make_danmaku_request_args("GET", url)
            if not args then
                attempt(i + 1)
                return
            end

            fetch_danmaku_data(args, function(data)
                if data ~= nil and data["xml"] ~= nil then
                    if DANMAKU.sources[query] ~= nil then
                        DANMAKU.sources[query]["data"] = data["xml"]
                    else
                        DANMAKU.sources[query] = {from = "user_custom", provider = "兜底服务器", data = data["xml"]}
                    end
                    load_danmaku(true, nil, true)
                    return
                end

                if not data or not data["comments"] or data["count"] <= 1 then
                    msg.info("备用服务器无数据或返回格式不正确：" .. server)
                    attempt(i + 1)
                    return
                end

                save_danmaku_data(data["comments"], query, "user_custom")
                if DANMAKU.sources[query] and DANMAKU.sources[query].provider == nil then
                    DANMAKU.sources[query].provider = "兜底服务器"
                end
                load_danmaku(true, nil, true)
            end, function(err)
                -- 网络层失败：续试下一台（旧实现不传 on_error，fetch_danmaku_data 的
                -- error 分支不回调——兜底链在此静默中断，既不试下一台也不上报失败）
                msg.warn("备用服务器请求失败：" .. server .. "：" .. tostring(err))
                attempt(i + 1)
            end)
        end

        attempt(1)
    end

    -- 站点直连结果汇入：成功即止；合法无数据（no_data）记 empty 终态不走兜底
    -- （dmku 兜底只按主流站点 URL 索引、不会有该站数据，且站点侧已确认无弹幕）；
    -- 失败先软记录直连原因（note_error，保持等待态供兜底轮翻转；reason 缺失不记
    -- 垃圾备注）再进兜底
    local function dispatch_result(ok, no_data, reason)
        if ok then return end
        if no_data then
            source_status.mark_empty(query, reason or "该集无弹幕", "直连站点")
            return
        end
        if reason then source_status.note_error(query, reason) end
        do_fallback(reason)
    end

    -- 各站直连 loader 回调统一三参 callback(ok, no_data, reason)，经 dispatch_result
    -- 汇入台账（no_data=合法空、reason=具体失败原因，由各 loader 失败点透传）
    if query:find('bilibili.com') or query:find('bilivideo.c[nom]+') then
        load_danmaku_for_bilibili(query, dispatch_result)
        return
    end

    if query:find('bahamut.akamaized.net') or query:find('ani.gamer.com.tw') then
        load_danmaku_for_bahamut(query, dispatch_result)
        return
    end

    if query:find('animeko.org') then
        load_danmaku_for_animeko(query, dispatch_result)
        return
    end

    if query:find('mddcloud.com.cn') then
        load_danmaku_for_maiduidui(query, dispatch_result)
        return
    end

    if query:find('acfun.cn') then
        load_danmaku_for_acfun(query, dispatch_result)
        return
    end

    if query:find('ezdmw.org') or query:find('ezdmw.com') then
        load_danmaku_for_ezdmw(query, dispatch_result)
        return
    end

    if query:find('girigirilove.com') or query:find('girigirilove.icu') then
        load_danmaku_for_ggl(query, dispatch_result)
        return
    end

    if query:find('yfsp.tv') or query:find('iyf.tv') then
        load_danmaku_for_aiyifan(query, dispatch_result)
        return
    end

    if query:find('cycani.org') then
        load_danmaku_for_cyc(query, dispatch_result)
        return
    end

    if query:find('lanerc.life') then
        load_danmaku_for_omofun(query, dispatch_result)
        return
    end

    if query:find('mgtv.com') then
        load_danmaku_for_mgtv(query, dispatch_result)
        return
    end

    if query:find('iqiyi.com') then
        load_danmaku_for_iqiyi(query, dispatch_result)
        return
    end

    if query:find('v.qq.com') then
        load_danmaku_for_tencent(query, dispatch_result)
        return
    end

    if query:find('v.youku.com') then
        load_danmaku_for_youku(query, dispatch_result)
        return
    end

    do_fallback()
end

-- 返回弹幕请求参数
-- max_time 可选：curl --max-time 预算，默认 30s；配 60s Lua 侧定时器的
-- parallel_requests 流程（search/match/extcomment）传 70 保持定时器先生效
function make_danmaku_request_args(method, url, headers, body, max_time)
    local args = {
        "curl",
        "--ssl-no-revoke",
        "-L",
        "-X",
        method,
        "-H",
        "Accept: application/json",
        "-H",
        "User-Agent: " .. options.user_agent,
    }

    if headers then
        for k, v in pairs(headers) do
            table.insert(args, '-H')
            table.insert(args, string.format('%s: %s', k, v))
        end
    end

    if body then
        table.insert(args, '-d')
        table.insert(args, utils.format_json(body))
        table.insert(args, '-H')
        table.insert(args, 'Content-Type: application/json')
    end

    table.insert(args, '--compressed')

    if url:find("api%.dandanplay%.") then
        local time = os.time()
        local appid = "UgjRIH45lE1BBLNmir1WKw=="
        local app_accept = "SzuWlFZAPRMqeWf9qmfp8dcvYr3hvxuSrIRZuAeEfko="
        table.insert(args, '-H')
        table.insert(args, string.format('X-AppId: %s', AES.ECB.decrypt(KEY, Base64.decode(appid))))
        table.insert(args, '-H')
        table.insert(args, string.format('X-Signature: %s', generateXSignature(url, time, appid, app_accept)))
        table.insert(args, '-H')
        table.insert(args, string.format('X-Timestamp: %s', time))
    end

    if options.proxy ~= "" then
        table.insert(args, '-x')
        table.insert(args, options.proxy)
    end

    append_curl_timeout(args, max_time)
    table.insert(args, url)

    return args
end

local function normalize_danmaku_response(d)
    if not d then return d end
    -- 已经是 comments/count 格式则直接返回
    if d.comments or d.count then return d end

    if d.danmuku and type(d.danmuku) == "table" then
        local out = {}
        for _, item in ipairs(d.danmuku) do
            -- item 预期为数组，索引: 1=time, 2=pos(right/top/bottom), 3=color(hex), 5=content
            local time = tonumber(item[1]) or 0
            local pos = item[2] or "right"
            local color = item[3] or ""
            local content = item[5] or item[4] or ""

            local mode = 1
            if pos == "right" then
                mode = 1
            elseif pos == "top" then
                mode = 4
            elseif pos == "bottom" then
                mode = 5
            end

            local colorDec = 16777215
            if type(color) == "number" then
                colorDec = color
            elseif type(color) == "string" then
                colorDec = hex_to_int_color(color)
            end

            local p = string.format("%.2f,%d,%d", time, mode, colorDec)
            table.insert(out, { p = p, m = content })
        end
        -- danum 为声明总数，个别服务会在数组开头多吐冗余项，取末尾 danum 条对齐（danmaku-anywhere 同款处理）
        local danum = tonumber(d.danum)
        if danum and danum > 0 and danum < #out then
            local trimmed = {}
            for i = #out - danum + 1, #out do
                trimmed[#trimmed + 1] = out[i]
            end
            out = trimmed
        end
        return { comments = out, count = danum or #out }
    end

    return d
end

-- 尝试通过解析文件名匹配剧集
local function match_episode(animeTitle, bangumiId, episode_num, api_server)
    local url = api_server .. "/api/v2/bangumi/" .. bangumiId
    local args = make_danmaku_request_args("GET", url)

    if args == nil then
        return
    end

    call_cmd_async(args, function(error, json)
        if error then
            show_message("HTTP 请求失败，打开控制台查看详情", 5)
            msg.error(error)
            return
        end

        local data = utils.parse_json(json)
        if not data or not data.bangumi or not data.bangumi.episodes then
            msg.info("无结果")
            return
        end

        local found = false
        for _, episode in ipairs(data.bangumi.episodes) do
            local ep_num = tonumber(episode.episodeNumber)
            if ep_num and ep_num == tonumber(episode_num) then
                DANMAKU.anime = animeTitle
                DANMAKU.episode = episode.episodeTitle
                set_episode_id(episode.episodeId, nil, api_server,
                    {anime = DANMAKU.anime, episode = DANMAKU.episode})
                found = true
                break
            end
        end
        -- 集数超出源分集表：如实上报并走兜底搜索（原先静默无操作——matched 已前置，
        -- final_cb 不再触发，用户无从发现匹配失败）
        if not found then
            local reason = ("第%s话不存在（该源共%d话）")
                :format(tostring(episode_num), #data.bangumi.episodes)
            show_message(reason, 5)
            msg.warn("match_episode: " .. reason)
            mp.commandv("script-message", "auto_load_fallback")
        end
    end)
end

-- ---------------------------------------------------------------------------
-- 历史续载校验：服务器分集表定位真实 episodeId/episodeTitle（替代 episodeId 盲算）
-- 盲算（history_id + 集数差）会把 episodeId 落到全局 ID 空间里其他条目（如源 25 集的
-- 番播到本地第 26 集），加载错误内容却显示本地拼的「第N话」成功。此处经
-- /api/v2/bangumi/{id} 分集表按锚点定位（modules/ddp_resume.lua 纯函数），显示源端
-- 真实标题；越界如实失败，绝不拿猜测值冒充。
-- ---------------------------------------------------------------------------

-- 会话级分集表缓存（换集/预取共用，键含 server——各镜像库不一致）
local bangumi_cache = {}

-- 拉取分集表；callback(ok, entry)，entry = { episodes=, anime_title= }
-- 成功才缓存（失败可重试：网络恢复/镜像恢复后下一集续载即自愈）
local function fetch_bangumi_episodes(api_server, bangumi_id, callback)
    local key = ddp_resume.cache_key(api_server, bangumi_id)
    local hit = bangumi_cache[key]
    if hit ~= nil then
        callback(true, hit)
        return
    end
    local url = api_server .. "/api/v2/bangumi/" .. bangumi_id
    local args = make_danmaku_request_args("GET", url)
    if args == nil then
        callback(false, nil)
        return
    end
    call_cmd_async(args, function(error, json)
        local entry = nil
        if not error then
            local data = utils.parse_json(json)
            if data and data.bangumi and type(data.bangumi.episodes) == "table"
                and #data.bangumi.episodes > 0 then
                entry = { episodes = data.bangumi.episodes }
                -- 详情接口无 animeTitle 单字段，titles[] 取「主标题」（缺失回退首项）
                local titles = data.bangumi.titles
                if type(titles) == "table" then
                    for _, t in ipairs(titles) do
                        if type(t) == "table" and t.language == "主标题"
                            and t.title and t.title ~= "" then
                            entry.anime_title = t.title
                            break
                        end
                    end
                    if entry.anime_title == nil and type(titles[1]) == "table"
                        and titles[1].title and titles[1].title ~= "" then
                        entry.anime_title = titles[1].title
                    end
                end
            end
        end
        if entry ~= nil then
            bangumi_cache[key] = entry
            callback(true, entry)
        else
            msg.verbose("分集表获取失败：" .. url)
            callback(false, nil)
        end
    end)
end

-- 续载校验入口：main.lua dandanplay_flow 的 history_id 分支调入
-- fallback_display：分集表拿不到时回退旧算术的显示底子（本地拼「第N话」/历史标题）
-- expected_path：迟到回调防护——bangumi 响应到达时已换集则放弃（异步边界比旧链路前移）
function resume_dandanplay_episode(history_id, delta, api_server, fallback_display, expected_path)
    local function stale_guard()
        return expected_path ~= nil and mp.get_property("path") ~= expected_path
    end

    -- 无可用服务器：回退旧算术（与旧版行为一致，显示标注未校验）
    local server = api_server or DANMAKU.api_server
    if server == nil then
        local servers = get_api_server_list(options.api_server)
        server = servers and servers[1] or nil
    end
    if server == nil then
        DANMAKU.episode = (fallback_display or "") .. "（未校验）"
        set_episode_id(tonumber(history_id) + delta, nil, nil, { episode = DANMAKU.episode })
        return
    end

    -- 锚 episodeId 异常（非数字，历史记录损坏）：无法算术也无法校验，如实失败
    local bangumi_id = ddp_resume.split_episode_id(history_id)
    if bangumi_id == nil then
        local reason = "锚 episodeId 非数字（历史记录异常）"
        source_status.mark_failed("extra:ddp", reason, "弹弹play续载失败")
        show_message(reason, 5)
        msg.warn("resume_dandanplay_episode: " .. reason)
        return
    end

    fetch_bangumi_episodes(server, bangumi_id, function(ok, entry)
        if stale_guard() then
            msg.verbose("续载校验回调到达时已换集，放弃")
            return
        end
        if ok then
            local ep, reason = ddp_resume.select_episode(entry.episodes, history_id, delta)
            if ep then
                -- 源端真实标题：显示、meta、history 全链一致
                if entry.anime_title then DANMAKU.anime = entry.anime_title end
                DANMAKU.episode = ep.episodeTitle
                set_episode_id(ep.episodeId, nil, server,
                    { anime = DANMAKU.anime, episode = DANMAKU.episode })
                msg.verbose(("续载校验命中（via=%s）：%s")
                    :format(tostring(ep.via), tostring(DANMAKU.episode)))
            else
                -- 诚实失败：不调 set_episode_id（不写错误 history），台账留痕，兜底搜索
                source_status.mark_failed("extra:ddp", reason, "弹弹play续载失败")
                show_message(reason, 5)
                msg.warn("dandanplay 续载校验失败：" .. tostring(reason))
                mp.commandv("script-message", "auto_load_fallback")
            end
        else
            -- 分集表拿不到（网络失败/404 不细分）：回退旧算术保可用，显示标注未校验
            DANMAKU.episode = (fallback_display or "") .. "（未校验）"
            set_episode_id(tonumber(history_id) + delta, nil, server, { episode = DANMAKU.episode })
        end
    end)
end

-- 预取共用：只解析不加载；callback(真实 episodeId | nil)（越界/校验失败不盲预取）
function resolve_ddp_episode_id(anchor_id, delta, api_server, callback)
    local bangumi_id = ddp_resume.split_episode_id(anchor_id)
    if bangumi_id == nil then
        callback(nil)
        return
    end
    local server = api_server or DANMAKU.api_server
    if server == nil then
        local servers = get_api_server_list(options.api_server)
        server = servers and servers[1] or nil
    end
    if server == nil then
        callback(nil)
        return
    end
    fetch_bangumi_episodes(server, bangumi_id, function(ok, entry)
        if not ok then
            callback(nil)
            return
        end
        local ep = ddp_resume.select_episode(entry.episodes, anchor_id, delta)
        callback(ep and ep.episodeId or nil)
    end)
end

local function match_anime()
    local anime_type = "tvseries"
    local title, season_num, episode_num = parse_title()
    if not episode_num then
        mp.commandv("script-message", "auto_load_fallback")
        msg.error("无法解析剧集信息")
        return
    end

    if title:match("OVA") or title:match("OAD") then
        anime_type = "ova"
    end

    -- 并发在多个 api_server 上搜索，遇到第一个可接受的匹配就取消其余请求
    local encoded_query = url_encode(title)
    local servers = get_api_server_list(options.api_server)

    local matched = false
    local cancel_fn = nil

    local function build_args(server)
        local url = server .. "/api/v2/search/anime"
        local full_url = url .. "?keyword=" .. encoded_query
        return make_danmaku_request_args("GET", full_url, nil, nil, 70)
    end

    local function per_response(server, err, out)
        if matched then return end
        if err then
            msg.debug(("search anime failed for %s: %s"):format(server, tostring(err)))
            return
        end
        local data = utils.parse_json(out)
        if not data or not data.animes then
            return
        end
        local local_candidates = {}
        for _, anime in ipairs(data.animes) do
            if anime.type == anime_type then
                table.insert(local_candidates, anime)
            end
        end
        if #local_candidates == 1 then
            matched = true
            local a = local_candidates[1]
            match_episode(a.animeTitle, a.bangumiId, episode_num, server)
            if cancel_fn then pcall(cancel_fn) end
            return
        end
        if #local_candidates > 1 and season_num then
            local best_match, best_score = nil, -1
            local target_title = title
            if tonumber(season_num) > 1 then
                target_title = title .. " 第" .. number_to_chinese(season_num) .. "季"
            end
            for _, anime in ipairs(local_candidates) do
                local animeTitle = tostring(anime.animeTitle or "")
                animeTitle = animeTitle:gsub("^%s*(.-)%s*$", "%1")
                            :gsub("%s*%(.-%)%s*$", "")
                            :gsub("%s*【.-】.*$", "")
                if animeTitle:match("第一[季部]") and tonumber(season_num) == 1 then
                    target_title = title .. " 第一季"
                end
                local score = jaro_winkler(target_title, animeTitle)
                msg.debug(("候选: %s -> 相似度 %.3f"):format(animeTitle, score))
                if score > best_score then
                    best_score = score
                    best_match = anime
                end
            end
            if best_match and best_score >= 0.75 then
                matched = true
                msg.info(("模糊匹配选中: %s (score=%.2f)"):format(best_match.animeTitle, best_score))
                match_episode(best_match.animeTitle, best_match.bangumiId, episode_num, server)
                if cancel_fn then pcall(cancel_fn) end
                return
            end
        end
        -- 未找到可接受匹配，继续等待其他服务器的返回
    end

    local function final_cb()
        if not matched then
            mp.commandv("script-message", "auto_load_fallback")
            msg.info("没有找到合适的匹配结果")
        end
    end

    cancel_fn = parallel_requests(servers, build_args, per_response, final_cb, { concurrency = 5, per_request_timeout = 60 })
end

-- 执行哈希匹配获取弹幕
local function match_file(file_path, file_name, callback)
    -- 计算文件哈希
    local hash = nil
    local file_info = utils.file_info(file_path)
    if file_info and file_info.size >= 16 * 1024 * 1024 then
        local file, error = io.open(normalize(file_path), 'rb')
        if file and not error then
            local m = MD5.new()
            for _ = 1, 16 * 1024 do
                local content = file:read(1024)
                if not content then
                    break
                end
                m:update(content)
            end
            file:close()
            hash = m:finish()
        end
    end

    if hash then msg.info('hash:', hash) end

    local title, season_num, episode_num = parse_title()
    if title and episode_num then
        if season_num then
            file_name = title .. " S" .. season_num .. "E" .. episode_num
        else
            file_name = title .. " E" .. episode_num
        end
    else
        file_name = title
    end

    local servers = get_api_server_list(options.api_server)

    local matched = false
    local cancel_fn = nil

    local function build_args(server)
        local url = server .. "/api/v2/match"
        return make_danmaku_request_args("POST", url, { ["Content-Type"] = "application/json" }, {
            fileName = file_name,
            fileHash = hash or "a1b2c3d4e5f67890abcd1234ef567890",
            matchMode = "hashAndFileName"
        }, 70)
    end

    local function per_response(server, err, out)
        if matched then return end
        if err then
            msg.debug(("match failed for %s: %s"):format(server, tostring(err)))
            return
        end
        local data = utils.parse_json(out)
        if not data or not data.isMatched then
            return
        end
        matched = true
        DANMAKU.anime = data.matches[1].animeTitle
        DANMAKU.episode = data.matches[1].episodeTitle

        set_episode_id(data.matches[1].episodeId, nil, server,
            {anime = DANMAKU.anime, episode = DANMAKU.episode})
        if cancel_fn then pcall(cancel_fn) end
        if callback then pcall(callback) end
    end

    local function final_cb()
        if not matched then
            mp.commandv("script-message", "auto_load_fallback")
            callback("没有找到hash匹配的剧集")
        end
    end

    cancel_fn = parallel_requests(servers, build_args, per_response, final_cb, { concurrency = 5, per_request_timeout = 60 })
end

-- 异步获取弹幕数据
-- on_error 为可选的第三参：网络失败钩子（弹幕主路径用来做过期缓存兜底），既有调用方不传行为不变
function fetch_danmaku_data(args, callback, on_error)
    call_cmd_async(args, function(error, json)
        if error then
            show_message("获取数据失败", 3)
            msg.error("HTTP 请求失败：" .. error)
            if on_error then on_error(error) end
            return
        end
        local data = utils.parse_json(json)
        if data ~= nil then
            data = normalize_danmaku_response(data)
        else
            local danmaku = parse_xml_danmaku(json)
            if #danmaku > 0 then
                data = {}
                data["xml"] = danmaku
            end
        end
        callback(data)
    end)
end

-- 保存弹幕数据
function save_danmaku_data(comments, query, danmaku_source)
    local danmaku_list = save_danmaku_to_list(comments)

    if DANMAKU.sources[query] ~= nil then
        DANMAKU.sources[query]["data"] = danmaku_list
    else
        DANMAKU.sources[query] = {from = danmaku_source, data = danmaku_list}
    end
end

-- 已解析的弹幕列表直接落源（调用方先 parse 过、判空与落源共用一次解析结果）
function save_danmaku_list(url, danmaku_list)
    if DANMAKU.sources[url] ~= nil then
        DANMAKU.sources[url]["data"] = danmaku_list
    else
        DANMAKU.sources[url] = {from = "user_custom", data = danmaku_list}
    end
end

function save_danmaku_xml(url, xml_string)
    save_danmaku_list(url, parse_xml_danmaku(xml_string))
end

function save_danmaku_json(url, json_string)
    local danmaku_list = parse_json_danmaku(json_string)

    if DANMAKU.sources[url] ~= nil then
        DANMAKU.sources[url]["data"] = danmaku_list
    else
        DANMAKU.sources[url] = {from = "user_custom", data = danmaku_list}
    end
end

function save_danmaku_downloaded(url, downloaded_file)
    local danmaku_list = parse_danmaku_file(downloaded_file)
    if file_exists(downloaded_file) then
        os.remove(downloaded_file)
    end
    if DANMAKU.sources[url] ~= nil then
        DANMAKU.sources[url]["data"] = danmaku_list
    else
        DANMAKU.sources[url] = {from = "user_custom", data = danmaku_list}
    end
end

-- 处理获取到的数据（meta: 标题快照，随数据落源条目供汇总/菜单显示）
function handle_fetched_danmaku(data, url, from_menu, meta)
    meta = meta or {}
    if data and data["comments"] then
        if data["count"] == 0 then
            if DANMAKU.sources[url] == nil then
                DANMAKU.sources[url] = {from = "api_server"}
            end
            source_status.mark_empty(url, "该集弹幕内容为空", "弹幕服务器")
            msg.info("该集弹幕内容为空，结束加载")
            if not from_menu then
                mp.commandv("script-message", "auto_load_fallback")
            end
            return
        end
        save_danmaku_data(data["comments"], url, "api_server")
        if duration_info.valid(meta.duration_seconds) then
            duration_info.capture(url)(meta.duration_seconds)
        end
        -- 标题随数据落源条目（只补不擦）
        if DANMAKU.sources[url] ~= nil then
            if meta.anime ~= nil and DANMAKU.sources[url].anime_title == nil then
                DANMAKU.sources[url].anime_title = meta.anime
            end
            if meta.episode ~= nil and DANMAKU.sources[url].episode_title == nil then
                DANMAKU.sources[url].episode_title = meta.episode
            end
        end
        load_danmaku(from_menu, nil, true)
    else
        source_status.mark_failed(url, "无数据", "弹幕服务器")
        msg.info("无数据")
        if not from_menu then
            mp.commandv("script-message", "auto_load_fallback")
        end
    end
end

-- 匹配弹幕库 comment, 仅匹配dandan本身弹幕库
-- 通过danmaku api（url）+id获取弹幕
-- 优先读磁盘缓存（TTL 内不发网络包）；网络失败回退过期缓存（断网可看）；成功且非空写缓存
-- meta: 标题快照，透传 handle_fetched_danmaku 落源条目
function fetch_danmaku(episodeId, from_menu, api_server, meta)
    local url = api_server .. "/api/v2/comment/" .. episodeId .. "?withRelated=true&chConvert=0"
    local args = make_danmaku_request_args("GET", url)

    if args == nil then
        return
    end

    -- 汇总登记：多源续载会话中该源显示为等待行；无会话（手动路径）为 no-op
    source_status.ensure(url, "ddp", meta)

    local key = "ep:" .. episodeId

    -- 1) TTL 内命中缓存：不发网络，走与网络完全相同的下游路径（sources key 仍为 comment URL）
    local hit = dcache.get(key)
    if hit then
        local data = utils.parse_json(hit.payload)
        if data and type(data.comments) == "table" and #data.comments > 0 then
            source_status.note_cache(url, "cache")
            msg.verbose("弹幕缓存命中：" .. key)
            handle_fetched_danmaku(data, url, from_menu, meta)
            return
        end
        dcache.remove(key)
    end

    -- 未命中走网络：先刷汇总等待行（无会话时保留原「弹幕加载中...」提示，缓存命中不闪此条）
    if not source_status.refresh() then
        show_message("弹幕加载中...", 30)
    end
    msg.verbose("尝试获取弹幕：" .. url)

    -- 2) 网络失败 → 过期缓存兜底（断网可看）；兜底也不可得时失败入库（统计台账留痕）
    local function on_error(err)
        local stale = dcache.get_stale(key)
        if stale then
            local data = utils.parse_json(stale.payload)
            if data and type(data.comments) == "table" and #data.comments > 0 then
                source_status.note_cache(url, "stale")
                show_message("网络失败，已使用过期弹幕缓存", 3)
                handle_fetched_danmaku(data, url, from_menu, meta)
                return
            end
        end
        source_status.mark_failed(url, "网络失败：" .. tostring(err), "弹幕服务器")
    end

    -- 3) 网络成功：非空结果写缓存后走原路径（count==0 不缓存；载荷为归一化后的 comments）
    fetch_danmaku_data(args, function(data)
        if data and data["comments"] and (data["count"] or 0) > 0 then
            dcache.put(key, utils.format_json({
                count = data["count"],
                comments = data["comments"],
            }), { type = "json", count = data["count"] })
        end
        handle_fetched_danmaku(data, url, from_menu, meta)
    end, on_error)
end

-- 从用户添加过的弹幕源添加弹幕
function addon_danmaku(dir, from_menu)
    if dir then
        local history_json = read_file(HISTORY_PATH)
        local history = utils.parse_json(history_json) or {}
        -- 文件夹有直连源记忆（旧单 extra 或新 extras 表）时跳过，续载由 dandanplay_flow 负责
        if history[dir] and (history[dir].extra ~= nil or history[dir].extras ~= nil) then
            return
        end
    end
    for url, source in pairs(DANMAKU.sources) do
        if source.from ~= "api_server" then
            add_danmaku_source(url, from_menu)
        end
    end
end

--通过输入源url获取弹幕库
--provider: 源提供方显示名（腾讯视频/maccms·某站/bilibili 等），仅用于菜单标注，不参与取数逻辑
--meta: {anime=, episode=, kind=} 标题快照（各 loader 在设完全局后的同一同步段传入，
--  避免读 DANMAKU.anime 全局被并行源覆盖；kind 供汇总把 "extra:"..kind 占位条目换键为真实 URL）
function add_danmaku_source(query, from_menu, provider, meta)
    meta = meta or {}
    if DANMAKU.sources[query] == nil then
        DANMAKU.sources[query] = {from = "user_custom", provider = provider}
    elseif provider ~= nil and DANMAKU.sources[query].provider == nil then
        -- 历史遗留源补标：只补不覆盖（重放/续载时不带 provider 也不丢已有标注）
        DANMAKU.sources[query].provider = provider
    end
    -- 标题捕获（只补不擦）：from_menu 路径随下方 add_source_to_history 同步落盘
    if meta.anime ~= nil and DANMAKU.sources[query].anime_title == nil then
        DANMAKU.sources[query].anime_title = meta.anime
    end
    if meta.episode ~= nil and DANMAKU.sources[query].episode_title == nil then
        DANMAKU.sources[query].episode_title = meta.episode
    end
    local known_duration = duration_info.valid(meta.duration_seconds)
    if known_duration then DANMAKU.sources[query].duration_seconds = known_duration end
    source_status.ensure(query, provider, meta)

    from_menu = from_menu or false
    if from_menu then
        add_source_to_history(query, DANMAKU.sources[query])
        -- 手动粘贴B站源时写入文件夹记忆（from_menu 防止 addon_danmaku 重放时误记录；
        -- 与取数走 extcomment 还是直连B站无关）
        if type(query) == "string" and query:find("bilibili%.com") then
            maybe_record_bilibili_series(query)
        end
    end

    if is_protocol(query) then
        add_danmaku_source_online(query, from_menu)
    else
        add_danmaku_source_local(query, from_menu)
    end
end

-- extcomment 结果的缓存键：URL 哈希（URL 直作键经缓存文件名折叠易碰撞）
function extcomment_cache_key(query)
    return "ext:" .. Sha256(tostring(query))
end

-- extcomment 并发取数（在线加载与下一集预取共用）：过滤指向 dandanplay.net 的服务器后
-- 并发请求，首个有效载荷即取消其余并回调 callback(data, nil)；全部失败或无可用服务器回调
-- callback(nil, offline)——offline=true 表示没有任何服务器给出响应（断网/服务器列表为空），
-- 在线路径据此回退过期缓存；有响应但无有效数据时 offline=false（照常走兜底链）。
-- 无 OSD、无 sources/缓存写入副作用（写缓存由调用方决定——在线路径写、
-- 预取路径由预取模块写，键一致）
function fetch_extcomment(query, callback)
    local servers = get_api_server_list(options.api_server)

    -- 过滤掉指向 dandanplay.net 的服务器
    local filtered = {}
    for _, s in ipairs(servers) do
        if type(s) == "string" and not s:lower():find("dandanplay%.net") then
            table.insert(filtered, s)
        end
    end
    if #filtered == 0 then
        callback(nil, true)
        return
    end

    local matched = false
    local any_response = false   -- 任一服务器返回过响应（区分「断网」与「服务器无数据」）
    local cancel_fn = nil

    local function build_args(server)
        local url = server .. "/api/v2/extcomment?url=" .. url_encode(query)
        return make_danmaku_request_args("GET", url, nil, nil, 70)
    end

    local function per_response(server, err, out)
        if matched then return end
        if err then
            msg.debug(("extcomment failed for %s: %s"):format(server, tostring(err)))
            return
        end
        any_response = true
        local data = utils.parse_json(out)
        data = normalize_danmaku_response(data)
        -- 按 comments 数组实际条数判定有效性（count<=1 会把只有一条弹幕的合法源也静默丢弃）
        if not data or type(data["comments"]) ~= "table" or #data["comments"] < 1 then
            return
        end
        matched = true
        callback(data)
        -- 取消其他未完成请求
        if cancel_fn then pcall(cancel_fn) end
    end

    local function final_cb()
        if not matched then callback(nil, not any_response) end
    end

    cancel_fn = parallel_requests(filtered, build_args, per_response, final_cb,
        { concurrency = 3, per_request_timeout = 60 })
end

-- 下一集预取：拉取指定 episodeId 的弹幕并写入 ep: 磁盘缓存（无 sources/OSD/渲染副作用，
-- 与 fetch_danmaku 同 URL 同键，换集时正式加载路径直接命中）。TTL 内已命中则跳过网络。
-- api_server 缺省沿用会话服务器或列表首位；callback(done: boolean)
function prefetch_dandanplay_episode(episodeId, api_server, callback)
    callback = callback or function() end
    local server = api_server or DANMAKU.api_server
    if not server then
        local servers = get_api_server_list(options.api_server)
        if servers and #servers > 0 then server = servers[1] end
    end
    if not server then callback(false) return end

    local key = "ep:" .. episodeId
    if dcache.get(key) then callback(true) return end

    local url = server .. "/api/v2/comment/" .. episodeId .. "?withRelated=true&chConvert=0"
    local args = make_danmaku_request_args("GET", url)
    if not args then callback(false) return end

    call_cmd_async(args, function(err, out)
        if err then callback(false) return end
        local data = utils.parse_json(out)
        if data then data = normalize_danmaku_response(data) end
        -- 与正式路径同口径：count==0 / 空弹幕不缓存
        if data and type(data.comments) == "table" and (data.count or #data.comments) > 0 then
            local n = data.count or #data.comments
            dcache.put(key, utils.format_json({ count = n, comments = data.comments }),
                { type = "json", count = n })
            callback(true)
        else
            callback(false)
        end
    end)
end

function add_danmaku_source_local(query, from_menu)
    local path = normalize(query)
    if not file_exists(path) then
        msg.warn("无效的文件路径")
        return
    end
    if not (string.match(path, "%.xml$") or string.match(path, "%.json$")) then
        msg.warn("仅支持弹幕文件")
        return
    end

    -- 本地文件标题：文件名去扩展名（同步完成，登记即终态由完成检测接管）
    local basename = path:match("([^/\\]+)$") or query
    basename = basename:gsub("%.[^./\\]+$", "")
    if DANMAKU.sources[query] ~= nil then
        DANMAKU.sources[query]["from"] = "user_local"
        if DANMAKU.sources[query].provider == nil then
            DANMAKU.sources[query].provider = "本地文件"
        end
        if DANMAKU.sources[query].anime_title == nil then
            DANMAKU.sources[query].anime_title = basename
        end
        DANMAKU.sources[query]["data"] = parse_danmaku_file(path)
    else
        DANMAKU.sources[query] = {from = "user_local", provider = "本地文件",
            anime_title = basename, data = parse_danmaku_file(path)}
    end
    source_status.ensure(query, "本地文件", {anime = basename})

    set_danmaku_button()
    load_danmaku(from_menu)
end

--通过输入源url获取弹幕库
--优先读 extcomment 磁盘缓存（TTL 内不发网络包，键为 URL 哈希——下一集预取写入同一键）；
--未命中走 fetch_extcomment 并发取数，成功且非空写缓存；断网（全服务器无响应）回退过期缓存
function add_danmaku_source_online(query, from_menu)
    set_danmaku_button()

    local key = extcomment_cache_key(query)
    local hit = dcache.get(key)
    if hit then
        local data = utils.parse_json(hit.payload)
        if data and type(data.comments) == "table" and #data.comments > 0 then
            source_status.note_cache(query, "cache")
            msg.verbose("弹幕缓存命中：" .. key)
            save_danmaku_data(data.comments, query, "user_custom")
            load_danmaku(from_menu, nil, true)
            return
        end
        dcache.remove(key)
    end

    if not source_status.refresh() then
        show_message("弹幕加载中...", 30)
    end
    msg.verbose("尝试获取弹幕：" .. query)

    -- 自有直连域名（本地 sites/ 加载器独占，弹弹play extcomment 不支持）：
    -- 跳过 extcomment 直接走域名直连，避免整轮无效等待（extcomment 单请求超时高达 60s）
    if type(query) == "string" and (query:find("animeko%.org") or query:find("mddcloud%.com%.cn")
        or query:find("acfun%.cn") or query:find("ezdmw%.org") or query:find("ezdmw%.com")
        or query:find("girigirilove%.com") or query:find("girigirilove%.icu")
        or query:find("yfsp%.tv") or query:find("iyf%.tv") or query:find("tripdata%.app")
        or query:find("cycani%.org") or query:find("lanerc%.life")) then
        get_danmaku_fallback(query)
        return
    end

    fetch_extcomment(query, function(data, offline)
        if data == nil then
            -- 断网（所有服务器都未响应）→ 过期缓存兜底（断网可看）；
            -- 有响应但无数据不消费过期缓存，照常走站直连/兜底链
            if offline then
                local stale = dcache.get_stale(key)
                if stale then
                    local sdata = utils.parse_json(stale.payload)
                    if sdata and type(sdata.comments) == "table" and #sdata.comments > 0 then
                        source_status.note_cache(query, "stale")
                        show_message("网络失败，已使用过期弹幕缓存", 3)
                        save_danmaku_data(sdata.comments, query, "user_custom")
                        load_danmaku(from_menu, nil, true)
                        return
                    end
                end
            end
            -- 所有服务器都未返回有效弹幕，回退到备用服务器
            msg.info("所有服务器均无有效弹幕，尝试备用服务器")
            get_danmaku_fallback(query)
            return
        end
        local n = data["count"] or #data["comments"]
        save_danmaku_data(data["comments"], query, "user_custom")
        dcache.put(key, utils.format_json({
            count = n,
            comments = data["comments"],
        }), { type = "json", count = n })
        load_danmaku(from_menu, nil, true)
    end)
end

-- 将弹幕转换为 Lua table
function save_danmaku_to_list(comments)
    local danmaku_list = {}

    for _, comment in ipairs(comments) do
        local p = comment["p"]
        local shift = comment["shift"]
        if p then
            local fields = split(p, ",")
            if shift ~= nil then
                fields[1] = tonumber(fields[1]) + tonumber(shift)
            end
            local time = tonumber(fields[1])
            local type = tonumber(fields[2])
            local color = tonumber(fields[3]) or 0xFFFFFF
            local size = 25
            local m_value = comment["m"]
                            :gsub("[%z\1-\31]", "")
                            :gsub("\\", "")
                            :gsub("\"", "")
            table.insert(danmaku_list, {
                time = time,
                type = type,
                size = size,
                color = color,
                text = m_value
            })
        end
    end

    return danmaku_list
end

-- 通过文件前 16M 的 hash 值进行弹幕匹配
function get_danmaku_with_hash(file_name, file_path)
    if type(MD5) ~= "table" or not MD5.sum then
        msg.warn("MD5 模块不支持 Lua 5.1，回退到文件名匹配")
        match_anime()
        return
    end
    if is_protocol(file_path) then
        set_danmaku_button()
        local temp_file = "temp-" .. PID .. ".mp4"
        local arg = {
            "curl",
            "--range",
            "0-16777215",
            "--user-agent",
            options.user_agent,
            "--output",
            utils.join_path(DANMAKU_PATH, temp_file),
            "-L",
            file_path,
        }

        if options.proxy ~= "" then
            table.insert(arg, '-x')
            table.insert(arg, options.proxy)
        end

        append_curl_timeout(arg)

        call_cmd_async(arg, function(error)
            file_path = utils.join_path(DANMAKU_PATH, temp_file)

            match_file(file_path, file_name, function(error)
                if error then
                    msg.error(error)
                    msg.info("尝试通过解析文件名获取弹幕")
                    match_anime()
                end
            end)
        end)
    else
        local dir = get_parent_directory(file_path)
        local excluded_path = utils.parse_json(options.excluded_path)
        if PLATFORM == "windows" then
            for i, path in pairs(excluded_path) do
                excluded_path[i] = path:gsub("/", "\\")
            end
        end
        if contains_any(excluded_path, dir) then
            match_anime()
            return
        end
        match_file(file_path, file_name, function(error)
            if error then
                msg.error(error)
                msg.info("尝试通过解析文件名获取弹幕")
                match_anime()
            end
        end)
    end
end

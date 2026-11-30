-- animeko 搜索取数流程单元测试：主站与镜像并发竞速——首个合法响应（JSON 且含 data 数组）胜出，
-- 其余请求立即取消；全部失败才报「请求失败」；返回的取消函数中止全部在途请求且之后不再回调
-- 运行：mpv.com --idle=once --no-config --script=<本文件路径>
-- 退出码非 0 或输出含 FAIL 即失败

local script_path = debug.getinfo(1, "S").source:sub(2)
local script_dir = script_path:match("^(.*)[/\\]") or "."
local root = script_dir:match("^(.*)[/\\]") or "."
package.path = root .. "/?.lua;" .. package.path

local utils = require("mp.utils")
local aparse = require("modules/animeko_parse")

-- 隔离环境：不拼接 curl 超时参数、不触网；异步请求由假执行器接管，响应顺序由测试控制
options = { proxy = "", cookie_file = "" }
append_curl_timeout = function(args) return args end

local requests = {}
local function reset()
    requests = {}
end
call_cmd_async_with_timeout = function(args, timeout, cb)
    local req = { args = args, timeout = timeout, cb = cb, cancelled = false }
    requests[#requests + 1] = req
    return function()
        req.cancelled = true
        -- 同 mp.abort_async_command：在途请求被取消后会收到一次错误回调
        if not req.done then
            req.done = true
            req.cb("Calling failed. Exit code: unknown Error: aborted", {})
        end
    end
end

require("apis/animeko_search") -- fetch_animeko_search（全局）；加载仅注册消息

local failures = 0
local function check(name, cond, detail)
    if cond then
        print("PASS " .. name)
    else
        failures = failures + 1
        print("FAIL " .. name .. (detail and ("  [" .. tostring(detail) .. "]") or ""))
    end
end

local MAIN, MIRROR = "api.bgm.tv", "api.bangumi.vip"
local function host_of(req)
    local url = req.args[#req.args]
    return type(url) == "string" and url:match("^https?://([^/]+)") or "?"
end
local function find(host)
    for _, r in ipairs(requests) do
        if host_of(r) == host then return r end
    end
end
local function respond(req, out)
    if not req then return end
    req.done = true
    req.cb(nil, out)
end
local function fail(req, err)
    if not req then return end
    req.done = true
    req.cb(err or "Calling failed. Exit code: 28 Error: ", {})
end
local function arg_after(args, flag)
    for i, a in ipairs(args) do
        if a == flag then return args[i + 1] end
    end
end
local function body_of(req)
    return utils.parse_json(arg_after(req.args, "-d") or "")
end

local function search(query, timeout)
    local s = { calls = 0, items = nil, err = nil }
    s.cancel = fetch_animeko_search(query or "葬送的芙莉莲", function(items, err)
        s.calls = s.calls + 1
        s.items, s.err = items, err
    end, timeout)
    return s
end
local function valid_body(id, name)
    return utils.format_json({ total = 1, data = { { id = id, name = name, date = "2023-09-29" } } })
end

do -- 并发发出：两主机同时请求、请求形状正确、尚无回调
    reset()
    local s = search("葬送的芙莉莲", 9)
    local main, mirror = find(MAIN), find(MIRROR)
    check("两主机同时发出", #requests == 2, ("got %d"):format(#requests))
    check("主站请求存在", main ~= nil)
    check("镜像请求存在", mirror ~= nil)
    if main and mirror then
        check("主站 URL", main.args[#main.args] == "https://api.bgm.tv/v0/search/subjects?limit=20&offset=0")
        check("镜像 URL", mirror.args[#mirror.args] == "https://api.bangumi.vip/v0/search/subjects?limit=20&offset=0")
        check("超时透传", main.timeout == 9 and mirror.timeout == 9)
        check("POST 方法", arg_after(main.args, "-X") == "POST")
        check("JSON 头", arg_after(main.args, "-H") == "Content-Type: application/json")
        local body = body_of(main)
        check("请求体 keyword/filter", type(body) == "table" and body.keyword == "葬送的芙莉莲"
            and type(body.filter) == "table" and body.filter.type[1] == 2)
        check("自识别 UA", arg_after(main.args, "--user-agent") == 'uosc-danmaku/1.0 (https://github.com/Scholarpei/uosc_danmaku)')
    end
    check("返回取消函数", type(s.cancel) == "function")
    check("响应前不回调", s.calls == 0)
end

do -- 首个合法响应胜出：输家立即取消，其晚到回调被忽略，回调仅一次
    reset()
    local s = search()
    local main, mirror = find(MAIN), find(MIRROR)
    respond(mirror, valid_body(200, "镜像结果"))
    check("镜像先到胜出", s.calls == 1 and s.err == nil and s.items and #s.items == 1
        and s.items[1].title == "镜像结果" and s.items[1].value[4] == "200")
    check("输家主站被取消", main and main.cancelled == true)
    respond(main, valid_body(1, "主站晚到"))
    fail(mirror, "timeout")
    check("回调仅一次", s.calls == 1)
end

do -- 主站失败（502）时镜像胜出：故障场景不再被主站拖住
    reset()
    local s = search()
    local main, mirror = find(MAIN), find(MIRROR)
    fail(main, "Calling failed. Exit code: 0 Error: ")
    check("主站失败不回调", s.calls == 0)
    check("镜像仍在途", mirror and mirror.cancelled == false)
    respond(mirror, valid_body(200, "镜像结果"))
    check("镜像胜出", s.calls == 1 and s.err == nil and s.items and s.items[1].title == "镜像结果")
end

do -- 非法响应不得胜出：镜像站 HTTP 200 包裹的 HTML 错误页不是搜索结果
    reset()
    local s = search()
    local main, mirror = find(MAIN), find(MIRROR)
    respond(mirror, "<html><head><title>502 Bad Gateway · mirrox</title></head></html>")
    check("HTML 响应不视为成功", s.calls == 0)
    check("主站继续等待", main and main.cancelled == false)
    respond(main, valid_body(400602, "葬送的芙莉莲"))
    check("主站合法 JSON 胜出", s.calls == 1 and s.err == nil and s.items and #s.items == 1
        and s.items[1].title == "葬送的芙莉莲")
end

do -- JSON 错误对象不得胜出；合法空结果（data=[]）是有效响应
    reset()
    local s = search()
    local main, mirror = find(MAIN), find(MIRROR)
    respond(main, '{"code":400,"error":"Bad Request","message":"keyword is required"}')
    check("JSON 错误对象不视为成功", s.calls == 0)
    respond(mirror, '{"total":0,"limit":20,"offset":0,"data":[]}')
    check("合法空结果胜出", s.calls == 1 and s.err == nil and type(s.items) == "table" and #s.items == 0)
end

do -- 全部失败：仅最后一个失败后回调一次「请求失败」
    reset()
    local s = search()
    local main, mirror = find(MAIN), find(MIRROR)
    fail(main)
    check("仅一失败不回调", s.calls == 0)
    fail(mirror, "timeout")
    check("全部失败报请求失败", s.calls == 1 and s.err == "请求失败" and s.items == nil)
end

do -- 外部取消：在途请求全部中止，之后任何晚到响应都不再回调；重复取消无害
    reset()
    local s = search()
    local main, mirror = find(MAIN), find(MIRROR)
    s.cancel()
    check("取消中止全部请求", main and mirror and main.cancelled and mirror.cancelled)
    check("取消本身不回调", s.calls == 0)
    respond(main, valid_body(1, "晚到"))
    fail(mirror, "timeout")
    check("取消后晚到响应被忽略", s.calls == 0)
    s.cancel()
    check("重复取消无害", s.calls == 0)
end

do -- 无超时参数：透传 nil（仅由 curl --max-time 兜底）
    reset()
    search("葬送的芙莉莲", nil)
    local main = find(MAIN)
    check("timeout 透传 nil", main and main.timeout == nil)
end

if failures > 0 then
    print(("FAILED %d checks"):format(failures))
    os.exit(1)
end
print("ALL PASS")
os.exit(0)

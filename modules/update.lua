local msg = require("mp.msg")
local utils = require("mp.utils")
local repo = "Scholarpei/mpv-danmaku"
local page = "https://github.com/" .. repo .. "/releases/latest"

local function version_number(tag)
    local a, b, c = tostring(tag):match("^v?(%d+)%.(%d+)%.(%d+)$")
    if a then return {tonumber(a), tonumber(b), tonumber(c)} end
end

-- 只检查版本，保留本地规则、Git 工作区和用户配置。
function check_for_update()
    mp.command_native_async({
        name = "subprocess",
        args = append_curl_timeout({"curl", "-fsSL",
            "https://api.github.com/repos/" .. repo .. "/releases/latest"}, 15),
        capture_stdout = true, capture_stderr = true, playback_only = false,
    }, function(ok, result)
        local data = ok and result and result.status == 0 and utils.parse_json(result.stdout or "")
        local latest = type(data) == "table" and version_number(data.tag_name)
        local current = version_number(VERSION)
        if not latest or not current then
            msg.warn("检查更新失败 " .. page)
            show_message("检查更新失败，请查看 " .. page, 6)
            return
        end
        for i = 1, 3 do
            if latest[i] > current[i] then
                msg.info("发现新版本 " .. data.tag_name .. " " .. page)
                show_message("发现新版本 " .. data.tag_name .. "，请手动更新 " .. page, 8)
                return
            elseif latest[i] < current[i] then break end
        end
        msg.info("已是最新版本 " .. VERSION)
        show_message("已是最新版本 " .. VERSION, 3)
    end)
end

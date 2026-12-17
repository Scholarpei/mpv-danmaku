-- mpv --no-config --idle=once --script=tests/native_menu_test.lua
local path = debug.getinfo(1, "S").source:sub(2)
package.path = (path:match("^(.*)[/\\]tests[/\\]") or ".") .. "/?.lua;" .. package.path
local utils = require("mp.utils")
require("modules/options")
require("modules/utils")
require("modules/menu")
local menu, command
input = {select = function(opts) menu = opts end, terminate = function() end}
input_loaded = true
local original = mp.commandv
mp.commandv = function(...) command = {...} end
local ok, err = pcall(function()
    latest_menu_anime = "[]"
    open_menu_select({
        {title = "── B站 ──", bold = true, selectable = false},
        {title = "番剧", value = {"script-message-to", "test", "select"}},
    })
    assert(#menu.items == 1 and menu.items[1] == "[B站] 番剧")
    menu.submit(1)
    assert(command[3] == "select")
    open_menu_select({{title = "返回", value = {"script-message-to", "uosc", "open-menu", latest_menu_anime}}})
    menu.submit(1)
    assert(command[2] == mp.get_script_name() and command[3] == "open-latest-menu-anime")
    open_filter_menu_get()
    menu.submit(1)
    local event = utils.parse_json(command[4])
    assert(command[3] == "setup-danmaku-filter" and event.type == "activate" and event.value)
end)
mp.commandv = original
if ok then print("ALL PASS") else print("FAIL", err) end
mp.add_timeout(0.1, function() mp.commandv("quit", ok and "0" or "1") end)

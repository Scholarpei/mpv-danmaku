-- 爱壹帆站点域名为 iyf.tv（yfsp.tv 仅作既有源标识继续识别）：直连分派、链接解析、
-- 时长查询两域名均识别；网页签名配置与播放信息请求只发往 iyf.tv；
-- 网页端对同一分集使用不同 episodeKey 时以链接携带的 videoId 核对身份
-- 运行：mpv.com --idle=once --no-config --script=tests/aiyifan_domain_test.lua
local ROOT='D:/software/mpv-lazy/portable_config/scripts/uosc_danmaku'
package.path=ROOT..'/?.lua;'..package.path
local utils=require('mp.utils')
local PLATFORM=mp.get_property_native('platform')
local TMP=ROOT..'/tests/ayf_domain_tmp_cache'
local failures=0
local function check(name,ok) print((ok and 'PASS ' or 'FAIL ')..name);if not ok then failures=failures+1 end end
show_message=function() end
load_danmaku=function() end
source_status=require('modules/source_status')
DANMAKU={sources={}}
require('modules/options');require('modules/utils');require('modules/parse');require('apis/dandanplay')
require('sites/aiyifan')
local dc=require('modules/danmaku_cache')
dc.setup({enabled=true,dir=TMP,ttl_seconds=3600,max_bytes=0,platform=PLATFORM,
    run_sync=function(cmd) return mp.command_native(cmd) end,log=function() end})
dc.clear()
dc.put('ayf:aIEHicrw641:912438','{"ret":200,"data":{"list":[{"second":1.5,"position":0,"color":"#ffffff","contxt":"hi","good":0}]}}',{type='json',count=1})

-- ---------- 直连分派（apis/dandanplay.lua get_danmaku_fallback）----------
local real_loader=load_danmaku_for_aiyifan
local dispatched
load_danmaku_for_aiyifan=function(q) dispatched=q end
local IYF='https://www.iyf.tv/play/aIEHicrw641?id=OUOLuGAsKu5&videoId=912438&videoType=1'
local YSPF='https://www.yfsp.tv/play/aIEHicrw641?id=OUOLuGAsKu5&videoId=912438&videoType=1'
get_danmaku_fallback(IYF)
check('iyf.tv pasted link dispatched to the direct loader',dispatched==IYF)
dispatched=nil
get_danmaku_fallback(YSPF)
check('yfsp.tv identifier still dispatched',dispatched==YSPF)
load_danmaku_for_aiyifan=real_loader

-- ---------- 链接解析（sites/aiyifan.lua extract_ids）：两域名同缓存键 ----------
local saved
save_danmaku_json=function(url,json) saved=url;DANMAKU.sources[url]=DANMAKU.sources[url] or {} end
local ok_iyf
load_danmaku_for_aiyifan(IYF,function(success) ok_iyf=success end)
check('iyf.tv link resolves mediaKey/videoId and hits the shared cache',ok_iyf==true and saved==IYF and DANMAKU.sources[IYF]~=nil)
saved=nil
local ok_yspf
load_danmaku_for_aiyifan(YSPF,function(success) ok_yspf=success end)
check('yfsp.tv link resolves to the same cache entry',ok_yspf==true and saved==YSPF)
check('provider label inferred from both domains',provider_label_from_url(IYF)=='爱壹帆' and provider_label_from_url(YSPF)=='爱壹帆')

-- ---------- 网络层失败原因不再伪报为签名配置问题（置于成功查询之前：签名配置有 30 分钟内存缓存）----------
local info
call_cmd_async_with_timeout=function(_,_,cb) cb('Calling failed. Exit code: 6 Error: ',nil);return function() end end
require('modules/aiyifan_web').query({media_key='axfCxjUSQN0',episode_key='0fOuqMdMh1E',video_id='280479'},function(n,i) info=i end)
check('unreachable site reported as domain failure, not signing failure',info and info.reason:find('域名',1,true)~=nil and not info.reason:find('签名',1,true))
call_cmd_async_with_timeout=function(_,_,cb) cb(nil,'<html>moved</html>');return function() end end
require('modules/aiyifan_web').query({media_key='axfCxjUSQN0',episode_key='0fOuqMdMh1E',video_id='280479'},function(n,i) info=i end)
check('page without signing config still reports config failure',info and info.reason:find('签名',1,true)~=nil)

-- ---------- 时长查询：请求只发往 iyf.tv；分集别名以 videoId 核对 ----------
local d=require('modules/source_duration')
local requests={}
local HTML='<script>window.apiCache={"site-config":[{"pConfig":{"publicKey":"public","privateKey":["secret"]}}]};</script>'
local PLAY='{"ret":200,"data":{"code":0,"info":[{"key":"axfCxjUSQN0","mediaKey":"ioE5gcLVwpD","uniqueKey":"6735_280479","customData":{"t":1421},"needLogin":0}]}}'
local APP_CONFIG='{"ret":200,"data":{"list":{"pConfig":{"publicKey":"app-pub","privateKey":["app-secret"]}}}}'
local details_body='{"ret":200,"data":{"detailInfo":{"uniqueID":280479,"videoType":1}}}'
call_cmd_async_with_timeout=function(args,_,cb)
    local url=args[#args];requests[#requests+1]=url
    local body=PLAY
    if url:find('/play/',1,true) then body=HTML
    elseif url:find('/api/home/config',1,true) then body=APP_CONFIG
    elseif url:find('/api/Video/VideoDetails',1,true) then body=details_body end
    if body then cb(nil,body) else cb('offline',nil) end
    return function() end
end
local function asked(req,needle) for _,u in ipairs(req) do if u:find(needle,1,true) then return true end end return false end
-- 每次 lookup 用不同 URL（时长结果按 URL 落盘缓存，同 URL 复查不再发请求）
local seq=0
local function lookup(url)
    seq=seq+1;url=url..'&case='..seq
    requests={};DANMAKU.sources={[url]={}}
    d.query({{key=url,provider='爱壹帆'}},DANMAKU.sources)
    return DANMAKU.sources[url].duration_seconds,requests
end
local n,req
n,req=lookup('https://www.iyf.tv/play/axfCxjUSQN0?id=0fOuqMdMh1E&videoId=280479&videoType=1')
check('iyf.tv link duration from the live site',n==1421)
n,req=lookup('https://www.yfsp.tv/play/axfCxjUSQN0?id=0fOuqMdMh1E&videoId=280479&videoType=1')
check('yfsp.tv identifier duration from the live site',n==1421)
check('play request targets the live site',req and req[#req]:find('https://m10.iyf.tv/v3/video/play?',1,true)==1)
check('web episode alias confirmed by unique video ID',n==1421)
PLAY=PLAY:gsub('6735_280479','6735_999999')
check('different unique video ID rejected',lookup('https://www.yfsp.tv/play/axfCxjUSQN0?id=0fOuqMdMh1E&videoId=280479&videoType=1')==nil)
PLAY=PLAY:gsub('6735_999999','6735_280479')
details_body=nil
check('alias without a resolvable uniqueID rejected',lookup('https://www.yfsp.tv/play/axfCxjUSQN0?id=0fOuqMdMh1E&videoType=1')==nil)
details_body='{"ret":200,"data":{"detailInfo":{"uniqueID":280479,"videoType":1}}}'
n,req=lookup('https://www.iyf.tv/play/axfCxjUSQN0?id=0fOuqMdMh1E&videoType=1')
check('native link fills uniqueID via details before the identity check',n==1421 and asked(req,'/api/Video/VideoDetails?')
    and req[#req]:find('https://m10.iyf.tv/v3/video/play?',1,true)==1)
local reason=d.info('https://www.iyf.tv/play/axfCxjUSQN0?id=x&videoId=1').reason
check('iyf.tv reason text names the web duration path',reason=='尚未取得对应网页播放时长')

dc.clear()
mp.command_native({name='subprocess',playback_only=false,
    args=PLATFORM=='windows' and {'cmd','/c','rmdir',(TMP:gsub('/','\\'))} or {'rmdir',TMP}})
if failures>0 then print(failures..' FAILURES');os.exit(1) end
print('ALL PASS');os.exit(0)

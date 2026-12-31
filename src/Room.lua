-- Net Mod Loader owns StagingRoom. This child never changes its timer or callbacks.
local link=PopupPriority["__Civ5ModLoader_12b7b28e_4384_4337_bdca_855387c8b75e_attach"]
if not link or link.kind~="Lobby" then return end
local entry=link.entry
include("IconSupport")
local ru=(Locale.GetCurrentLanguage().Type or ""):lower():sub(1,2)=="ru"
local function tr(r,e) if ru then return r else return e end end
local function yes(v) return v==true or v==1 end
local function log(s) print("BanNations "..s) end
local function available()
    return entry.enabled and entry.state=="ready" and Matchmaking.IsHost() and PreGame.IsInternetGame()
        and not PreGame.IsHotSeatGame() and not PreGame.GameStarted() and PreGame.GetLoadFileName()==""
        and not (PreGame.GetLoadWBScenario and yes(PreGame.GetLoadWBScenario()))
end

local catalog,byID,pool,banned,force,store
local banList,retryRead,pendingSync,readyStep
-- Steam returns the local account as a decimal string. Lua numbers lose precision here.
local AUTHOR_ID = "76561198157546799"
local function isAuthor()
    if not Steam or type(Steam.GetMySteamID)~="function" then return false end
    local ok,me=pcall(Steam.GetMySteamID)
    return ok and type(me)=="table" and me.ID==AUTHOR_ID
end
local showBanInfo
local function chatPreference()
    if showBanInfo==nil then
        if not store then return true end
        local ok,value=pcall(store.GetValue,"ShowBanInfo")
        showBanInfo=not ok or tostring(value)~="0"
    end
    return showBanInfo
end
local function messagesEnabled()
    return not isAuthor() or chatPreference()
end
local active,busy,elapsed,clock=false,false,0,0
local failed,supported,launching=nil,false,false
local notices,nextSync={},0
local syncInterval=1
local continuationGap=0.5
local chatGap,repeatGap,windowLimit,windowSeconds=5,30,5,60
-- Reserve both tags in every UTF-8 payload, including continuations.
local chatColor,chatEnd="[COLOR:158:173:184:255]","[ENDCOLOR]"
local chatBytes=255-#chatColor-#chatEnd
local prefix="Ban Nations • "
local function colored(line)
    return chatColor..line..chatEnd
end
local closePanel,refreshBadge,redraw
local function checkDraw()
    local api=entry.module
    if not (link.launchScope and api and api.Supported and api.BeginDraw and api.EndDraw) then return false end
    local ok,result=pcall(api.Supported)
    return ok and result==1
end
local function retryDraw()
    if not supported and checkDraw() then
        supported=true
        refreshBadge()
    end
end
local function changed()
    failed=nil
    local keys={}
    pool={}
    for _,c in ipairs(catalog) do
        if banned[c.key] then keys[#keys+1]=c.key else pool[#pool+1]=c end
    end
    banList=table.concat(keys,"|")
    refreshBadge()
end
local function readRules()
    -- Do not publish half a profile if reading Force fails after Bans.
    local db=Modding.OpenUserData("Civ5NationRules",1)
    local rules={}
    for key in string.gmatch(db.GetValue("Bans") or "","[^|]+") do rules[key]=true end
    local random=tostring(db.GetValue("Force"))=="1"
    store,banned,force,retryRead=db,rules,random,nil
end
local function tryRead()
    if pcall(readRules) then return true end
    if not retryRead then log("rules unavailable, retrying") end
    retryRead=clock+2
    banned,force={},false
    return false
end
local function recoverRules()
    if retryRead and tryRead() then
        changed()
        redraw()
    end
end
local function loadRules()
    local items,index={},{}
    for r in DB.Query([[SELECT c.ID AS CivID, c.Type AS CivKey, c.ShortDescription AS ShortName,
      c.PortraitIndex AS IconIndex, c.IconAtlas AS IconAtlas, c.AIPlayable AS AIPlayable,
      l.PortraitIndex AS LeaderIndex, l.IconAtlas AS LeaderAtlas
      FROM Civilizations c JOIN Civilization_Leaders cl ON c.Type=cl.CivilizationType
      JOIN Leaders l ON l.Type=cl.LeaderheadType WHERE c.Playable=1 ORDER BY c.ID,l.ID]]) do
        if not index[r.CivID] then
            local c={id=r.CivID,key=r.CivKey,name=Locale.Lookup(r.ShortName),ai=yes(r.AIPlayable),
                     icon=r.IconIndex,atlas=r.IconAtlas,portrait=r.LeaderIndex,leaders=r.LeaderAtlas}
            index[c.id]=c
            items[#items+1]=c
        end
    end
    assert(#items>0,"empty civilization list")
    table.sort(items,function(a,b)
        local d=Locale.Compare(a.name,b.name)
        if d==0 then return a.key<b.key end
        return d<0
    end)
    byID,catalog=index,items
    if not banned or retryRead then tryRead() end
    changed()
end
local function saveRules()
    -- An explicit edit wins for this session. Never overwrite an unread profile.
    retryRead=nil
    changed()
    if not store then return end
    local keys={}
    for key in pairs(banned) do keys[#keys+1]=key end
    table.sort(keys)
    local ok=pcall(function()
        store.SetValue("Bans",table.concat(keys,"|"))
        store.SetValue("Force",force and "1" or "0")
    end)
    if not ok then store=nil;log("could not save rules") end
end
local function token(pid,ai)
    if ai then return "ai" end
    if pid==Matchmaking.GetLocalID() then return "host" end
    if not Network.IsPlayerConnected(pid) then return nil end
    local info=Steam.GetPlayerSteamID(pid)
    if type(info)=="table" and info.ID and tostring(info.ID)~="0" then return tostring(info.ID) end
end
local function readRoom()
    local seats,incomplete={},false
    for i=0,GameDefines.MAX_MAJOR_CIVS-1 do
        local status=PreGame.GetSlotStatus(i)
        local ai=status==SlotStatus.SS_COMPUTER
        if ai or status==SlotStatus.SS_TAKEN then
            local who=token(i,ai)
            local civ=PreGame.GetCivilization(i)
            if not who or type(civ)~="number" or civ< -1 or not yes(PreGame.IsCivilizationKeyAvailable(i)) then
                incomplete=true
            else
                seats[#seats+1]={pid=i,who=who,civ=civ,ai=ai,status=status}
            end
        end
    end
    return seats,incomplete
end
local function same(s)
    return available() and PreGame.GetSlotStatus(s.pid)==s.status and token(s.pid,s.ai)==s.who
end
-- Mirror the map limit in MPGameOptions without loading its screen callbacks.
local previewFile,previewLimit
local function playerLimit()
    local size=PreGame.GetWorldSize()
    if not PreGame.IsRandomMapScript() then
        local file=PreGame.GetMapScript()
        if file and file:lower():match("%.civ5map$") then
            if previewFile~=file then
                local map=UI.GetMapPreview(file)
                if not map then return nil end
                previewLimit=map.PlayerCount==0 and GameInfo.Worlds[map.MapSize].DefaultPlayers or map.PlayerCount
                previewFile=file
            end
            return previewLimit
        end
    end
    return size<0 and 8 or GameInfo.Worlds[size].DefaultPlayers
end
-- StagingRoom checks readiness, opposing teams and assigned seats separately.
-- Include identities so a replacement in an already-ready slot gets a fresh delay.
local function readyRoster()
    local host=Matchmaking.GetLocalID()
    if not yes(PreGame.IsReady(host)) or not yes(Network.IsEveryoneConnected()) then return end
    local roster,assigned={},0
    local firstTeam,opponents,hasHost
    for pid=0,GameDefines.MAX_MAJOR_CIVS-1 do
        local status=PreGame.GetSlotStatus(pid)
        local ai=status==SlotStatus.SS_COMPUTER
        local human=status==SlotStatus.SS_TAKEN
        local observer=status==SlotStatus.SS_OBSERVER and (pid==host or yes(Network.IsPlayerConnected(pid)))
        if status==SlotStatus.SS_OPEN and PreGame.GetSlotClaim(pid)==SlotClaim.SLOTCLAIM_RESERVED then return end
        if human or ai or observer then
            if not ai and not yes(PreGame.IsReady(pid)) then return end
            local who=token(pid,ai)
            if not who then return end
            if pid==host and not ai then hasHost=true end
            local team=-1
            if not observer then
                team=PreGame.GetTeam(pid)
                if type(team)~="number" or team<0 then return end
                firstTeam=firstTeam or team
                if team~=firstTeam then opponents=true end
                if PreGame.GetSlotClaim(pid)==SlotClaim.SLOTCLAIM_ASSIGNED then assigned=assigned+1 end
            end
            roster[#roster+1]=pid..":"..who..":"..team
        end
    end
    if not hasHost or not opponents then return end
    local limit=playerLimit()
    if limit and assigned<=limit then return table.concat(roster,"|") end
end
-- Store only the last minute of send attempts. No pending chat or retry queue.
local function sendLine(key,line,part)
    if not messagesEnabled() or #line>chatBytes then return false end
    local gap=part=="continuation" and continuationGap or chatGap
    while notices[1] and clock-notices[1].at>=windowSeconds do table.remove(notices,1) end
    -- One summary and its optional continuation are reserved per countdown.
    -- Both still count against ordinary notices and respect the send gaps.
    if not part and #notices>=windowLimit then return end
    for _,sent in ipairs(notices) do
        local age=clock-sent.at
        if age<gap or (key and key==sent.key and age<repeatGap) then return end
    end
    notices[#notices+1]={at=clock,key=key}
    local ok,result=pcall(Network.SendChat,colored(line))
    return ok and result~=false
end
local function notify(key,text)
    return sendLine(key,prefix..text)
end
local function announceForce()
    -- A setting change is an event, distinct from a repeated pick reminder.
    notify(nil,force and tr("Хост включил обязательный случайный выбор наций.",
                            "The host enabled random-only civilization selection.")
        or tr("Хост отключил обязательный случайный выбор наций.",
              "The host disabled random-only civilization selection."))
end
local function plain(s)
    return (s:gsub("[%[%]%c]"," "):gsub("%s+"," "):match("^%s*(.-)%s*$"))
end
local function playerName(s)
    for _,p in ipairs(Matchmaking.GetPlayerList() or {}) do
        if p.playerID==s.pid and type(p.playerName)=="string" then
            local name=plain(p.playerName)
            if name~="" then return name end
        end
    end
    return "#"..(s.pid+1)
end
local function warnResets(seats,resets)
    local player,multiple
    for _,s in ipairs(seats) do
        if resets[s.pid] and not s.ai then
            if player then multiple=true;break end
            player=s
        end
    end
    if not player then return end
    if force then
        notify("random",tr("В лобби включен только случайный выбор наций.",
                           "Only random civilizations are allowed in this lobby."))
    elseif multiple then
        notify("group",tr("В лобби есть запрещённые нации. Для выбравших их игроков восстановлен случайный выбор.",
                          "Some civilizations are banned. Affected players have been reset to Random."))
    else
        local message=string.format(tr("Игрок %s выбрал запрещённую нацию — %s. Восстановлен случайный выбор.",
                                       "%s picked a banned civilization (%s). Selection reset to Random."),
                                    playerName(player),plain(byID[player.civ].name))
        -- Stay within the chat entry budget without cutting through UTF-8 or tags.
        if #prefix+#message>chatBytes then
            message=tr("Выбрана запрещённая нация. Восстановлен случайный выбор.",
                       "A banned civilization was selected. Selection reset to Random.")
        end
        notify("player:"..player.who,message)
    end
end
-- Batch only changed slots. Restore local writes if a slot was replaced or the game refused one.
local function commit(seats,values)
    local touched={}
    local ok=pcall(function()
        for _,s in ipairs(seats) do
            local id=values[s.pid]
            if id~=nil and id~=s.civ then
                if not same(s) or PreGame.GetCivilization(s.pid)~=s.civ then error("slot changed") end
                touched[#touched+1]=s
                PreGame.SetCivilization(s.pid,id)
                if PreGame.GetCivilization(s.pid)~=id then error("pick rejected") end
            end
        end
        for _,s in ipairs(seats) do
            if not same(s) or PreGame.GetCivilization(s.pid)~=(values[s.pid] or s.civ) then error("roster changed") end
        end
    end)
    if not ok then
        for _,s in ipairs(touched) do
            if same(s) and PreGame.GetCivilization(s.pid)==values[s.pid] then
                pcall(PreGame.SetCivilization,s.pid,s.civ)
            end
        end
        return false
    end
    return touched
end
-- Broadcast current state only. A retry never writes a slot a second time.
local function broadcast(touched)
    local sent,result=pcall(Network.BroadcastPlayerInfo)
    if sent and result~=false then
        pendingSync=nil
    else
        if not pendingSync then log("player info broadcast refused") end
        pendingSync={slots=touched,due=touched and clock+syncInterval}
    end
    refreshBadge()
    return not pendingSync
end
local function retryBroadcast()
    local task=pendingSync
    if not task or not task.due or clock<task.due then return end
    task.due=nil
    for _,s in ipairs(task.slots) do
        if not same(s) or PreGame.GetCivilization(s.pid)~=-1 then
            pendingSync=nil
            refreshBadge()
            return
        end
    end
    nextSync=clock+syncInterval
    broadcast(nil)
end
-- A lobby update may only return explicit picks to Random. Never choose a
-- civilization or broadcast the result of the draw from Lua.
local function hasRules()
    return force or #pool<#catalog
end
local function enforce()
    if clock<nextSync then return end
    if not hasRules() then retryBroadcast();return end
    local seats=readRoom()
    local resets={}
    for _,s in ipairs(seats) do
        local c=byID[s.civ]
        if s.civ>=0 and (force or (c and banned[c.key])) then
            resets[s.pid]=-1
        end
    end
    if not next(resets) then retryBroadcast();return end
    -- One budget for the whole room, including rejected attempts. Re-read all
    -- slots on the next pass so a changed or vacated seat never gets a stale reset.
    nextSync=clock+syncInterval
    local touched=commit(seats,resets)
    if not touched then
        if not failed then log("slot reset refused") end
        failed="slot";refreshBadge();return
    end
    for _,s in ipairs(seats) do
        if resets[s.pid] then
            log("random slot="..s.pid)
        end
    end
    failed=nil
    if broadcast(touched) then warnResets(seats,resets) end
end
local function block(why)
    failed=why
    log("launch cancelled "..why)
    refreshBadge()
    return true
end
local function beforeLaunch(defer)
    if not available() or not catalog then return false end
    if readyStep and (readyStep=="clear" or not yes(PreGame.IsReady(Matchmaking.GetLocalID()))) then
        return block("ready")
    end
    if retryRead then recoverRules() end
    if not hasRules() then return false end
    if busy or launching then return block("busy") end
    retryDraw()
    if not supported then
        closePanel()
        log("stock draw, native rules unavailable")
        return false
    end
    local seats,incomplete=readRoom()
    if incomplete or not Network.IsEveryoneConnected() then return block("slots") end
    for _,s in ipairs(seats) do
        local c=byID[s.civ]
        -- Known late picks are handled by the stock draw inside the DLL.
        if s.civ>=0 and not c then return block("unknown civilization") end
    end
    closePanel()
    local hasAI=false
    for _,c in ipairs(catalog) do
        if not banned[c.key] and c.ai then hasAI=true;break end
    end
    if #pool==0 or not hasAI then return block("empty pool") end
    local api=entry.module
    local opened=false
    defer(function(launched)
        launching=false
        if opened then
            local restored,passes,excluded,invalid,resets,poolErrors,slotErrors=api.EndDraw()
            log("native launched="..tostring(launched).." restored="..tostring(restored)
                .." passes="..tostring(passes).." excluded="..tostring(excluded).." invalid="..tostring(invalid).." resets="..tostring(resets)
                .." poolErrors="..tostring(poolErrors).." slotErrors="..tostring(slotErrors))
        end
    end)
    if api.BeginDraw(banList,force,GameDefines.MAX_MAJOR_CIVS)~=1 then return block("native") end
    opened,launching=true,true
    return false
end

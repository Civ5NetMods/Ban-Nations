local C=Controls
local selecting,choice,rendering=false,nil,false
local chatSaveFailed=false
local countdown,readinessError
local function text(id,r,e) C[id]:SetText(tr(r,e)) end
local function position()
    local w,h=UIManager:GetScreenSizeVal()
    -- Same size and anchoring as the stock StagingRoom MainGrid.
    C.HeaderFrame:SetSizeY(h-(52+(h-768)*0.3))
    C.HeaderFrame:ReprocessAnchoring()
    C.Open:SetOffsetVal(math.min(775,math.floor(480+w/2-332)),10)
end
local function note()
    if retryRead then
        text("Note","Настройки не прочитаны. Правки будут действовать только до выхода.","Settings unread. Edits will apply only to this session.")
    elseif readyStep=="clear" then
        text("Note","Баны изменены. Снимите готовность и подтвердите её заново.","Bans changed. Uncheck Ready, then check it again.")
    elseif failed=="slot" or failed=="error" then
        text("Note","Не удалось проверить или сбросить выбор нации.","Could not check or reset civilization picks.")
    elseif pendingSync then
        text("Note","Изменения применены у хоста. Ошибка отправки игрокам.","Changes applied locally. Could not send them to players.")
    elseif readyStep then
        text("Note","Список банов изменён. Подтвердите готовность заново.","Ban list changed. Check Ready again.")
    elseif not supported then
        text("Note","Работает только лобби. При жеребьёвке возможны запрещённые нации.","Lobby only. Banned civilizations can appear in the stock draw.")
    elseif failed then
        text("Note","Жеребьёвка остановлена. Проверьте слоты и готовность.","Draw stopped. Check player slots and Ready.")
    elseif not store then
        text("Note","Настройки сохранятся только до выхода из игры.","Settings are available for this session only.")
    elseif chatSaveFailed and isAuthor() then
        text("Note","Не удалось сохранить настройку чата.","Could not save chat setting.")
    elseif #pool<=1 then
        text("Note","Оставьте хотя бы одну доступную нацию.","Keep at least one civilization available.")
    elseif selecting then
        text("Note","Нажмите на карточку нации, затем подтвердите бан.","Select a civilization card, then confirm the ban.")
    elseif force then
        text("Note","Все игроки и ИИ получат случайные нации при запуске.","Players and AI receive random picks at launch.")
    else
        text("Note","Ручной выбор разрешённых наций сохраняется.","Players keep their allowed manual picks.")
    end
end
refreshBadge=function()
    local n=#catalog-#pool
    local suffix=(retryRead or not supported or pendingSync or readyStep) and " [COLOR_NEGATIVE_TEXT]![ENDCOLOR]" or (force and " *" or "")
    C.OpenText:SetText(tr("Бан наций","Civ bans")..suffix)
    C.Open:SetToolTipString(retryRead and tr("Не удалось прочитать правила. Повторяем попытку.","Could not read rules. Retrying.")
        or pendingSync and tr("Ошибка отправки изменений игрокам.","Could not send changes to players.")
        or readyStep and tr("Баны изменены. Подтвердите готовность заново.","Bans changed. Confirm readiness again.")
        or not supported and tr("Баны при жеребьёвке недоступны. Работают только правила лобби.","Draw filter unavailable. Lobby rules only.") or tr("Запрещено наций — ","Banned civilizations — ")..n
        ..(force and tr("[NEWLINE]Пик в лобби запрещён","[NEWLINE]Civ picks are disabled in the lobby") or ""))
    if not C.Overlay:IsHidden() then note() end
    C.Add:SetDisabled(not supported or #pool<=1)
end
local function cancel()
    choice=nil
    C.Confirm:SetHide(true)
end
closePanel=function()
    cancel()
    selecting=false
    C.Overlay:SetHide(true)
end
local function canBan(item)
    if #pool<=1 then return false end
    if not item.ai then return true end
    for _,other in ipairs(pool) do if other~=item and other.ai then return true end end
    return false
end
local function ask(item,add)
    if choice or C.Overlay:IsHidden() or selecting~=add or not available() then return end
    if add and not canBan(item) then return end
    choice=item
    local verb=add and tr("Забанить ","Ban ") or tr("Убрать ","Remove ")
    C.Question:SetText(verb..item.name.."?")
    C.Confirm:SetHide(false)
end
local function card(item,row,right)
    local ui={}
    if row then
        ContextPtr:BuildInstanceForControl("NationChoice",ui,row.Root)
        if right then ui.Root:SetOffsetVal(318,0) end
    else
        ContextPtr:BuildInstanceForControl("NationCard",ui,C.Cards)
    end
    ui.Name:SetText(item.name)
    ui.Name:SetToolTipString(item.name)
    if not IconHookup(item.portrait,64,item.leaders,ui.Portrait) then
        IconHookup(22,64,"LEADER_ATLAS",ui.Portrait)
    end
    if not IconHookup(item.icon,64,item.atlas,ui.Emblem) then
        IconHookup(23,64,"CIV_COLOR_ATLAS",ui.Emblem)
    end
    if row then
        if not canBan(item) then
            ui.Pick:SetDisabled(true)
            ui.Pick:SetToolTipString(tr("Нужна хотя бы одна нация для игроков и ИИ.","At least one option for players and AI must remain."))
        else
            ui.Pick:SetToolTipString(item.name)
            ui.Pick:RegisterCallback(Mouse.eLClick,function() ask(item,true) end)
        end
    else
        ui.RemoveText:SetText(tr("Убрать","Remove"))
        ui.Remove:RegisterCallback(Mouse.eLClick,function() ask(item,false) end)
    end
end
local function show(add,focus)
    if not active or not available() then closePanel();return end
    cancel()
    selecting=add
    C.Overlay:SetHide(false)
    C.RulesBar:SetHide(add)
    C.ChoicePanel:SetHide(not add)
    C.Add:SetHide(add)
    C.Add:SetDisabled(not supported or #pool<=1)
    rendering=true
    C.Force:SetCheck(force)
    local author=not add and isAuthor()
    C.Force:SetOffsetVal(14,author and -20 or 0)
    C.ShowBanInfo:SetHide(not author)
    if author then C.ShowBanInfo:SetCheck(chatPreference()) end
    rendering=false
    C.Heading:SetText(add and tr("Выбор нации для бана","Choose a civilization to ban")
                          or tr("Забаненные нации","Banned civilizations"))
    C.BackText:SetText(add and tr("Назад","Back") or tr("Закрыть","Close"))
    C.Cards:DestroyAllChildren()
    local count,target=0,0
    local row
    for _,item in ipairs(catalog) do
        if (banned[item.key]==true)~=add then
            if add and count%2==0 then
                row={}
                ContextPtr:BuildInstanceForControl("ChoiceRow",row,C.Cards)
            end
            card(item,row,count%2==1)
            if item==focus then target=count end
            count=count+1
        end
    end
    if add then
        C.AvailableCount:SetText(tr("Доступно наций — ","Available civilizations — ")..count)
    else
        C.Count:SetText(tr("Запрещено — ","Banned — ")..count)
    end
    C.Empty:SetHide(count~=0)
    C.Cards:CalculateSize()
    C.Cards:ReprocessAnchoring()
    C.List:CalculateInternalSize()
    -- Only the single-column list scrolls to the newly banned civilization.
    local range=math.max(1,count*80-4-418)
    C.List:SetScrollValue(add and 0 or math.min(1,math.max(0,(target*80-160)/range)))
    note()
end
redraw=function()
    if not C.Overlay:IsHidden() then show(false) end
end
local function back()
    if choice then cancel()
    elseif selecting then show(false)
    else closePanel() end
end
local function confirm()
    if not choice or not active or not available() then closePanel();return end
    local item=choice
    if selecting and not canBan(item) then cancel();return end
    banned[item.key]=selecting or nil
    saveRules()
    -- The stock countdown belongs to StagingRoom. Restart it through host readiness.
    if countdown and countdown.announced and countdown.announced~=banList then
        countdown=nil
        local host=Matchmaking.GetLocalID()
        readyStep="clear"
        pcall(PreGame.SetReady,host,false)
        if not yes(PreGame.IsReady(host)) then
            readyStep="confirm"
            broadcast({})
            -- Recompute the local stock countdown even if the network send failed.
            if Events and Events.PreGameDirty then Events.PreGameDirty() end
        end
        refreshBadge()
    end
    show(false,item)
end
text("AddText","Добавить","Add")
text("Empty","Запрещённых наций пока нет","No civilizations banned")
text("YesText","Да","Yes")
text("NoText","Нет","No")
C.Force:GetTextButton():SetText(tr("Запретить пик в лобби","Disable civ picks in the lobby"))
C.ShowBanInfo:GetTextButton():SetText(tr("Показывать информацию о банах","Show ban information"))
C.ShowBanInfo:SetToolTipString(tr("Сообщения в чат лобби о банах, сбросе выбора и запрете пика.",
    "Post the ban list, pick resets and changes to lobby pick rules in chat."))
C.Open:RegisterCallback(Mouse.eLClick,function()
    if active and available() then retryDraw();recoverRules() end
    show(false)
end)
C.Back:RegisterCallback(Mouse.eLClick,back)
C.Add:RegisterCallback(Mouse.eLClick,function() show(true) end)
C.Yes:RegisterCallback(Mouse.eLClick,confirm)
C.No:RegisterCallback(Mouse.eLClick,cancel)
C.Force:RegisterCheckHandler(function(v)
    if rendering or selecting or choice or not active or C.Overlay:IsHidden() or not available() then return end
    if force==yes(v) then return end
    force=yes(v)
    saveRules()
    announceForce()
end)
-- Time continuous readiness in this context, independently of the parent UI.
local readyDelay=3
C.ShowBanInfo:RegisterCheckHandler(function(v)
    if rendering or selecting or choice or not active or C.Overlay:IsHidden() or not available() then return end
    if C.ShowBanInfo:IsHidden() or not isAuthor() or chatPreference()==yes(v) then return end
    showBanInfo=yes(v)
    -- Never resume a partial list or a rate-limited announcement after muting.
    if not showBanInfo and countdown and (countdown.tail or not countdown.due) then
        countdown.done,countdown.due,countdown.tail=true,nil,nil
    end
    if store then
        chatSaveFailed=not pcall(store.SetValue,"ShowBanInfo",showBanInfo and "1" or "0")
        if chatSaveFailed then log("could not save chat setting") end
        note()
    end
end)
local function banSummary()
    local names={}
    for _,c in ipairs(catalog) do
        if banned[c.key] then names[#names+1]=plain(c.name) end
    end
    if #names==0 then
        return prefix..tr("Забаненные нации отсутствуют.","No civilizations are banned.")
    end
    local intro=prefix..(supported and tr("Забанены - ","Banned: ")
        or tr("Запрет только в лобби. Могут выпасть случайно — ","Lobby bans only. May appear in random draws: "))
    local line=intro..table.concat(names,", ").."."
    if #line<=chatBytes then return line end

    -- Split at a name boundary, with at most one continuation.
    local cut=0
    for i=1,#names-1 do
        local first=intro..table.concat(names,", ",1,i)..", …"
        if #first>chatBytes then break end
        line,cut=first,i
    end
    if cut==0 then
        return prefix..(supported and tr("Запрещено наций — ","Banned civilizations: ")
            or tr("Только в лобби запрещено наций — ","Civilizations banned in lobby only: "))..#names.."."
    end
    local continuation=prefix.."… "
    local tail=continuation..table.concat(names,", ",cut+1).."."
    if #tail<=chatBytes then return line,tail end
    -- If even two lines cannot hold the list, count omitted names explicitly.
    for i=#names-1,cut+1,-1 do
        tail=continuation..table.concat(names,", ",cut+1,i).." (+"..(#names-i)..")."
        if #tail<=chatBytes then return line,tail end
    end
    return line,continuation.."(+"..(#names-cut)..")."
end
local function observeReady()
    if readyStep then
        local ready=yes(PreGame.IsReady(Matchmaking.GetLocalID()))
        if readyStep=="clear" and not ready then
            readyStep="confirm"
            refreshBadge()
        elseif readyStep=="confirm" and ready then
            readyStep=nil
            if failed=="ready" then failed=nil end
            refreshBadge()
        end
    end
    local ok,roster=pcall(readyRoster)
    if not ok then
        if not readinessError then log("readiness check failed at line "..(tostring(roster):match(":(%d+):") or "?")) end
        readinessError=true
        countdown=nil
        return
    end
    readinessError=false
    if not roster then
        countdown=nil
    elseif not countdown or countdown.roster~=roster then
        countdown={roster=roster,due=clock+readyDelay}
        log("all ready, summary pending")
    end
end
local function updateCountdown()
    if retryRead and clock>=retryRead then recoverRules() end
    observeReady()
    local state=countdown
    if not state or state.done or (state.due and clock<state.due) then return end
    if retryRead or readyStep then state.due=nil;return end
    state.due=nil -- A rate-limited message can retry on the next regular scan.
    if not messagesEnabled() then state.done=true;return end
    if state.tail then
        if state.announced~=banList then state.done=true;return end
        local sent=sendLine(nil,state.tail,"continuation")
        if sent~=nil then
            state.done=true
            log((sent and "summary continuation submitted" or "summary continuation failed").." bytes="..#colored(state.tail))
        end
        return
    end
    if not state.checked then retryDraw();state.checked=true end
    local line,tail=banSummary()
    local sent=sendLine(nil,line,"summary")
    if sent==nil then return end
    log((sent and "summary submitted" or "summary send failed").." bytes="..#colored(line).." parts="..(tail and 2 or 1))
    if sent then state.announced=banList end
    if sent and tail then
        state.tail=tail
        state.due=clock+continuationGap
    else
        state.done=true
    end
end
local function stop()
    countdown,previewFile,previewLimit=nil,nil,nil
    if active then ContextPtr:ClearUpdate() end
    closePanel()
    C.Open:SetHide(true)
    active,elapsed,failed=false,0,nil
end
local function reset()
    stop()
    notices,nextSync={},0
    pendingSync,readyStep=nil,nil
    catalog,byID,pool=nil,nil,nil
end
local function tick(dt)
    if not active or busy or launching then return end
    clock,elapsed=clock+dt,elapsed+dt
    -- Check both deadlines on the first eligible frame without advancing slot checks.
    local scan=elapsed>=0.15
    local due=countdown and countdown.due and clock>=countdown.due
    if not scan and not due then return end
    if not available() then reset();return end
    busy=true
    local read,problem=pcall(updateCountdown)
    if not read then
        if countdown then countdown.done,countdown.due=true,nil end
        log("summary failed at line "..(tostring(problem):match(":(%d+):") or "?"))
    end
    if not scan then busy=false;return end
    elapsed=0
    local ok,err=pcall(enforce)
    busy=false
    if not ok and failed~="error" then
        log("check failed at line "..(tostring(err):match(":(%d+):") or "?"))
        failed="error";refreshBadge()
    end
end
local function refresh()
    if busy or launching then return end
    if not available() then reset();return end
    position()
    if not active then
        supported=checkDraw()
        loadRules()
        C.Open:SetHide(false)
        active=true
        ContextPtr:SetUpdate(tick)
        log("ready v1.1.2 native="..tostring(supported).." pool="..#pool.." total="..#catalog)
    end
    -- A ready box may be cleared and checked again between two periodic scans.
    observeReady()
end
local function input(msg,key)
    if not active or C.Overlay:IsHidden() then return false end
    if msg==KeyEvents.KeyDown and key==Keys.VK_ESCAPE then back();return true end
    return msg==KeyEvents.KeyDown or msg==KeyEvents.KeyUp
end
link.events={beforeLaunch=beforeLaunch,refresh=refresh,suspend=stop,leave=reset,reset=reset,input=input}
link.stage="ready"

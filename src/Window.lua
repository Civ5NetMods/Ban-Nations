local C=Controls
local selecting,choice,rendering=false,nil,false
local function text(id,r,e) C[id]:SetText(tr(r,e)) end
local function title() return tr("Бан наций","Civ bans") end
local function position()
    local w,h=UIManager:GetScreenSizeVal()
    -- Same size and anchoring as the stock StagingRoom MainGrid.
    C.HeaderFrame:SetSizeY(h-(52+(h-768)*0.3))
    C.HeaderFrame:ReprocessAnchoring()
    C.Open:SetOffsetVal(math.min(775,math.floor(480+w/2-332)),10)
end
local function note()
    if not supported then
        text("Note","Работает только лобби. При жеребьёвке возможны запрещённые нации.","Lobby only. Banned civilizations can appear in the stock draw.")
    elseif failed then
        text("Note","Жеребьёвка остановлена. Проверьте слоты и готовность.","Draw stopped. Check player slots and Ready.")
    elseif not store then
        text("Note","Настройки сохранятся только до выхода из игры.","Settings are available for this session only.")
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
    local suffix=not supported and " [COLOR_NEGATIVE_TEXT]![ENDCOLOR]" or (force and " *" or "")
    C.OpenText:SetText(title()..suffix)
    C.Open:SetToolTipString(not supported and tr("Баны при жеребьёвке недоступны. Работают только правила лобби.","Draw filter unavailable. Lobby rules only.") or tr("Запрещено наций — ","Banned civilizations — ")..n
        ..(force and tr("[NEWLINE]Обязательный рандом включён","[NEWLINE]Random picks required") or ""))
    if not C.Overlay:IsHidden() then note() end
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
    rendering=false
    C.Heading:SetText(add and tr("Выбор нации для бана","Choose a civilization to ban") or title())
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
    show(false,item)
end
text("AddText","Добавить","Add")
text("Empty","Запрещённых наций пока нет","No civilizations banned")
text("YesText","Да","Yes")
text("NoText","Нет","No")
C.Force:GetTextButton():SetText(tr("Обязательный рандом наций","Require random civilizations"))
C.Open:RegisterCallback(Mouse.eLClick,function() show(false) end)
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
-- StagingRoom starts at 10 and displays floor(remaining). The first 6 on
-- the stock button is just after three seconds. Never infer a start from Ready.
local countdownButton,countdown
local function chatLength(text)
    -- EditBox.MaxLength is measured in characters. Keep whole UTF-8 names.
    local _,length=text:gsub("[^\128-\191]","")
    return length
end
local function banSummary()
    local names={}
    for _,c in ipairs(catalog) do
        if banned[c.key] then names[#names+1]=plain(c.name) end
    end
    if #names==0 then
        return prefix..tr("Игра начинается. Забаненные нации отсутствуют.",
                          "Game starting. No civilizations are banned.")
    end
    local intro=prefix..tr("Игра начинается. Итоговый список банов — ",
                           "Game starting. Final ban list: ")
    local line=intro..table.concat(names,", ").."."
    if chatLength(line)<=255 then return line end

    -- Split at a name boundary, with at most one continuation.
    local cut=0
    for i=1,#names-1 do
        local first=intro..table.concat(names,", ",1,i)..", …"
        if chatLength(first)>255 then break end
        line,cut=first,i
    end
    if cut==0 then return prefix..tr("Игра начинается. Запрещено наций — ","Game starting. Banned civilizations: ")..#names.."." end
    local tail="… "..table.concat(names,", ",cut+1).."."
    if chatLength(prefix..tail)<=255 then return line,prefix..tail end
    if chatLength(tail)<=255 then return line,tail end
    -- A custom roster with unusually long names can exceed both lines.
    for i=#names-1,cut+1,-1 do
        tail="… "..table.concat(names,", ",cut+1,i).." (+"..(#names-i)..")."
        if chatLength(tail)<=255 then return line,tail end
    end
    return line,"… (+"..(#names-cut)..")."
end
local function updateCountdown()
    if not countdownButton or countdownButton:IsHidden() or not Network.IsEveryoneConnected() then
        countdown=nil
        return
    end
    local label=countdownButton.GetText and countdownButton:GetText()
    local left=type(label)=="string" and tonumber(label:match("(%d+)%D*$")) or nil
    if not countdown or (left and countdown.left and left>countdown.left) then
        countdown={start=clock}
    end
    local state=countdown
    state.left=left
    if state.done or (left and left>=7) or (not left and clock-state.start<3) then return end
    if state.tail then
        if state.pool~=pool or sendLine(nil,state.tail,true)~=nil then state.done=true end
        return
    end
    local line,tail=banSummary()
    local sent=sendLine(nil,line)
    if sent==nil then return end -- Recheck current rules only while this countdown is active.
    if sent and tail then
        state.tail,state.pool=tail,pool
        state.tailAt=clock+continuationGap
    else
        state.done=true
    end
end
local function stop()
    countdownButton,countdown=nil,nil
    if active then ContextPtr:ClearUpdate() end
    closePanel()
    C.Open:SetHide(true)
    active,elapsed,failed=false,0,nil
end
local function reset()
    stop()
    notices,nextSync={},0
    catalog,byID,pool=nil,nil,nil
end
local function tick(dt)
    if not active or busy or launching then return end
    clock,elapsed=clock+dt,elapsed+dt
    -- Wake on the first frame after the half-second gap without advancing slot checks.
    local scan=elapsed>=0.15
    local due=countdown and countdown.tailAt and clock>=countdown.tailAt
    if not scan and not due then return end
    if due then countdown.tailAt=nil end
    if not available() then reset();return end
    busy=true
    local read=pcall(updateCountdown)
    if not read then
        countdownButton,countdown=nil,nil
        log("countdown control unavailable")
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
local function refresh(_,slots)
    if busy or launching then return end
    if not available() then reset();return end
    position()
    if not active then
        local api=entry.module
        supported=link.launchScope and api and api.Supported and api.Supported()==1 or false
        loadRules()
        local ok,button=pcall(function() return ContextPtr:LookUpControl("../CountdownButton") end)
        countdownButton=ok and button or nil
        if not countdownButton then log("countdown control not found") end
        C.Open:SetHide(false)
        active=true
        ContextPtr:SetUpdate(tick)
        log("ready v1.0.0 native="..tostring(supported).." pool="..#pool.." total="..#catalog)
    end
end
local function input(msg,key)
    if not active or C.Overlay:IsHidden() then return false end
    if msg==KeyEvents.KeyDown and key==Keys.VK_ESCAPE then back();return true end
    return msg==KeyEvents.KeyDown or msg==KeyEvents.KeyUp
end
link.events={beforeLaunch=beforeLaunch,refresh=refresh,suspend=stop,leave=reset,reset=reset,input=input}
link.stage="ready"

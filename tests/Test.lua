local module=[====[@MODULE@]====]
local bridge=[====[@BRIDGE@
return cmlDispatch,cmlLaunch]====]
local color,ending="[COLOR:158:173:184:255]","[ENDCOLOR]"
local prefix=color.."Ban Nations • "
local sentLines={}
local owner=assert(module:match('local AUTHOR_ID%s*=%s*"(%d+)"'))
assert(#owner==17)
local other=owner:sub(1,16)..(owner:sub(-1)=="0" and "1" or "0")
local function trial(lang,noticesOnly,names)
    local trace,chat,db={}, {}, {}
    local author=noticesOnly=="mute" or noticesOnly=="muteTail"
    local me=author and owner or other
    if not author then db.ShowBanInfo="0" end
    local entry={enabled=true,state="ready",Lobby=true,base="lab/"}
    local key="__Civ5ModLoader_12b7b28e_4384_4337_bdca_855387c8b75e"
    PopupPriority={[key]={registry="lab",owner=key,status="done",items={BanNations=entry},order={{id="BanNations"}}}}
    print=function(s) trace[#trace+1]=s end
    local function noop() end
    local tick,dispatch,launch
    local localUpdates=0
    Events={PreGameDirty=function()localUpdates=localUpdates+1;dispatch("refresh")end}
    local function control()
        return {hidden=false,SetText=function(t,v)t.text=v end,SetToolTipString=noop,SetSizeY=function(t,y)t.height=y end,SetOffsetVal=function(t,x,y)t.x=x;t.y=y end,
            GetTextButton=function(t)return {SetText=function(_,v)t.label=v end} end,
            SetHide=function(t,v)t.hidden=v end,IsHidden=function(t)return t.hidden end,
            SetCheck=function(t,v)t.checked=v end,RegisterCheckHandler=function(t,f)t.check=f end,
            RegisterCallback=function(t,k,f)t.f=f end,SetDisabled=function(t,v)t.disabled=v end,
            DestroyAllChildren=function(t)t.list={} end,CalculateSize=noop,ReprocessAnchoring=noop,
            CalculateInternalSize=noop,SetScrollValue=function(t,x)t.scroll=x end}
    end
    local function event(c)assert(c and not c.hidden and not c.disabled and c.f);c.f() end
    local function controls(ids,t)for id in ids:gmatch("[^,]+") do t[id]=control() end end
    Controls={}
    controls("@IDS@",Controls)
    local C=Controls
    C.Open.hidden=true;C.Overlay.hidden=true;C.Confirm.hidden=true
    ContextPtr={
    LoadNewContext=function(self,name)
        assert(name=="lab/C5MLBanNationsLobby");assert(loadstring(module))();return {}
    end,SetUpdate=function(self,f)tick=f end,ClearUpdate=function(self)tick=nil end,
    BuildInstanceForControl=function(self,name,ui,parent)
        if name=="NationChoice" then
            assert(parent==C.Cards.list[#C.Cards.list].Root)
            controls("@PICK@",ui)
        else
            assert(parent==C.Cards and (name=="NationCard" or name=="ChoiceRow"))
            controls(name=="NationCard" and "@CARDS@" or "@ROW@",ui)
            if name=="ChoiceRow" then ui.Root.list={} end
        end
        table.insert(parent.list,ui)
    end}
    include=function(n)assert(n=="IconSupport")end
    IconHookup=function(index,size,atlas,img)assert(index and size==64 and atlas);img.icon=index;return true end
    UIManager={GetScreenSizeVal=function()return 1280,768 end}
    Locale={GetCurrentLanguage=function()return {Type=lang}end,Lookup=function(k)return k end,
        Compare=function(a,b)return a<b and -1 or a>b and 1 or 0 end}
    Modding={OpenUserData=function(key,version) assert(key=="Civ5NationRules" and version==1);return {GetValue=function(k)return db[k]end,SetValue=function(k,v)db[k]=v end}end}
    DB={Query=function(q)
        assert(q:find("c.Playable=1",1,true))
        local id=43
        return function()
            id=id-1
            if id>=0 then return {CivID=id,CivKey="CIVILIZATION_"..id,ShortName=(names and names[id+1]) or string.format("Civ %02d",id),
                IconIndex=id,IconAtlas="C",LeaderIndex=id,LeaderAtlas="L",AIPlayable=1} end
        end
    end}
    Mouse={eLClick=1};KeyEvents={KeyDown=2,KeyUp=3};Keys={VK_ESCAPE=27}
    SlotStatus={SS_TAKEN=3,SS_COMPUTER=1,SS_OBSERVER=4,SS_OPEN=2};SlotClaim={SLOTCLAIM_RESERVED=1,SLOTCLAIM_ASSIGNED=2}
    GameDefines={MAX_MAJOR_CIVS=22}
    GameInfo={Worlds={[0]={DefaultPlayers=8},[1]={DefaultPlayers=2}}}
    local world,map,reserved=0,"Test.lua",false
    local observer,observerReady,guestID=false,false,"guest1"
    UI={GetMapPreview=function(file)assert(file==map);return {PlayerCount=2,MapSize=0} end}
    local host,ready,saved,started,scenario,connected,dirty=false,false,false,false,false,true,true
    local writes,broadcast,deny,guestReady=0,0,nil,false
    local sameTeam=false
    local scope,seen,starts,ends,launches,invalid,throw=false,"",0,0,0,false,false
    local forced
    entry.module={Supported=function()return 1 end,
        BeginDraw=function(keys,force,majors)
            assert(not scope and (force or keys~="") and majors==22)
            forced=force
            if invalid then return 0 end
            seen=keys;starts=starts+1;scope=true;return 1
        end,
        EndDraw=function()
            assert(scope);ends=ends+1;scope=false;return 1,2,2,0,0,0,0
        end}
    local roles={[0]=1,[1]=3,[4]=3,[5]=4}
    local c={[0]=-1,[1]=-1,[4]=7,[5]=9}
    Matchmaking={IsHost=function()return host end,GetLocalID=function()return 4 end,
        GetPlayerList=function()return {{playerID=1,playerName="Guest"},{playerID=4,playerName="Host"}} end}
    Matchmaking.LaunchMultiplayerGame=function() launches=launches+1;if throw then error("test",0) end;return scope and "filtered" or "plain" end
    Steam={GetPlayerSteamID=function(p)return {ID=p==1 and guestID or "guest"..p}end,
        GetMySteamID=function()return {ID=me}end}
    PreGame={IsInternetGame=function()return true end,IsPrivateGame=function()error("privacy checked")end,
        GameStarted=function()return started end,IsHotSeatGame=function()return false end,GetGameOption=function()return false end,
        GetLoadWBScenario=function()return scenario end,GetLoadFileName=function()return saved and "map" or "" end,
        GetWorldSize=function()return world end,GetMapScript=function()return map end,IsRandomMapScript=function()return map==nil end,
        GetTeam=function(p)return sameTeam and 1 or p end,GetSlotStatus=function(p)return roles[p] or 2 end,
        GetSlotClaim=function(p)if reserved and p==2 then return 1 end;return roles[p] and 2 or 0 end,
        GetCivilization=function(p)return c[p] end,IsCivilizationKeyAvailable=function()return true end,
        IsReady=function(i)if i==1 then return guestReady elseif i==5 then return observerReady elseif i==0 then return false else return ready end end,
        SetReady=function(i,v)assert(i==4);ready=v end,
        SetCivilization=function(p,id)
            assert(host and not saved and not started and p~=5)
            writes=writes+1
            if deny==p then return end
            c[p]=id
            if dirty then dispatch("refresh") end
        end}
    Network={IsPlayerConnected=function(i)return connected and (i~=5 or observer) end,IsEveryoneConnected=function()return connected end,
        SendChat=function(v)chat[#chat+1]=v;sentLines[#sentLines+1]=v end,
        BroadcastPlayerInfo=function()broadcast=broadcast+1;dispatch("refresh")end}
    local function refresh() dispatch("refresh",{},{}); if trace[#trace] and trace[#trace]:find("failed") then error(trace[#trace]) end end
    local function steps(n)for i=1,n do assert(tick);tick(.2) end end
    dispatch,launch=assert(loadstring(bridge))()
    refresh();assert(not tick and C.Open.hidden)
    host=true;saved=true;refresh();assert(not tick and C.Open.hidden)
    saved=false;scenario=true;refresh();assert(not tick and C.Open.hidden)
    if noticesOnly=="storage" or noticesOnly=="session" or noticesOnly=="reopen" then
        db.Bans,db.Force="CIVILIZATION_14","1"
        local open=Modding.OpenUserData
        Modding.OpenUserData=function()error("storage offline")end
        scenario=false;ready=true;guestReady=true;c[4]=-1
        refresh();assert(C.OpenText.text:find("!",1,true))
        if noticesOnly=="reopen" then
            dispatch("leave");Modding.OpenUserData=open;refresh()
            assert(launch()=="filtered" and seen==db.Bans and forced)
            return
        end
        event(C.Open)
        assert(not C.Force.checked and #C.Cards.list==0)
        if noticesOnly=="session" then
            C.Force.check(true);Modding.OpenUserData=open;tick(8)
            assert(launch()=="filtered" and forced and seen=="" and db.Bans=="CIVILIZATION_14")
            return
        end
        Modding.OpenUserData=function(...)
            local profile=open(...)
            profile.GetValue=function(k)if k=="Force" then error("partial profile") end;return db[k]end
            return profile
        end
        tick(3);assert(#chat==0 and #C.Cards.list==0 and not C.Force.checked)
        Modding.OpenUserData=open;tick(1);assert(#chat==0)
        tick(1);assert(#chat==1 and chat[1]:find("Civ 14",1,true))
        assert(#C.Cards.list==1 and C.Force.checked and launch()=="filtered" and forced and seen==db.Bans)
        return
    end
    if noticesOnly=="partial" or noticesOnly=="recover" then
        db.Bans="CIVILIZATION_14"
        local probes=0
        entry.module.Supported=function()
            probes=probes+1
            if probes==1 then error("not ready") end
            return noticesOnly=="recover" and 1 or 0
        end
        scenario=false;ready=true;guestReady=true;refresh()
        assert(C.OpenText.text:find("!",1,true))
        tick(3);assert(#chat==1 and chat[1]:find("Civ 14",1,true))
        local limited=chat[1]:find(lang=="ru_RU" and "только в лобби" or "Lobby bans only",1,true)
        if noticesOnly=="partial" then
            assert(limited and launch()=="plain")
            entry.module.Supported=function()return 1 end
        else
            assert(not limited and not C.OpenText.text:find("!",1,true))
        end
        assert(launch()=="filtered" and seen==db.Bans)
        return
    end
    if noticesOnly=="pitboss" then
        PreGame.GetGameOption=function(k)return k=="GAMEOPTION_PITBOSS" and 1 or 0 end
        db.Bans="CIVILIZATION_14"
        scenario=false;c[1]=14;refresh()
        assert(tick and not C.Open.hidden,"Pitboss disabled the lobby")
        tick(.25)
        assert(c[1]==-1 and c[4]==7 and broadcast==1)
        tick(5);ready=true;guestReady=true;refresh();tick(3)
        assert(#chat==2 and chat[2]:find("Civ 14",1,true))
        assert(launch()=="filtered" and seen==db.Bans and starts==1 and ends==1 and not scope)
        return
    end
    if names then
        local keys={}
        for i=1,#names do keys[i]="CIVILIZATION_"..(i-1) end
        db.Bans=table.concat(keys,"|")
        if noticesOnly=="fullBudget" or noticesOnly=="lastSlot" then
            local n=noticesOnly=="fullBudget" and 5 or 4
            scenario=false;c[4]=-1;refresh()
            event(C.Open)
            for i=1,n do
                C.Force.check(i%2==1)
                if i<n then tick(5.2) end
            end
            event(C.Back)
            assert(#chat==n)
            ready=true;guestReady=true;refresh();tick(3)
            assert(#chat==n,"ordinary chat gap skipped")
            tick(2.1)
            assert(#chat==n+1 and chat[n+1]:find("Civ 00",1,true),"missing first part")
            refresh();tick(.5)
            assert(#chat==n+2 and chat[n+2]:find("Civ 38",1,true),"missing continuation")
            refresh();tick(6)
            event(C.Open);C.Force.check(n==4);event(C.Back)
            assert(#chat==n+2,"duplicate summary or ordinary quota bypass")
            assert(launch()=="filtered" and seen==table.concat(keys,"|") and starts==1 and ends==1)
            return
        end
        scenario=false;ready=true;guestReady=true;refresh()
        tick(3)
        assert(#chat==1 and #chat[1]<=255,"first chat payload exceeds 255 bytes")
        if noticesOnly=="removeTail" then
            event(C.Open);event(C.Cards.list[1].Remove);event(C.Yes)
            tick(.5);assert(not ready and #chat==1 and localUpdates==1)
            ready=true;refresh();tick(5);tick(.5)
            assert(#chat==3 and not chat[2]:find("Civ 00",1,true) and chat[3]:find("Civ 38",1,true))
            return
        elseif noticesOnly=="forceTail" then
            event(C.Open);C.Force.check(true);event(C.Back)
            tick(.5);assert(ready and #chat==2 and chat[2]:find("Civ 38",1,true))
            assert(launch()=="filtered" and forced and seen:find("CIVILIZATION_38",1,true))
            return
        end
        if noticesOnly=="muteTail" then
            event(C.Open);assert(not C.ShowBanInfo.hidden);C.ShowBanInfo.check(false);C.ShowBanInfo.check(true);event(C.Back)
            tick(6);assert(#chat==1,"muted continuation leaked")
            return
        end
        tick(.4375);assert(#chat==1)
        tick(.0625)
        assert(not chat[2] or #chat[2]<=255,"second chat payload exceeds 255 bytes")
        local count=#chat
        tick(6);assert(#chat==count)
        return chat
    end
    scenario=false;refresh()
    assert(tick and not C.Open.hidden and C.Open.x+156<=960 and C.Open.y==10 and C.HeaderFrame.height==716)
    ready=true;guestReady=true;steps(9);assert(writes==0 and launch()=='plain' and starts==0)
    ready=false;guestReady=false
    local button=lang=="ru_RU" and "Бан наций" or "Civ bans"
    local heading=lang=="ru_RU" and "Забаненные нации" or "Banned civilizations"
    assert(C.OpenText.text==button)
    event(C.Open);assert(not C.Overlay.hidden and #C.Cards.list==0 and not C.Empty.hidden)
    assert(C.ShowBanInfo.hidden==not author and C.Force.y==(author and -20 or 0))
    assert(C.Force.label==(lang=="ru_RU" and "Запретить пик в лобби" or "Disable civ picks in the lobby"))
    if author then
        assert(C.ShowBanInfo.checked and C.ShowBanInfo.label==(lang=="ru_RU" and "Показывать информацию о банах" or "Show ban information"))
    else
        C.ShowBanInfo.check(true)
        assert(db.ShowBanInfo=="0")
    end
    if noticesOnly=="identity" then
        local read=Steam.GetMySteamID
        local function reopen()
            event(C.Back);event(C.Open)
        end
        guestID=owner
        reopen();assert(C.ShowBanInfo.hidden)
        me=owner
        reopen();assert(not C.ShowBanInfo.hidden and not C.ShowBanInfo.checked)
        me=other
        C.ShowBanInfo.check(true);assert(db.ShowBanInfo=="0")
        reopen();assert(C.ShowBanInfo.hidden)
        C.Force.check(true);assert(#chat==1)
        me=tonumber(owner)
        reopen();assert(C.ShowBanInfo.hidden)
        Steam.GetMySteamID=nil
        reopen();assert(C.ShowBanInfo.hidden)
        Steam.GetMySteamID=function()error("Steam unavailable")end
        reopen();assert(C.ShowBanInfo.hidden)
        event(C.Back);tick(6)
        ready=true;guestReady=true;refresh();tick(3)
        assert(#chat==2 and db.ShowBanInfo=="0")
        Steam.GetMySteamID=read;me=owner
        event(C.Open);assert(not C.ShowBanInfo.hidden and not C.ShowBanInfo.checked)
        return
    end
    local function pick(n)
        local row=C.Cards.list[math.ceil(n/2)]
        return row.Root.list[(n-1)%2+1]
    end
    assert(C.Heading.text==heading and C.OpenText.text==button and not C.RulesBar.hidden and C.ChoicePanel.hidden)
    event(C.Add)
    assert(C.Heading.text==(lang=="ru_RU" and "Выбор нации для бана" or "Choose a civilization to ban"))
    assert(C.Add.hidden and C.RulesBar.hidden and not C.ChoicePanel.hidden and C.AvailableCount.text:find("43$"))
    assert(#C.Cards.list==22 and #C.Cards.list[22].Root.list==1 and not pick(44))
    assert(pick(1).Name.text=="Civ 00" and pick(2).Root.x==318 and pick(43).Name.text=="Civ 42")
    event(pick(2).Pick);assert(C.Question.text:find("Civ 01",1,true));event(C.No)
    C.List.scroll=.7
    event(pick(15).Pick)
    assert(not C.Confirm.hidden and C.Question.text==(lang=="ru_RU" and "Забанить Civ 14?" or "Ban Civ 14?"))
    event(C.No);assert(C.Confirm.hidden and C.List.scroll==.7)
    event(pick(15).Pick);event(C.Yes)
    assert(#C.Cards.list==1 and not C.Add.hidden and C.Cards.list[1].Name.text=="Civ 14")
    assert(C.Heading.text==heading and C.OpenText.text==button and not C.RulesBar.hidden and C.ChoicePanel.hidden)
    assert(db.Bans=="CIVILIZATION_14" and C.Cards.list[1].Portrait.icon==14)
    event(C.Cards.list[1].Remove);event(C.No);assert(#C.Cards.list==1)
    event(C.Cards.list[1].Remove);event(C.Yes);assert(#C.Cards.list==0 and db.Bans=="")
    event(C.Add);event(pick(15).Pick);event(C.Yes)
    event(C.Add);assert(#C.Cards.list==21 and pick(42) and C.AvailableCount.text:find("42$"))
    assert(dispatch("input",KeyEvents.KeyDown,Keys.VK_ESCAPE) and not C.Overlay.hidden)
    event(C.Back);assert(C.Overlay.hidden)
    local function localized(r,e) return lang=="ru_RU" and r or e end
    if noticesOnly=="late" then
        refresh()
        ready=true;guestReady=true;refresh();tick(2)
        event(C.Open);event(C.Add);event(pick(1).Pick);event(C.Yes)
        assert(ready and broadcast==0)
        tick(1);assert(#chat==1 and chat[1]:find("Civ 00, Civ 14",1,true))
        event(C.Cards.list[1].Remove);event(C.Yes)
        assert(not ready and broadcast==1 and localUpdates==1)
        local previous=launches
        launch();assert(launches==previous)
        ready=true;refresh();tick(3);assert(#chat==1)
        tick(2);assert(#chat==2 and chat[2]:find("Civ 14.",1,true) and not chat[2]:find("Civ 00",1,true))
        event(C.Add);event(pick(1).Pick);event(C.Yes)
        assert(not ready and broadcast==2)
        ready=true;refresh();tick(5);assert(#chat==3 and chat[3]:find("Civ 00, Civ 14",1,true))
        assert(launch()=="filtered" and seen=="CIVILIZATION_0|CIVILIZATION_14")
        previous=launches
        local set=PreGame.SetReady
        PreGame.SetReady=noop
        event(C.Open);event(C.Cards.list[1].Remove);event(C.Yes)
        launch();assert(ready and launches==previous)
        PreGame.SetReady=set
        ready=false;refresh();ready=true;refresh();tick(5)
        assert(launch()=="filtered" and seen=="CIVILIZATION_14")
        return
    end
    if noticesOnly=="sync" then
        local calls=0
        Network.BroadcastPlayerInfo=function()
            calls=calls+1
            if calls==1 then error("offline") end
            return calls==2
        end
        event(C.Open);c[1]=14;tick(.25)
        local warning=localized("Ошибка отправки","Could not send")
        assert(calls==1 and c[1]==-1 and C.Note.text:find(warning,1,true))
        tick(.75);assert(calls==1)
        tick(.25);assert(calls==2 and writes==1 and not C.Note.text:find(warning,1,true))
        tick(1);c[1]=14;tick(.25);guestID="replacement";tick(1)
        assert(calls==3 and writes==2)
        c[1]=14;tick(1);tick(1);tick(12)
        assert(calls==5 and writes==3 and C.Note.text:find(warning,1,true))
        ready=true;guestReady=true;assert(launch()=="filtered")
        return
    end
    local randomOnly=prefix..localized("В лобби включен только случайный выбор наций.",
                                      "Only random civilizations are allowed in this lobby.")..ending
    local enabled=prefix..localized("Хост включил обязательный случайный выбор наций.",
                                   "The host enabled random-only civilization selection.")..ending
    local disabled=prefix..localized("Хост отключил обязательный случайный выбор наций.",
                                    "The host disabled random-only civilization selection.")..ending
    local personal=prefix..localized("Игрок Guest выбрал запрещённую нацию — Civ 14. Восстановлен случайный выбор.",
                                    "Guest picked a banned civilization (Civ 14). Selection reset to Random.")..ending
    if noticesOnly=="mute" then
        event(C.Open);C.ShowBanInfo.check(false);event(C.Back)
        assert(db.ShowBanInfo=="0")
        dispatch("leave");dispatch,launch=assert(loadstring(bridge))();refresh()
        event(C.Open);assert(not C.ShowBanInfo.checked and #C.Cards.list==1)
        C.Force.check(true);event(C.Back);steps(30)
        assert(#chat==0 and c[4]==-1 and db.Force=="1")
        event(C.Open);C.Force.check(false);event(C.Back);steps(30)
        c[1]=14;tick(.2);assert(c[1]==-1 and #chat==0)
        ready=true;guestReady=true;refresh();tick(4);assert(#chat==0)
        event(C.Open);C.ShowBanInfo.check(true);event(C.Back);tick(6)
        assert(db.ShowBanInfo=="1" and #chat==0)
        guestReady=false;refresh();guestReady=true;refresh();tick(3)
        assert(#chat==1 and chat[1]:find("Civ 14",1,true))
        return
    end
    if noticesOnly=="countdown" then
        local intro=prefix..localized("Забанены - ","Banned: ")
        local function readyUp()
            ready,guestReady=true,true
            refresh()
        end
        local function pause()
            guestReady=false
            refresh()
            tick(61)
        end
        -- No countdown widget in this child context. Only ready players and eligible maps count.
        ready=true;tick(4);assert(#chat==0)
        guestReady=true;connected=false;tick(4);assert(#chat==0)
        connected=true;sameTeam=true;tick(4);assert(#chat==0)
        sameTeam=false;reserved=true;tick(4);assert(#chat==0)
        reserved=false;world=1;tick(4);assert(#chat==0)
        world=0;map="small.Civ5Map";tick(4);assert(#chat==0)
        map=nil;world=-1;observer=true;tick(4);assert(#chat==0)
        observerReady=true;refresh();tick(2.75)
        observerReady=false;refresh();tick(4);assert(#chat==0)
        observer=false;map="Test.lua";world=0
        readyUp();tick(2.75)
        guestReady=false;refresh();readyUp() -- No tick between these two updates.
        tick(2.75);assert(#chat==0)
        ready=false;tick(.25);readyUp();tick(2.75);assert(#chat==0)
        connected=false;tick(.25);connected=true;refresh()
        tick(2.75);guestID="replacement";tick(.25);assert(#chat==0)
        tick(2.75);roles[6]=3;c[6]=-1;refresh();tick(.25);assert(#chat==0)
        roles[6]=nil;refresh()
        tick(2.75);refresh()
        event(C.Open);event(C.Add);event(pick(1).Pick);event(C.Yes);event(C.Back)
        tick(.1875);assert(#chat==0)
        tick(.0625)
        assert(#chat==1 and chat[1]==intro.."Civ 00, Civ 14."..ending)
        refresh();tick(6);assert(#chat==1)
        guestReady=false;refresh();readyUp();tick(2.75);assert(#chat==1)
        tick(.25);assert(#chat==2)
        pause()
        -- Polling alone can start a new interval. Never count the frame before detection.
        guestReady=true;tick(.25);tick(2.75);assert(#chat==2)
        tick(.25);assert(#chat==3)
        pause()
        event(C.Open);C.Force.check(true);event(C.Back)
        assert(#chat==4 and chat[4]==enabled)
        readyUp();tick(3);assert(#chat==4) -- Respect the normal chat gap.
        tick(2);assert(#chat==5 and chat[5]==intro.."Civ 00, Civ 14."..ending)
        pause()
        event(C.Open)
        for i=1,40 do event(C.Add);event(pick(1).Pick);event(C.Yes) end
        event(C.Back)
        readyUp();tick(3)
        assert(#chat==6 and chat[6]:sub(1,#intro)==intro)
        tick(.4375);assert(#chat==6)
        tick(.0625);assert(#chat==7)
        tick(4.75)
        event(C.Open);C.Force.check(false);event(C.Back)
        assert(#chat==7)
        local text=chat[6]..chat[7]
        for i=0,41 do
            local _,count=text:gsub(string.format("Civ %02d",i),"")
            assert(count==1)
        end
        pause()
        readyUp();tick(3);guestReady=false;tick(.5);steps(30);assert(#chat==8)
        pause()
        event(C.Open)
        for i=1,42 do event(C.Cards.list[1].Remove);event(C.Yes) end
        event(C.Back)
        local empty=prefix..localized("Забаненные нации отсутствуют.","No civilizations are banned.")..ending
        readyUp();tick(2.75);assert(#chat==8)
        tick(.25);tick(5);assert(#chat==9 and chat[9]==empty)
        pause()
        event(C.Open);C.Force.check(true);event(C.Back)
        assert(#chat==10 and chat[10]==enabled)
        tick(6);readyUp();tick(3);tick(5)
        assert(#chat==11 and chat[11]==empty)
        pause()
        readyUp();tick(2);dispatch("suspend");assert(not tick)
        refresh();tick(2);assert(#chat==11)
        tick(1);assert(#chat==12 and chat[12]==empty)
        pause()
        -- With an observer host, two teams of AI and human players still count.
        roles[4]=SlotStatus.SS_OBSERVER
        readyUp();tick(2.875);assert(#chat==12)
        guestReady=false;tick(.125);assert(#chat==12)
        readyUp();tick(3);assert(#chat==13 and chat[13]==empty)
        pause()
        -- A missing identity interrupts the timer even when Ready stayed checked.
        readyUp();tick(2.75);guestID="0";tick(.25);assert(#chat==13)
        guestID="guest1";refresh();tick(2.75);assert(#chat==13)
        tick(.25);assert(#chat==14 and chat[14]==empty)
        for _,line in ipairs(trace) do assert(not line:find("failed"),line) end
        assert(not scope and launches==1)
        return
    end
    if noticesOnly then
        local function check(ok,why) assert(ok,lang.." notice: "..why) end
        local function batch(dt,...) for _,p in ipairs({...}) do c[p]=14 end;tick(dt) end
        local function toggle(value) event(C.Open);C.Force.check(value);event(C.Back) end
        -- First pick is immediate. Later ticks see only the latest choices.
        batch(.25,1)
        check(chat[1]==personal and c[1]==-1 and broadcast==1,"first ban")
        batch(.25,0,4)
        check(c[4]==14 and c[0]==14 and broadcast==1,"whole-room cooldown")
        c[0]=7
        batch(.75,1)
        check(c[0]==7 and c[1]==-1 and c[4]==-1 and broadcast==2 and #chat==1,"coalesced")
        tick(5)
        check(#chat==1,"no stale warning")
        batch(1,1)
        check(#chat==1 and c[1]==-1,"same player")
        batch(1,4)
        check(#chat==2 and chat[2]:find("Host",1,true),"different player")
        batch(5,1,4)
        check(#chat==3 and not chat[3]:find("Guest") and not chat[3]:find("Host"),"group")
        batch(5,0)
        check(#chat==3 and c[0]==-1,"silent AI")
        tick(45)
        batch(1,1)
        check(#chat==4 and chat[4]==personal,"expired")
        tick(6)
        c[4]=7
        toggle(true);toggle(true)
        check(#chat==5 and chat[5]==enabled,"enable once")
        batch(.25,0,1)
        check(c[4]==-1 and c[1]==-1 and #chat==5,"silent mass reset")
        batch(5,1)
        check(#chat==6 and chat[6]==randomOnly,"force before banned")
        c[4]=8;tick(29)
        check(c[4]==-1 and #chat==6,"shared reminder cooldown")
        c[1]=7;tick(1)
        check(#chat==7 and chat[7]==randomOnly,"reminder after 30s")
        tick(6);toggle(false)
        check(#chat==8 and chat[8]==disabled,"disable")
        tick(61)
        -- Five attempts per rolling minute, including setting changes.
        for i=1,5 do toggle(i%2==1);tick(5) end
        toggle(false)
        check(#chat==13 and db.Force=="0","minute cap")
        batch(5,1)
        check(#chat==13 and c[1]==-1,"chat limit never blocks slot reset")
        tick(31)
        check(#chat==13,"no catch-up")
        batch(1,1)
        check(#chat==14 and chat[14]==personal,"rolling window reopens")
        -- Simulated load from ten different clients for one minute.
        tick(61)
        local before=broadcast
        for p=6,15 do roles[p]=3;c[p]=-1 end
        for i=1,240 do
            c[6+(i%10)]=14
            tick(.25)
            check(broadcast-before==math.ceil(i/4),"broadcast rate")
        end
        tick(1)
        for p=6,15 do check(c[p]==-1,"all seats reset") end
        check(#chat<=19 and broadcast==before+61,"bounded burst with final batch")
        tick(61)
        local count=#chat
        deny=1;batch(1,1)
        check(#chat==count and c[1]==14,"no announcement on failure")
        deny=nil
        local send=Network.SendChat
        local attempts=0
        Network.SendChat=function()attempts=attempts+1;error("offline")end
        batch(1,1);batch(1,4)
        check(attempts==1 and c[1]==-1 and c[4]==-1,"chat error contained")
        Network.SendChat=send
        tick(61)
        Matchmaking.GetPlayerList=function()return {{playerID=1,playerName="[ENDCOLOR]Guest\nX"}} end
        batch(1,1)
        check(chat[#chat]:find("Guest X",1,true) and not chat[#chat]:sub(#prefix+1,-#ending-1):find("%["),"plain player name")
        tick(31)
        Matchmaking.GetPlayerList=function()return {{playerID=1,playerName=string.rep("x",280)}} end
        batch(1,1)
        check(not chat[#chat]:find("xxxxx",1,true),"long name fallback")
        for _,v in ipairs(chat) do check(v:sub(1,#prefix)==prefix and #v<=255,"complete prefix and length") end
        for _,line in ipairs(trace) do check(not line:find("check failed"),"no callback failure") end
        return
    end
    c[1]=14;steps(2);assert(c[1]==-1 and #chat==1 and chat[1]:find("Guest") and broadcast==1)
    steps(10);assert(writes==1 and #chat==1)
    guestReady=true;ready=true;connected=false;steps(10);assert(writes==1)
    connected=true;sameTeam=true;steps(8);assert(writes==1)
    sameTeam=false;steps(8)
    steps(65)
    assert(#chat==2 and chat[2]:find("Civ 14.",1,true))
    assert(c[4]==7 and c[0]==-1 and c[1]==-1 and c[5]==9 and writes==1 and broadcast==1)
    assert(launch()=="filtered" and not scope and seen=="CIVILIZATION_14" and starts==1 and ends==1)
    assert(forced==false)
    local n=launches
    invalid=true;launch();assert(not scope and not ready and launches==n and starts==1)
    invalid=false;ready=true;throw=true
    launch();assert(not scope and not ready and launches==n+1 and ends==2)
    throw=false
    ready=false;guestReady=false;steps(2)
    event(C.Open);C.Force.check(true);assert(db.Force=="1")
    for i=1,41 do event(C.Add);event(pick(1).Pick);event(C.Yes) end
    assert(C.Add.disabled and #C.Cards.list==42 and C.List.scroll>0)
    assert(C.Cards.list[42].Name.text=="Civ 41")
    event(C.Back)
    c[0]=42;c[1]=42;c[4]=42
    dispatch("leave");assert(not tick and C.Open.hidden)
    dispatch,launch=assert(loadstring(bridge))();refresh()
    event(C.Open);assert(C.Force.checked and #C.Cards.list==42)
    event(C.Cards.list[42].Remove);event(C.Yes)
    event(C.Cards.list[41].Remove);event(C.Yes);event(C.Back)
    ready=true;guestReady=true
    local w,b=writes,broadcast
    steps(65)
    assert(c[0]==-1 and c[1]==-1 and c[4]==-1 and c[5]==9 and chat[3]==enabled and chat[4]==randomOnly)
    assert(#chat==6 and chat[5]:find("Civ 00",1,true) and chat[6]:find("Civ 39",1,true))
    assert(writes==w+3 and broadcast==b+1)
    assert(launch()=="filtered" and not scope and starts==3 and ends==3)
    assert(seen:find("CIVILIZATION_39",1,true) and not seen:find("CIVILIZATION_40",1,true))
    -- No late lobby broadcast or cancellation, even for an allowed forced pick.
    n=launches;c[4]=42;w,b=writes,broadcast
    assert(launch()=="filtered" and forced and ready and launches==n+1)
    assert(writes==w and broadcast==b and c[4]==42)
    steps(5);assert(c[4]==-1)
    c[0]=42;c[1]=42;c[4]=42;deny=4;steps(2)
    assert(c[0]==42 and c[1]==42 and c[4]==42)
    deny=nil;steps(6);assert(c[4]==-1)
    event(C.Open);C.Force.check(false);event(C.Back)
    c[1]=14;w,b=writes,broadcast;n=launches
    assert(launch()=="filtered" and not forced and ready and launches==n+1)
    assert(c[1]==14 and writes==w and broadcast==b and seen:find("CIVILIZATION_14",1,true))
    c[1]=-1
    event(C.Open)
    for i=1,40 do event(C.Cards.list[1].Remove);event(C.Yes) end
    assert(not ready and broadcast==b+1)
    b=broadcast;ready=true;refresh()
    C.Force.check(true);event(C.Back)
    c[1]=28
    assert(launch()=="filtered" and forced and seen=="" and ready)
    assert(writes==w and broadcast==b and c[1]==28)
    local before=writes
    started=true;refresh();assert(C.Open.hidden and not tick and before==writes)
    started=false;refresh();assert(tick)
    dispatch("leave");entry.module.Supported=function() return 0 end
    refresh();assert(tick and C.OpenText.text:find("!",1,true))
    c[1]=28;steps(6);assert(c[1]==-1)
    n=launches;ready=true
    assert(launch()=="plain" and ready and launches==n+1 and not scope)
    host=false;tick(.2);assert(C.Open.hidden and not tick)
    assert(launch()=="plain" and starts==ends)
    for _,line in ipairs(trace) do assert(not line:find("check failed") and not line:find("Guest")) end
end
-- UTF-8 payloads include the markup, separators and continuation markers.
local header=prefix.."Забанены - "
local function checkSplit(names)
    local chat=trial("ru_RU",nil,names)
    assert(#chat==2 and chat[1]:sub(1,#header)==header)
    local separator=", …"..ending
    local continuation=prefix.."… "
    assert(chat[1]:sub(-#separator)==separator and chat[2]:sub(1,#continuation)==continuation)
    local first=chat[1]:sub(#header+1,-#separator-1)
    local second=chat[2]:sub(#continuation+1,-#ending-1)
    assert(first..", "..second==table.concat(names,", ")..".")
    return second
end
local mixed={"Англия","Бразилия","Вавилон","Венеция","Гунны","Инки","Испания","Китай",
             "Марокко","Монголия","Польша","Россия","Франция","Япония"}
assert(checkSplit(mixed):find("Франция",1,true)==1)
trial("ru_RU","muteTail",mixed)
local oversized=trial("ru_RU",nil,{"Аравия",string.rep("Б",140)})
assert(#oversized==2 and oversized[2]==prefix.."… (+1)."..ending)
local countOnly=trial("ru_RU",nil,{string.rep("А",140)})
assert(#countOnly==1 and countOnly[1]==prefix.."Запрещено наций — 1."..ending)
local exact={"Аравия","Б"..string.rep("x",255-#header-#ending-#"Аравия, Б.")}
local single=trial("ru_RU",nil,exact)
assert(#single==1 and #single[1]==255)
exact[2]=exact[2].."x"
checkSplit(exact)
trial("ru_RU");trial("en_US")
trial("ru_RU",true);trial("en_US",true)
trial("ru_RU","countdown");trial("en_US","countdown")
trial("ru_RU","mute");trial("en_US","mute")
trial("ru_RU","identity");trial("en_US","identity")
for _,lang in ipairs({"ru_RU","en_US"}) do
    trial(lang,"pitboss")
    for _,test in ipairs({"storage","session","reopen","partial","recover","late","sync"}) do trial(lang,test) end
    local names={}
    for i=0,38 do names[i+1]=string.format("Civ %02d",i) end
    trial(lang,"forceTail",names)
    trial(lang,"removeTail",names)
    trial(lang,"fullBudget",names)
    trial(lang,"lastSlot",names)
end
for _,line in ipairs(sentLines) do
    assert(#line<=255 and line:sub(1,#prefix)==prefix and line:sub(-#ending)==ending)
    assert(not line:sub(#color+1,-#ending-1):find("[%[%]]"),"unexpected markup inside message")
end
return "PASS RU/EN Pitboss, reserved summary and continuation, countdown, restart, cancellation, empty and long lists, chat, 10 clients, 240 picks, rolling budgets, failure handling, native launch scope, 43 choices in 22 rows, title, back, scroll, late picks, force without bans, random through countdown, preserved manual picks, forced random, banned slot resets, refusal, cleanup, migration, lobby-only fallback"

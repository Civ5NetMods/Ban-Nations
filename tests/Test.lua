local module=[====[@MODULE@]====]
local bridge=[====[@BRIDGE@
return cmlDispatch,cmlLaunch]====]
local function trial(lang,noticesOnly)
    local trace,chat,db={}, {}, {}
    local entry={enabled=true,state="ready",Lobby=true,base="lab/"}
    local key="__Civ5ModLoader_12b7b28e_4384_4337_bdca_855387c8b75e"
    PopupPriority={[key]={registry="lab",owner=key,status="done",items={BanNations=entry},order={{id="BanNations"}}}}
    print=function(s) trace[#trace+1]=s end
    local function noop() end
    local tick,dispatch,launch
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
    local timer={hidden=true,IsHidden=function(t)return t.hidden end,GetText=function(t)return t.text end}
    ContextPtr={LookUpControl=function(self,path)assert(path=="../CountdownButton");return timer end,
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
            if id>=0 then return {CivID=id,CivKey="CIVILIZATION_"..id,ShortName=string.format("Civ %02d",id),
                IconIndex=id,IconAtlas="C",LeaderIndex=id,LeaderAtlas="L",AIPlayable=1} end
        end
    end}
    Mouse={eLClick=1};KeyEvents={KeyDown=2,KeyUp=3};Keys={VK_ESCAPE=27}
    SlotStatus={SS_TAKEN=3,SS_COMPUTER=1,SS_OBSERVER=4,SS_OPEN=2};SlotClaim={SLOTCLAIM_RESERVED=1}
    GameDefines={MAX_MAJOR_CIVS=22}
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
            assert(scope);ends=ends+1;scope=false;return 1,2,2,0,0
        end}
    local roles={[0]=1,[1]=3,[4]=3,[5]=4}
    local c={[0]=-1,[1]=-1,[4]=7,[5]=9}
    Matchmaking={IsHost=function()return host end,GetLocalID=function()return 4 end,
        GetPlayerList=function()return {{playerID=1,playerName="Guest"},{playerID=4,playerName="Host"}} end}
    Matchmaking.LaunchMultiplayerGame=function() launches=launches+1;if throw then error("test",0) end;return scope and "filtered" or "plain" end
    Steam={GetPlayerSteamID=function(p)return {ID="guest"..p}end}
    PreGame={IsInternetGame=function()return true end,IsPrivateGame=function()error("privacy checked")end,
        GameStarted=function()return started end,IsHotSeatGame=function()return false end,GetGameOption=function()return false end,
        GetLoadWBScenario=function()return scenario end,GetLoadFileName=function()return saved and "map" or "" end,
        GetTeam=function(p)return sameTeam and 1 or p end,GetSlotStatus=function(p)return roles[p] or 2 end,GetSlotClaim=function()return 0 end,
        GetCivilization=function(p)return c[p] end,IsCivilizationKeyAvailable=function()return true end,
        IsReady=function(i)if i==1 then return guestReady else return ready end end,
        SetReady=function(i,v)assert(i==4);ready=v end,
        SetCivilization=function(p,id)
            assert(host and not saved and not started and p~=5)
            writes=writes+1
            if deny==p then return end
            c[p]=id
            if dirty then dispatch("refresh") end
        end}
    Network={IsPlayerConnected=function(i)return connected and i~=5 end,IsEveryoneConnected=function()return connected end,
        SendChat=function(v)chat[#chat+1]=v end,
        BroadcastPlayerInfo=function()broadcast=broadcast+1;dispatch("refresh")end}
    local function refresh() dispatch("refresh",{},{}); if trace[#trace] and trace[#trace]:find("failed") then error(trace[#trace]) end end
    local function steps(n)for i=1,n do assert(tick);tick(.2) end end
    dispatch,launch=assert(loadstring(bridge))()
    refresh();assert(not tick and C.Open.hidden)
    host=true;saved=true;refresh();assert(not tick and C.Open.hidden)
    saved=false;scenario=true;refresh();assert(not tick and C.Open.hidden)
    scenario=false;refresh()
    assert(tick and not C.Open.hidden and C.Open.x+156<=960 and C.Open.y==10 and C.HeaderFrame.height==716)
    ready=true;guestReady=true;steps(9);assert(writes==0 and launch()=='plain' and starts==0)
    ready=false;guestReady=false
    assert(C.OpenText.text==(lang=="ru_RU" and "Бан наций" or "Civ bans"))
    event(C.Open);assert(not C.Overlay.hidden and #C.Cards.list==0 and not C.Empty.hidden)
    local function pick(n)
        local row=C.Cards.list[math.ceil(n/2)]
        return row.Root.list[(n-1)%2+1]
    end
    assert(C.Heading.text==C.OpenText.text and not C.RulesBar.hidden and C.ChoicePanel.hidden)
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
    assert(C.Heading.text==C.OpenText.text and not C.RulesBar.hidden and C.ChoicePanel.hidden)
    assert(db.Bans=="CIVILIZATION_14" and C.Cards.list[1].Portrait.icon==14)
    event(C.Cards.list[1].Remove);event(C.No);assert(#C.Cards.list==1)
    event(C.Cards.list[1].Remove);event(C.Yes);assert(#C.Cards.list==0 and db.Bans=="")
    event(C.Add);event(pick(15).Pick);event(C.Yes)
    event(C.Add);assert(#C.Cards.list==21 and pick(42) and C.AvailableCount.text:find("42$"))
    assert(dispatch("input",KeyEvents.KeyDown,Keys.VK_ESCAPE) and not C.Overlay.hidden)
    event(C.Back);assert(C.Overlay.hidden)
    local prefix="[COLOR:158:173:184:255]Ban Nations system message:[ENDCOLOR] "
    local function localized(r,e) return lang=="ru_RU" and r or e end
    local randomOnly=prefix..localized("В лобби включен только случайный выбор наций.",
                                      "Only random civilizations are allowed in this lobby.")
    local enabled=prefix..localized("Хост включил обязательный случайный выбор наций.",
                                   "The host enabled random-only civilization selection.")
    local disabled=prefix..localized("Хост отключил обязательный случайный выбор наций.",
                                    "The host disabled random-only civilization selection.")
    local personal=prefix..localized("Игрок Guest выбрал запрещённую нацию — Civ 14. Восстановлен случайный выбор.",
                                    "Guest picked a banned civilization (Civ 14). Selection reset to Random.")
    if noticesOnly=="countdown" then
        local function display(value,dt)
            timer.hidden=value==nil
            timer.text=value and localized("Игра начинается через: ","Game Starts In: ")..value or ""
            tick(dt or .25)
        end
        local intro=prefix..localized("Игра начинается. Итоговый список банов — ","Game starting. Final ban list: ")
        ready=true;guestReady=true
        steps(18);assert(#chat==0) -- Ready without a real countdown.
        display(9);display(8,1);display(7,1);display(nil)
        steps(17);assert(#chat==0) -- Cancelled before the third second.
        display(9);display(8,1);display(7,1)
        event(C.Open);event(C.Add);event(pick(1).Pick);event(C.Yes);event(C.Back)
        assert(#chat==0)
        display(6,1)
        assert(#chat==1 and chat[1]==intro.."Civ 00, Civ 14.")
        refresh();display(6);display(5,1);display(1,4);assert(#chat==1)
        display(9);display(7,2);assert(#chat==1) -- Timer restarted without a hidden frame.
        display(6,1);assert(#chat==2)
        display(nil,7)
        display(9)
        connected=false;display(6,3);display(nil);connected=true
        assert(#chat==2)
        timer.GetText=nil
        display(9);display(7,2.75);assert(#chat==2)
        display(6,.25);assert(#chat==3)
        display(nil,61)
        timer.GetText=function(t)return t.text end
        event(C.Open);C.Force.check(true);event(C.Back)
        assert(#chat==4 and chat[4]==enabled)
        display(9);display(6,3);assert(#chat==4)
        display(4,2);assert(#chat==5 and chat[5]==intro.."Civ 00, Civ 14.")
        display(nil,61)
        event(C.Open)
        for i=1,40 do event(C.Add);event(pick(1).Pick);event(C.Yes) end
        event(C.Back)
        display(9);display(6,3)
        assert(#chat==6 and chat[6]:sub(1,#intro)==intro)
        display(6,.4375);assert(#chat==6)
        display(6,.0625);assert(#chat==7) -- Half a second, even between slot checks.
        display(2,4.75)
        event(C.Open);C.Force.check(false);event(C.Back)
        assert(#chat==7) -- Normal notices still wait five seconds after the second line.
        local text=chat[6]..chat[7]
        for i=0,41 do
            local _,count=text:gsub(string.format("Civ %02d",i),"")
            assert(count==1)
        end
        display(nil,61)
        display(9);display(6,3);display(nil,.25);steps(30);assert(#chat==8)
        event(C.Open)
        for i=1,42 do event(C.Cards.list[1].Remove);event(C.Yes) end
        event(C.Back)
        local empty=prefix..localized("Игра начинается. Забаненные нации отсутствуют.",
                                      "Game starting. No civilizations are banned.")
        display(9);display(7,2);assert(#chat==8)
        display(6,1);display(1,5);assert(#chat==9 and chat[9]==empty)
        display(nil,61)
        event(C.Open);C.Force.check(true);event(C.Back)
        assert(#chat==10 and chat[10]==enabled)
        display(nil,6);display(9);display(6,3);display(1,5)
        assert(#chat==11 and chat[11]==empty)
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
        check(chat[#chat]:find("Guest X",1,true) and not chat[#chat]:sub(#prefix+1):find("%["),"plain player name")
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
    assert(c[0]==-1 and c[1]==-1 and c[4]==-1 and c[5]==9 and #chat==3 and chat[2]==enabled and chat[3]==randomOnly)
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
trial("ru_RU");trial("en_US")
trial("ru_RU",true);trial("en_US",true)
trial("ru_RU","countdown");trial("en_US","countdown")
return "PASS RU/EN countdown, restart, cancellation, empty and long lists, chat, 10 clients, 240 picks, rolling budgets, failure handling, native launch scope, 43 choices in 22 rows, title, back, scroll, late picks, force without bans, random through countdown, preserved manual picks, forced random, banned slot resets, refusal, cleanup, migration, lobby-only fallback"

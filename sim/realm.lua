-- One timeline per town. The travelling calendar advances one day whenever
-- any town advances a day. Archived towns are immutable until opened again.
local Regions=require("sim.regions")
local D=require("sim.data")
local W=require("sim.world")
local C=require("sim.core")
local E=require("sim.work")
local L=require("sim.life")
local S=require("sim.story")
local V=require("sim.wards")
local floor,ceil,min,max,sqrt=math.floor,math.ceil,math.min,math.max,math.sqrt
local R={lands=Regions.lands,links=Regions.links,party_size=10}
local G
function R.engine(game) G=game end
function R.init(s)
    s.province=s.province or 1
    s.archives=s.archives or {}
    s.realm=s.realm or {seed=s.seed,day=s.day,history={},freight={},sequence=0,
        founded=1,age=1,manifest={},fame=0}
    s.chapterwork=s.chapterwork or {stage=0,years=0,healthy=0,received={},sent={},routes={},loads=0,travellers=0}
end
function R.town(s,id)
    if id==s.province then return s end
    return s.archives[id]
end
function R.name(s,id)
    if id==1 then return G.name(s.realm.seed) end
    return R.lands[id].name
end
function R.record(s,note,icon,from,to)
    local realm=s.realm
    local h=realm.history
    table.insert(h,1,{day=realm.day,note=note,icon=icon,from=from or s.province,to=to})
    if #h>72 then table.remove(h) end
end
function R.summary(s)
    local result={towns=0,living=0,pop=0,winters=0,healthy=0,stations=0,delivered=0,level={0,0,0,0,0,0},seals=0}
    for i=1,#R.lands do
        local town=R.town(s,i)
        if town then
            local p=town.chapterwork
            result.towns=result.towns+1
            if not town.over then result.living=result.living+1 end
            result.pop=result.pop+#town.people
            result.winters=result.winters+town.winters
            result.healthy=result.healthy+p.years
            result.delivered=result.delivered+p.loads
            if town.chartered then result.seals=result.seals+1 end
            for stage=1,p.stage do result.level[stage]=result.level[stage]+1 end
        end
    end
    return result
end
-- Distances are measured along open passes. A caravan may cross only inhabited
-- towns, except for its destination when bringing a founding or rescue party.
local neighbours={}
for i=1,#R.lands do neighbours[i]={} end
for _,pair in ipairs(R.links) do
    local a,b=unpack(pair)
    local f,g=R.lands[a],R.lands[b]
    local d=ceil(sqrt((f.x-g.x)^2+(f.y-g.y)^2)/3)
    neighbours[a][#neighbours[a]+1]={b,d}
    neighbours[b][#neighbours[b]+1]={a,d}
end
function R.route(s,to,origin)
    local from=origin or s.province
    if to==from then return 0,{from} end
    local dist,back,closed={[from]=0},{},{}
    for _=1,#R.lands do
        local k,best=nil,1e6
        for i=1,#R.lands do
            if not closed[i] and dist[i] and dist[i]<best then k=i;best=dist[i] end
        end
        if not k then return end
        if k==to then
            local path={k}
            while back[k] do k=back[k];table.insert(path,1,k) end
            return best,path
        end
        closed[k]=true
        for _,edge in ipairs(neighbours[k]) do
            local q=edge[1]
            local n=R.town(s,q)
            if (q==to or n and not n.over) and best+edge[2]<(dist[q] or 1e6) then
                dist[q]=best+edge[2]
                back[q]=k
            end
        end
    end
end
R.gates={
    {title="Near roads",seals=1},
    {title="River league",seals=3,healthy=22,delivered=6,level=2,count=2},
    {title="High passes",seals=6,healthy=124,delivered=28,level=3,count=4},
    {title="Ice roads",seals=9,healthy=405,delivered=72,level=4,count=6}
}
function R.requirements(s,id)
    local gate=R.gates[R.lands[id].ring]
    local req={}
    local function check(have,need,label)
        req[#req+1]={ok=have>=need,have=have,need=need,label=label}
    end
    if not gate or R.town(s,id) then return req end
    local m=R.summary(s)
    check(m.seals,gate.seals,"Valley charters")
    if gate.level then check(m.level[gate.level],gate.count,"Towns at chapter "..gate.level) end
    if gate.healthy then check(m.healthy,gate.healthy,"Prosperous years") end
    if gate.delivered then check(m.delivered,gate.delivered,"Cargoes delivered") end
    check(R.route(s,id) and 1 or 0,1,"An open pass")
    return req
end
function R.open(s,id)
    for _,row in ipairs(R.requirements(s,id)) do
        if not row.ok then return false,row.label.."  "..row.have.." / "..row.need end
    end
    return true
end
R.packs={
    {name="Homestead",role="Wild",alt="Soil",icon="bread",text="More food, logs and seed grain.",extra={bread=55,grain=28,log=36}},
    {name="Masons",role="Stone",alt="Craft",icon="brick",text="Start with masonry and machine parts.",extra={brick=52,steel=15,gear=4}},
    {name="Wintering",role="Wood",alt="Care",icon="coat",text="Fuel, medicine and sturdy winter gear.",extra={firewood=76,coat=6,herbs=12}}
}
local travelling={log=72,stone=39,firewood=70,tools=14,coat=10,plank=21,smoked=72,bread=78,herbs=6,ore=12,coin=150}
function R.fare(s,id,pack)
    local ring=max(1,R.lands[id].ring)
    local load,cost={},{}
    for k,n in pairs(travelling) do load[k]=n end
    for k,n in pairs(R.packs[pack or 1].extra) do load[k]=(load[k] or 0)+n end
    for k,n in pairs(load) do cost[k]=n end
    cost.cart=ring+1;cost.chart=ring+2;cost.canvas=4+ring
    cost.coin=cost.coin+180*ring*ring
    if ring>=2 then cost.boat=ring end
    if ring>=3 then cost.lantern=ring*5 end
    if ring>=4 then cost.clock=12;cost.lens=24 end
    return cost,load
end
function R.volunteers(s,pack)
    local kit=R.packs[pack or 1]
    local candidates={}
    for _,p in ipairs(s.people) do
        local age=C.age(s,p)
        if age>=18 and age<51 and p.health>=70 and p.sick<=0 and not p.away and not p.load and not p.course and
            (not p.parented or s.day-p.parented>=12*96) then
            local rank=(p.skill==kit.role and 43 or p.skill==kit.alt and 36 or 0)+p.practice*.27-age*.7
            candidates[#candidates+1]={p=p,rank=rank}
        end
    end
    table.sort(candidates,function(a,b) return a.rank>b.rank or a.rank==b.rank and a.p.id<b.p.id end)
    local list={}
    for i=1,min(R.party_size,#candidates) do list[i]=candidates[i].p end
    return list
end
-- This part of the check also runs against the frozen records of
-- potential rescuers. It never needs a town map or advances its clock.
local function muster(s,id,pack)
    local adults=0
    for _,p in ipairs(s.people) do
        if not p.away and C.adult(s,p) then adults=adults+1 end
    end
    if adults<22 then return false,"Adults at home   "..adults.." / 22" end
    local party=R.volunteers(s,pack)
    if #party<R.party_size then return false,"Available volunteers   "..#party.." / "..R.party_size end
    local paid,key,n=C.can(s,R.fare(s,id,pack))
    if not paid then return false,"Short "..n.." "..D.item[key].name:lower() end
    return true,"Road open",party
end
function R.rescuers(s)
    local info={}
    local selected
    for i=1,#R.lands do
        local town=s.archives[i]
        if town and not town.over then
            local ready,note=muster(town,s.province,1)
            local pack=1
            for k=2,#R.packs do
                if ready then break end
                if muster(town,s.province,k) then pack=k;ready=true end
            end
            info[i]={pack=pack,ready=ready,note=ready and (R.packs[pack].name.." party ready") or note}
            if not selected or ready and not info[selected].ready then selected=i end
        end
    end
    return selected,info
end
function R.can_found(s,id,pack)
    local target=R.town(s,id)
    if not R.lands[id] or target and not target.over then return false,"Already settled" end
    if s.over or s.event then return false,"The council is occupied" end
    local ok,note=R.open(s,id)
    if not ok then return false,note end
    if not target and not R.route(s,id) then return false,"Settle a neighbouring pass first" end
    if not target then
        if not s.tech.survey then return false,"Learn Cartography" end
        if W.count(s,"station")==0 then return false,"Build a freight yard" end
        if not s.chartered then return false,"Seal the local charter" end
    end
    return muster(s,id,pack)
end
-- Capture exactly one level. The old town's procedural map and the shared
-- campaign itself never appear inside another town's archive.
local function enter(s,other)
    local archive,realm=s.archives,s.realm
    local previous=G.localstate(s)
    archive[previous.province]=previous
    archive[other.province]=nil
    for key in pairs(s) do s[key]=nil end
    for k,v in pairs(other) do s[k]=v end
    s.archives,s.realm=archive,realm
    -- The town opens paused. Rebuild the shift once after all waiting
    -- shipments so workshop signs and guild plans use the delivered stock.
    if R.collect(s)>0 then E.assign(s) end
end
local function reopen(s,id)
    local state=G.localstate(s.archives[id])
    state.archives,state.realm=s.archives,s.realm
    return G.restore(state)
end
function R.visit(s,id)
    if s.event then return false,"Resolve the council decision first" end
    local destination=s.archives[id]
    if not destination then return false,"No other town there" end
    if destination.over then return false,"A relief party must reopen the town" end
    local town=reopen(s,id)
    enter(s,town)
    return true,s.name.."  ·  "..C.date(s)
end
local function camp(s,from)
    local spec=Regions.spec(s)
    s.people={};s.high=0;s.next_person=1
    for k in pairs(s.stock) do s.stock[k]=0 end
    s.joined=true;s.chapter=#S.chapters+1
    s.chartered=false
    s.heritage=min(28,from.winters+(from.heritage or 0))
    s.origin=from.province
    s.ideas=4;s.journal={};s.notice=0
    -- Pass down known work. Advanced local industries still require a grant
    -- and a practical demonstration by the new town.
    for k in pairs(from.tech) do
        local t=D.tech[k]
        if t and (not t.winters or t.winters<=min(5,s.heritage)) then s.tech[k]=true end
    end
    s.policy.arrivals=from.policy.arrivals
    s.policy.quiet=from.policy.quiet
    s.policy.family=from.policy.family
    local function add(kind)
        local key,score
        W.near(s,W.center,10,function(t)
            if W.allowed(s,kind,t.k) and not s.roads[t.k] then
                local d=W.distance(t.k,W.center)+((t.kind=="tree") and 3 or 0)
                if not score or d<score then key=t.k;score=d end
            end
        end)
        assert(key,"No camp site for "..kind)
        E.place(s,kind,key,true)
    end
    add("cabin")
    add(spec.gift)
    S.offers(s)
end
local personal={"kin","name","trait","outfit","practice","skill","health","coat","lifespan","learning","apprentice","lineage","parent_name","calling","trades","certificates","face","parent","grandparent","grandparent_name","generation","children","family_skill","origin"}
local function settle(s,other,party)
    local depart={}
    for _,p in ipairs(party) do
        depart[p.id]=true
        local q=C.add_person(other,22,p.kin)
        for _,key in ipairs(personal) do q[key]=p[key] end
        q.born=other.day-(s.day-p.born)
        q.from=s.name;q.arrival=other.day;q.origin=p.origin or s.name
        q.lineage=p.lineage or s.province.."-"..p.id
        q.k=W.center
    end
    for i=#s.people,1,-1 do
        if depart[s.people[i].id] then table.remove(s.people,i) end
    end
    other.over=nil;other.despair=0
    other.fed=1;other.warm=1;other.mood=max(other.mood,60)
    G.keepsakes.reconcile(s)
    C.house(other);E.assign(other);L.morale(other,true)
    C.house(s);E.assign(s);L.morale(s,true)
end
function R.found(s,id,pack)
    local ok,note,party=R.can_found(s,id,pack)
    if not ok then return false,note end
    local land=R.lands[id]
    local rescue=s.archives[id]~=nil
    local nextTown
    if rescue then
        nextTown=reopen(s,id)
        -- Earlier saves may have skipped the last ledger entry.
        L.close_season(nextTown)
    else
        local seed=(s.realm.seed*25173+id*13849+4713)%1000000
        nextTown=G.new(seed,land.region,s.mode,id)
        camp(nextTown,s)
    end
    local cost,load=R.fare(s,id,pack)
    assert(C.pay(s,cost,"found"))
    C.give(nextTown,load,"found")
    settle(s,nextTown,party)
    local text=party[1].name.." and nine others "..(rescue and "reopened " or "founded ")..nextTown.name.."."
    C.log(s,text,"chart",W.center)
    C.log(nextTown,text,"chart",W.center)
    R.record(s,text,"chart",s.province,id)
    if not rescue then s.realm.founded=s.realm.founded+1 end
    s.chapterwork.travellers=s.chapterwork.travellers+R.party_size
    enter(s,nextTown)
    if rescue and s.day>0 and s.day%24==0 then
        -- Finish the interrupted dawn once, with relief supplies and
        -- waiting freight on hand before standing orders spend silver.
        S.open_season(s)
        E.assign(s)
    end
    s.outlook=nil
    G.outlook.init(s)
    return true,text
end
-- A cart travels faster than a party on foot. Price it with the very
-- same live services as the route shown on the map.
function R.wagon(s,id)
    local days,path=R.route(s,id)
    if not days then return end
    local rate=1
    if W.active(s,nil,"port") then rate=rate*.79 end
    if W.active(s,nil,"station") then rate=rate*.8 end
    if s.map.count.milehouse then rate=rate*.7 end
    if s.realm.crossings and s.realm.crossings[1] then rate=rate*.88 end
    rate=rate*(1-V.power(s,nil,"quay",2))
    return max(2,ceil(days*rate)),path,rate
end
function R.trade_load(key)
    if key~="coin" then return ceil(80/D.item[key].price) end
end
function R.commercial(f)
    local minimum=R.trade_load(f.key)
    return minimum and f.n>=minimum
end
-- List potential senders from the recipient's point of view. No archive
-- needs to be opened or run to check the passes or outstanding manifest.
function R.partners(s)
    local due={}
    for _,f in ipairs(s.realm.freight) do
        if f.to==s.province and R.commercial(f) then
            due[f.from]=min(due[f.from] or f.due,f.due)
        end
    end
    local list,count={},0
    for id=1,#R.lands do
        local town=s.archives[id]
        if town then
            local loads=s.chapterwork.routes[id] or 0
            local open=not town.over and R.route(s,id)~=nil
            if loads>0 then count=count+1 end
            local rank=loads>0 and 3 or due[id] and 2 or open and 1 or 4
            list[#list+1]={id=id,loads=loads,due=due[id],open=open,rank=rank}
        end
    end
    table.sort(list,function(a,b)
        if a.rank==b.rank then return a.id<b.id end
        return a.rank<b.rank
    end)
    return list,count
end
-- Only suggest a load on the sender's live map. Prefer goods above
-- target, leave reserves alone and never suggest food, tools or fuel.
function R.suggest(s)
    local choice,best
    for _,key in ipairs({"stone","plank","brick","clay","wool","cloth","glass","paper","hide","flax","ore","log"}) do
        local need=R.trade_load(key)
        local room=C.spare(s,key)
        if room>=need then
            local extra=s.stock[key]-max(C.target(s,key),C.reserve(s,key))
            local score=extra>=need and 1+extra/need or room/(room+need)
            if not best or score>best then choice,best=key,score end
        end
    end
    return choice
end
function R.capacity(s,key)
    local cap=100
    if W.count(s,"station")>0 then cap=cap+75 end
    if W.count(s,"port")>0 then cap=cap+75 end
    if s.chapterwork.stage>=5 then cap=cap*2 end
    if key=="coin" then cap=cap*5 end
    return cap
end
-- An order is paid at departure. It exists solely in the travelling manifest
-- until its destination is open and the caravan is due. Imports do not count
-- as local production, grant knowledge or reset time at their source.
function R.freight(s,id,key,n)
    local target=s.archives[id]
    if not target or target.over then return false,"Choose a living town" end
    if s.event or s.over then return false,"Council busy" end
    if not D.item[key] or type(n)~="number" or n<1 or n~=floor(n) then return false,"Choose a load" end
    local days,_,rate=R.wagon(s,id)
    if not days then return false,"No open pass" end
    local fee=ceil((5+days*1.85+n*.091)*rate*(s.chapterwork.stage>=4 and .74 or 1))
    local cap=R.capacity(s,key)
    if n>cap then return false,"Capacity  "..cap.." per load",fee,days,cap end
    if #s.realm.freight>=60 then return false,"Collect waiting shipments",fee,days,cap end
    local busy=0
    for _,f in ipairs(s.realm.freight) do if f.from==s.province and f.due>s.realm.day then busy=busy+1 end end
    local limit=1+min(3,W.count(s,"station"))+W.count(s,"port")+(s.chapterwork.stage>=4 and 1 or 0)
    if s.realm.crossings and s.realm.crossings[3] then limit=limit+1 end
    if busy>=limit then return false,"All "..limit.." teams on the road",fee,days,cap end
    if s.stock[key]<n then return false,"Not enough "..D.item[key].name:lower(),fee,days,cap end
    if s.stock.coin<fee+(key=="coin" and n or 0) then return false,"Need silver for the team",fee,days,cap end
    return true,"Ready to load",fee,days,cap
end
function R.send(s,id,key,n)
    local ok,why,fee,days=R.freight(s,id,key,n)
    if not ok then return false,why end
    C.adjust(s,key,-n,"export");C.adjust(s,"coin",-fee,"export")
    local realm=s.realm
    realm.sequence=realm.sequence+1
    local f={serial=realm.sequence,from=s.province,to=id,key=key,n=n,sent=realm.day,due=realm.day+days}
    realm.freight[#realm.freight+1]=f
    local sent=s.chapterwork.sent
    sent[key]=(sent[key] or 0)+n
    local note=n.." "..D.item[key].name:lower().." for "..R.name(s,id)..". Arrival in "..days.." days."
    C.log(s,note,"cart")
    s.reassign=true
    return true,note
end
function R.collect(s)
    local realm=s.realm
    local count=0
    for i=#realm.freight,1,-1 do
        local f=realm.freight[i]
        if f.to==s.province and realm.day>=f.due then
            C.adjust(s,f.key,f.n,"import")
            table.remove(realm.freight,i)
            local p=s.chapterwork
            p.received[f.key]=(p.received[f.key] or 0)+f.n
            if R.commercial(f) then
                p.loads=p.loads+1;p.routes[f.from]=(p.routes[f.from] or 0)+1
            end
            local text=R.name(s,f.from).." delivered "..f.n.." "..D.item[f.key].name:lower().." to "..s.name.."."
            C.log(s,text,"cart",W.center)
            R.record(s,text,"cart",f.from,s.province)
            count=count+1
        end
    end
    if count>0 then
        s.reassign=true
        C.announce(s,count==1 and "Cargo arrived" or count.." shipments arrived","cart",true)
    end
    return count
end
function R.day(s)
    local r=s.realm
    r.day=r.day+1
    if not s.over and #r.freight>0 then R.collect(s) end
    local p=s.chapterwork
    if not s.over and #s.people>=28 and C.beds(s)>=#s.people and s.warm>=.99 and s.fed>=.99 and s.mood>=60 then
        p.healthy=p.healthy+1
    end
    if s.day%96==0 then
        if p.healthy>=75 then p.years=p.years+1 end
        p.healthy=0
    end
end
return R

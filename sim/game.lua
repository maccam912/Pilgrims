-- Headless and Defold use this same fixed-timestep simulation.
local D=require("sim.data")
local W=require("sim.world")
local C=require("sim.core")
local E=require("sim.work")
local L=require("sim.life")
local S=require("sim.story")
local Regions=require("sim.regions")
local Realm=require("sim.realm")
local G={data=D,core=C,world=W,work=E,life=L,story=S,regions=Regions,realm=Realm,version=1}
Realm.engine(G)
G.paths=require("sim.paths")
G.prosperity=require("sim.prosperity")
G.homes=require("sim.households")
G.keepsakes=require("sim.keepsakes")
G.almanac=require("sim.almanac")
G.training=require("sim.training")
G.projects=require("sim.projects")
G.orders=require("sim.orderbook")
G.supply=require("sim.supply")
G.workorders=require("sim.workorders")
G.crops=require("sim.crops")
G.outlook=require("sim.outlook")
G.commons=require("sim.commons")
G.accounts=require("sim.accounts")
G.hamlets=require("sim.hamlets")
G.crossing=require("sim.crossing")
local names={"Alderwick","Kestrel Ford","Briarhill","Greenweir","Loam","Westmere","Alder Falls","Kingswood","Mistwood",
    "Finch Hollow","Whitewater","Bellstone","Hearthglen","Ironwood","Larkspur","Driftwood","Stonehaven","Foxmere","Rook Hill","Greymill"}
function G.name(seed) return names[seed%#names+1] end
function G.new(seed,region,mode,province)
    seed=math.floor(seed or 7346)%1000000
    region=region or 1
    mode=mode or 2
    local s={schema=G.version,terrain_version=2,seed=seed,name=G.name(seed),region=region,mode=mode,rng=seed+21373,province=province or 1,
        roads={},buildings={},orders={},changes={},people={},next_person=1,stock={},limits={},made={},used={},spoiled=0,wear=0,
        day=0,tick=0,tick_count=0,history={},journal={},memorial={},notice=0,totals={},high=0,
        chapter=1,ideas=1,study=0,tech={},buff={tavern=0,bath=0,clinic=0},boons={},requests=0,
        winters=0,relics=0,ruins=0,deaths=0,births=0,built=0,harvested=0,mood=64,cheer=0,grief=0,despair=0,
        fed=1,warm=1,variety=2,fuel=0,
        policy={ration=2,heat=2,shift=2,reserve=30,builders=1,arrivals=true,family=true,quiet=false}}
    for _,id in ipairs(D.stock_order) do s.stock[id]=0 end
    local start={log=74,stone=31,firewood=49,ore=6,tools=8,herbs=5,hide=2,berries=18,roots=52,bread=40,smoked=32,coin=36}
    for id,n in pairs(start) do s.stock[id]=math.floor(n*D.modes[mode].stock*D.climates[region].start) end
    if s.province>1 then s.name=Regions.spec(s).name;s.region=Regions.spec(s).region end
    W.restore(s)
    E.place(s,"hall",W.center,true)
    E.place(s,"cabin",W.key(-2,0),true)
    E.place(s,"shed",W.key(0,-2),true)
    E.place(s,"gather",W.key(-3,1),true)
    E.place(s,"well",W.key(1,1),true)
    for x=-3,2 do s.roads[W.key(x,-1)]=true end
    for y=-2,2 do s.roads[W.key(-1,y)]=true end
    W.index(s)
    for i,age in ipairs({31,28,25,24,36,43,23,21,19,17,10,7}) do
        local p=C.add_person(s,age,i>10 and s.people[i-10].kin or nil)
        p.k=W.key((i%4)-2,math.floor((i-1)/4)-1)
        if i>10 then G.homes.child(s,p,s.people[i-10]);s.people[i-10].parented=p.born end
        if i<=4 then p.coat=96+21*i end
    end
    G.almanac.init(s)
    s.temp,s.sky,s.weather=C.weather(s)
    s.snowpack=C.snowcover(s)
    C.house(s); E.assign(s); L.morale(s); S.offers(s)
    C.log(s,"Twelve settlers have reached "..s.name..". Four still need shelter.","people",W.center)
    Realm.init(s)
    G.outlook.init(s)
    return s
end
function G.localstate(s)
    local out={}
    for k,v in pairs(s) do if k~="map" and k~="archives" and k~="realm" then out[k]=v end end
    return out
end
function G.pack(s)
    local out={}
    for k,v in pairs(s) do if k~="map" then out[k]=v end end
    return out
end
function G.restore(s)
    assert(s.schema==G.version,"Unknown village format")
    assert(s.people and s.buildings and s.stock,"Missing village records")
    for _,id in ipairs(D.stock_order) do s.stock[id]=s.stock[id] or 0 end
    Realm.init(s);G.commons.init(s)
    G.outlook.init(s)
    if not s.snowpack then s.snowpack=C.snowcover(s) end
    -- Rebuilding an existing season's effects is not a change in weather.
    -- Keep a pending reassignment, but never create one just by loading.
    local pending=s.reassign
    s.moodtarget=nil -- Calculated alongside the list of morale factors.
    W.restore(s);G.almanac.init(s)
    s.reassign=pending
    C.house(s);G.keepsakes.reconcile(s);E.resume(s);L.morale(s,true)
    G.training.reconcile(s)
    -- Older towns could fall at the thaw before the year's subtotal
    -- was settled. Close it while the town is still marked lost. This
    -- also covers towns first restored when a relief party arrives.
    if s.over and s.day>0 and s.day%D.year_length==0 and s.chapterwork.healthy>0 then
        G.prosperity.day(s)
    end
    return s
end
function G.step(s)
    if s.over or s.event then return false end
    E.tick(s)
    s.tick=s.tick+1; s.tick_count=s.tick_count+1
    if s.tick>=D.ticks then
        s.tick=0
        L.advance(s)
    end
    if s.research then C.finish_research(s) end
    if s.tick==0 then
        G.keepsakes.day(s)
        -- Credit due freight before the opening orders buy the same goods.
        -- A town's last day also advances the shared calendar.
        Realm.day(s)
        if not s.over then
            S.day(s);G.almanac.day(s)
            if #s.map.hamlets>0 then G.hamlets.day(s) end
        end
        if s.reassign then E.assign(s) end
    end
    return true
end
function G.warnings(s)
    local a={}
    local function add(id,note,action) a[#a+1]={icon=id,text=note,action=action} end
    local m=C.summary(s)
    if s.fed<.99 then add("food","People are hungry","outlook:1")
    elseif m.hungry>0 then add("food",m.hungry.." still hungry","outlook:1") end
    if s.warm<.99 then add("heat","Hearths are cold","outlook:2") end
    if C.beds(s)<#s.people then
        local b=S.charter.housing(s)
        local n=#s.people-C.beds(s)
        add("cabin",b and (b.staff>0 and "Building homes" or "Home needs crew") or n..(n==1 and " needs a bed" or " need beds"),
            b and "look:"..b.k or "browse:cabin")
    end
    if m.chilled>0 and s.warm>=.99 then add("heat",m.chilled.." still cold","care") end
    local tools,falling=G.outlook.low(s)
    if s.stock.tools<1 then add("tools","Out of tools","outlook:3") end
    if s.fed>=.99 and m.hungry==0 then
        local days=C.days(s)
        if days<1 then add("food","Under a day of food","outlook:1")
        elseif days<10 then add("food",C.units(math.floor(days),"day").." of food","outlook:1")
        elseif falling then add("food","Pantry shrinking","outlook:1") end
    end
    if s.warm>=.99 and s.stock.firewood<C.forecast(s,12) then add("heat","Short on firewood","outlook:2") end
    if tools and tools>0 then add("tools","Tools running low","outlook:3") end
    local risk=G.crops.losses(s)
    if risk>0 then add("grain",C.units(risk,"crop").." at risk","farms") end
    if m.sick>0 then add("heart",m.sick.." sick","care") end
    if s.mood<35 then add("heart","Morale is low","mood") end
    if s.commons then
        for i=1,#G.commons.offices do
            if s.commons[i].reason and G.commons.mode(s,i)~=1 then
                add("coin","Unfunded service","office:"..i);break
            end
        end
        if G.commons.shortfall(s)>0 then add("coin","Short on silver","service_year") end
    end
    return a
end
return G

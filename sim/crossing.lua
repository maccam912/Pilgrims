-- The high council's lantern relay. This is a turn-based journey with its own
-- supply clock. No village ages, trades or earns healthy years on caravan time.
local R=require("sim.realm")
local C=require("sim.core")
local W=require("sim.world")
local D=require("sim.data")
local H={}
local min,max,ceil,floor=math.min,math.max,math.ceil,math.floor
H.trips={
    {name="First circuit",stops=3,rank=2,limit=67,cost={bread=75,firewood=58,coat=11,chart=4,coin=240},
     merit="Caravans cross the passes 12% faster.",story="A child sends a candle in a jar. Can a party keep it burning all the way around three towns?"},
    {name="Letters from home",stops=6,rank=3,limit=102,cost={smoked=95,tools=28,cart=10,lantern=27,coin=780},
     merit="Local service wages fall by 12%.",story="Collect letters for families on the far side of the divide. Small fires mark each fork in the road."},
    {name="The night watch",stops=9,rank=4,limit=124,cost={salted=105,cloth=81,chart=45,lantern=56,coin=2400},
     merit="Every valley receives another freight team.",story="Signal fires have failed in the high passes. Carry a live flame through nine towns before the avalanche season."},
    {name="The Long Return",stops=13,rank=6,limit=148,cost={smoked=202,firewood=345,coat=98,clock=21,lantern=140,coin=6200},
     merit="Bring the first flame home. The winter roads will bear your colours.",story="The thirteenth chair is taken. For the first time, the roads can bring the scattered generations home."}
}
-- Local supplies are offers made to the party, never a withdrawal from a sleeping town.
local function gift(name,meals,fuel,time) return {name=name,meals=meals,fuel=fuel,time=time or 0} end
H.hosts={
    {"The first candle is still here. Every winter someone puts it on the sill for the last travellers.",gift("Bread for the road",18,0),gift("A guide from home",2,7,4)},
    {"Wood shavings curl in long ribbons from a bench. The youngest carpenter has made runners for the coach.",gift("Seasoned logs",0,21),gift("New runners",3,2,6)},
    {"The town has made a bathhouse of an old spring. Your team wakes rested and warm.",gift("Copper footwarmers",0,19),gift("Breakfast by the spring",10,6)},
    {"On the water each light has a twin. A ferryboat pulls up softly beneath the locks.",gift("Barrels of fish",21,0),gift("The night ferry",1,2,7)},
    {"The candles smell of summer fields. Beekeepers open their warm wax vaults.",gift("Honey cakes",16,3),gift("Long-burning wax",3,14)},
    {"Music echoes from the smithies. The hammer rhythm matches the hoofbeats of your pony.",gift("Banked coals",0,20),gift("A lighter axle",2,3,6)},
    {"A gold thread runs through the coats of all the children. A dyer presses a bundle of cloth into your arms.",gift("Quilted wraps",2,16),gift("A saffron stew",16,2)},
    {"The astronomer has found a narrow pass in the moonlight. The choice is yours.",gift("Star tables",3,0,7),gift("Camp at the lake",10,9)},
    {"A bell marks the falling tide. There is time for one more boat before the ice.",gift("Salt provisions",21,0),gift("A sheltered berth",6,11)},
    {"Students have spent a winter binding a volume of shortcuts. One page is still wet.",gift("Follow the sketches",1,2,7),gift("The students’ kitchen",16,3)},
    {"The wind cannot reach you in the cloister. Take what you need from the long benches.",gift("Hearth loaves",20,0),gift("Wind screens",0,19)},
    {"A bright orange rolls across the snow. The gardener laughs and takes you into a world of glass.",gift("A winter harvest",17,2),gift("Herbal tea",7,10)},
    {"For one hour light reaches the bottom of the valley. People line the mirror banks with lamps of their own.",gift("Sun-warmed stones",0,22),gift("Walk in daylight",3,0,7)}
}
H.paces={
    {name="Trail",time=1,meals=.81,fuel=.69},
    {name="Dash",time=.68,meals=1.27,fuel=.82},
    {name="Forage",time=1.32,meals=.29,fuel=.97},
    {name="Shelter",time=1.21,meals=1.18,fuel=.29}
}
local weather={
    {name="Clear",time=1,meals=1,fuel=.92},
    {name="Headwind",time=1.16,meals=1.21,fuel=1},
    {name="Drift ice",time=1.13,meals=1,fuel=1.25},
    {name="Sun on snow",time=.86,meals=.93,fuel=.83},
    {name="Hard frost",time=1,meals=1,fuel=1.59}
}
function H.record(s,i)
    return s.realm.crossings and s.realm.crossings[i]
end
function H.eligible(s,i,id)
    local t=R.town(s,id)
    if not t or t.over then return false end
    return t.chapterwork.stage>=H.trips[i].rank
end
function H.invited(s,i)
    local n=0
    for k=1,#R.lands do if H.eligible(s,i,k) then n=n+1 end end
    return n
end
function H.ready(s,i)
    local t=H.trips[i]
    if s.over or s.event then return false,"The town is occupied" end
    if not t or s.realm.journey then return false,"Finish the current journey" end
    if not H.eligible(s,i,s.province) then return false,"Reach civic chapter "..t.rank.." here" end
    local n=H.invited(s,i)
    if n<t.stops then return false,n.." / "..t.stops.." towns at chapter "..t.rank end
    local ok,k,n=C.can(s,t.cost)
    if not ok then return false,"Short "..n.." "..D.item[k].name:lower() end
    return true
end
function H.start(s,i)
    local ok,why=H.ready(s,i)
    if not ok then return false,why end
    local t=H.trips[i]
    C.pay(s,t.cost,"relay");s.reassign=true
    local origin=s.province
    local n=t.stops
    local run={trip=i,origin=origin,at=origin,route={origin},seen={[origin]=true},legs={},days=0,
        meals=34+2*n,fuel=26+2*n,waits=0,season=s.realm.day,
        seed=s.realm.seed+43*(s.realm.journeys or 0),pilgrims=H.invited(s,i)}
    s.realm.journey=run
    s.realm.journeys=(s.realm.journeys or 0)+1
    R.record(s,t.name.." sets out from "..s.name..".","lantern")
    return true
end
function H.home(q)
    return #q.route==H.trips[q.trip].stops
end
function H.leg(s,id,index)
    local q=s.realm.journey
    local pace=H.paces[index or 1]
    if not q or not pace or not R.lands[id] then return false,"Choose a road" end
    if q.pending then return false,"Meet the hosts first" end
    if H.home(q) then
        if id~=q.origin then return false,"Return to "..R.name(s,q.origin) end
    elseif q.seen[id] then return false,"Choose a new stop" end
    if not H.eligible(s,q.trip,id) then return false,"This town is not on the circuit" end
    local d,path=R.route(s,id,q.at)
    if not d then return false,"No open route" end
    local seed=W.noise(q.seed,q.at,id,11+q.days)
    local w=weather[1+floor(seed*#weather)%#weather]
    local frost=(R.lands[id].cold or 0)<-1 and 1.16 or 1
    local leg={from=q.at,to=id,path=path,method=index or 1,sky=w.name,
        days=ceil(d*w.time*pace.time),meals=ceil(d*w.meals*pace.meals),fuel=ceil(d*w.fuel*pace.fuel*frost)}
    if leg.meals>q.meals then return false,"Short "..(leg.meals-q.meals).." rations",leg end
    if leg.fuel>q.fuel then return false,"Short "..(leg.fuel-q.fuel).." fuel",leg end
    if leg.days+q.days>H.trips[q.trip].limit then return false,"Too late for this crossing",leg end
    return true,"Follow the trail",leg
end
function H.suggest(s)
    local q=s.realm.journey
    if not q then return s.province end
    if q.pending then return q.at end
    if H.home(q) then return q.origin end
    local nearest,score
    for id=1,#R.lands do
        if not q.seen[id] and H.eligible(s,q.trip,id) then
            local d=R.route(s,id,q.at)
            if d and (not score or d<score) then nearest,score=id,d end
        end
    end
    return nearest or q.at
end
function H.travel(s,id,method)
    local ok,why,leg=H.leg(s,id,method)
    if not ok then return false,why end
    local q=s.realm.journey
    q.legs[#q.legs+1]=leg
    q.days=q.days+leg.days
    q.meals=q.meals-leg.meals
    q.fuel=q.fuel-leg.fuel
    q.at=id
    q.route[#q.route+1]=id
    q.seen[id]=true
    if id==q.origin then
        local r=s.realm
        r.crossings=r.crossings or {}
        local prev=r.crossings[q.trip]
        if not prev or q.days<prev.days then r.crossings[q.trip]=q end
        r.lastcrossing=q
        r.journey=nil
        local homecoming
        if q.trip==#H.trips then
            local m=R.summary(s)
            -- Show this party's homecoming now. The council keeps the first
            -- return for the history book, independently of the best time.
            homecoming={day=r.day,people=m.pop,age=m.winters,days=q.days,name=R.name(s,id)}
            r.returned=r.returned or homecoming
        end
        R.record(s,H.trips[q.trip].name.." returned in "..q.days.." days.","lantern",id)
        return true,"home",homecoming
    end
    q.pending=true
    return true,"arrival"
end
function H.accept(s,i)
    local q=s.realm.journey
    if not q or not q.pending or (i~=1 and i~=2) then return false,"No offer" end
    local g=H.hosts[q.at][i+1]
    q.meals=q.meals+g.meals;q.fuel=q.fuel+g.fuel
    q.days=max(0,q.days-g.time)
    q.legs[#q.legs].gift=i
    q.pending=nil
    return true
end
function H.can_rest(s)
    local q=s.realm.journey
    if not q or q.pending then return false,"Choose a road first" end
    local t=H.trips[q.trip]
    if q.waits>=2 then return false,"No resupplies left" end
    if q.days+16>=t.limit then return false,"No time to resupply" end
    return true
end
function H.rest(s)
    local ok,why=H.can_rest(s)
    if not ok then return false,why end
    local q=s.realm.journey
    q.meals=q.meals+13;q.fuel=q.fuel+13;q.days=q.days+16;q.waits=q.waits+1
    return true,"Restocked in 16 days"
end
function H.retire(s)
    local q=s.realm.journey
    if not q then return false,"No party on the road" end
    R.record(s,H.trips[q.trip].name.." turned back at "..R.name(s,q.at)..".","cart",q.at)
    s.realm.journey=nil
    return true,"The party is safe at home"
end
return H

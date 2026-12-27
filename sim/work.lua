local D=require("sim.data")
local C=require("sim.core")
local W=require("sim.world")
local Regions=require("sim.regions")
local V=require("sim.wards")
local Almanac=require("sim.almanac")
local Commons=require("sim.commons")
local T=require("sim.training")
local Supply=require("sim.supply")
local Guild=require("sim.workorders")
local Crops=require("sim.crops")
local H=require("sim.hamlets")
local Keepsakes=require("sim.keepsakes")
local E={services={
    station={good="cart",days=48},lamp={good="lantern",days=24},port={good="boat",days=96}
}}
local floor,min,max,abs,ceil=math.floor,math.min,math.max,math.abs,math.ceil
local function countopen(s,id)
    local n=0
    for _,b in ipairs(s.buildings) do if b.type==id then n=n+1 end end
    return n
end
function E.available(s,id)
    local d=D.building[id]
    if not d or id=="hall" then return false,"Choose another structure" end
    if d.monument and d.monument~=s.province then return false,"This design belongs to another town" end
    if d.monument and s.chapterwork.stage<3 then return false,"Finish civic chapter three" end
    if d.tech and not s.tech[d.tech] then return false,"Learn "..D.tech[d.tech].name end
    if d.unique and countopen(s,id)>0 then return false,"Already in the village" end
    if id=="beacon" and s.relics<3 then return false,"Bring back three relics" end
    local ok,missing,n=C.can(s,d.cost)
    if not ok then return false,"Need "..C.amount(missing,n,true),missing end
    return true
end
function E.place(s,id,k,starter,crop)
    local d=D.building[id]
    if not starter then
        local ok,note=E.available(s,id)
        if not ok then return false,note end
        ok,note=W.allowed(s,id,k)
        if not ok then return false,note end
        C.pay(s,d.cost,"build")
    end
    local t=s.map.tiles[k]
    if id=="bridge" then
        -- Starter layouts may specify the row by a bank tile.
        k=W.span(s,k,starter).center
        t=s.map.tiles[k]
    end
    local b={type=id,k=k,staff=0,want=min(1,d.jobs),priority=false,recipe=1,done=starter or false,
        remaining=d.labor,work=d.labor,since=s.day,delivered=0,produced={},cycle=0}
    if id=="smith" then b.recipe=3 end
    if id=="hamlet" then H.start(b,assert(H.land.anchor(s,k,W))) end
    if id=="field" then
        b.crop=Crops.days[crop] and crop or "roots"
        b.next_crop=b.crop;b.sown=0;b.growth=0;b.harvest=0
    end
    if id=="orchard" then b.care=0; b.harvest=0 end
    if t.kind=="tree" or t.kind=="sapling" then
        b.clearing=t.kind; b.growth_before=t.grows
        b.work=b.work+1; b.remaining=b.work
    end
    b.had_road=s.roads[k]
    -- A pending building covers the old surface. Keep it intact until
    -- the crew finishes so either undo order restores the same ground.
    if not starter and (s.tracks[k] or 0)>0 then b.track_before=s.tracks[k] end
    if starter and s.lastPath then s.lastPath[k]=nil end
    s.roads[k]=nil
    if not t.wet then W.change(s,k,0) end
    s.buildings[#s.buildings+1]=b
    local plan=s.blueprint
    if plan and plan.id==id and (plan.k==k or d.unique) then s.blueprint=nil end
    W.index(s); s.reassign=true
    if not starter then
        C.log(s,d.name.." staked out.","build",k)
        C.fx(s,id=="bridge" and W.span(s,k).tiles[1] or k,"build",0)
    end
    return true,starter and "Built" or "Builders will start work",b
end
function E.remove(s,k)
    local b=s.map.build[k]
    if not b or b.type=="hall" or (b.type=="beacon" or D.building[b.type].monument) and b.done then return false,"This landmark must stay" end
    if b.type=="bridge" and b.done then return false,"Travellers rely on this crossing" end
    if b.type=="camp" and s.trip then return false,"Scouts are still away" end
    if b.type=="hamlet" then
        if b.journey then return false,"A loaded cart still needs this road" end
        H.release(s,b)
    end
    local d=D.building[b.type]
    for i,v in ipairs(s.buildings) do if v==b then table.remove(s.buildings,i); break end end
    for id,n in pairs(d.cost) do C.adjust(s,id,b.done and floor(n*.5) or n,"salvage") end
    if not b.done and b.clearing then W.change(s,k,b.growth_before or -1) end
    if b.had_road then s.roads[k]=b.had_road end
    if not b.done and b.track_before then s.tracks[k]=b.track_before end
    for _,p in ipairs(s.people) do
        if p.job==b.k then p.job=nil; p.progress=0 end
    end
    W.index(s); C.house(s); s.reassign=true
    C.log(s,(b.done and "Dismantled " or "Cancelled ")..d.name..".","build",k)
    return true,b.done and "Recovered half the materials" or "Materials returned"
end
function E.road(s,k,lay)
    if not not s.roads[k]==lay then return false,"Unchanged" end
    local ok,note=W.allowed(s,"road",k)
    if not ok then return false,note end
    if s.lastPath then s.lastPath[k]=nil end
    W.set_road(s,k,lay)
    W.index(s); s.reassign=true
    return true,lay and "Path laid" or "Path lifted"
end
local yields={tree={log=7},stone={stone=6},ore={ore=5},ruin={coin=18,tools=3}}
function E.gather_yield(kind) return yields[kind] end
local duration={tree=1.25,stone=1.86,ore=1.86,ruin=3.5,ridge=3.75}
function E.gather_days(kind) return duration[kind] end
local function unmark(s,k)
    for i,o in ipairs(s.orders) do if o.k==k then table.remove(s.orders,i); break end end
    s.map.queue[k]=nil
    s.reassign=true
end
-- The gather brush can check a whole stroke without assigning any workers.
function E.can_mark(s,k,on,pending)
    local t=s.map.tiles[k]
    if not t or not (yields[t.kind] or s.map.queue[k]) or s.map.build[k] then return false end
    if t.far and not s.map.far then return false,"Build a bridge to cross" end
    if s.map.queue[k] then
        if on then return false,"Already marked" end
        return true
    elseif on==false then return false,"No order" end
    local dependent=W.protected(s,k,pending)
    if dependent then return false,"Last outcrop for the "..D.building[dependent.type].name:lower() end
    return true
end
function E.mark(s,k,on)
    local ok,why=E.can_mark(s,k,on)
    if not ok then return false,why or "Mark a tree, rock or ruin" end
    local t=s.map.tiles[k]
    if s.map.queue[k] then
        if s.lastPath then s.lastPath[k]=nil end
        if t.kind=="ridge" then C.adjust(s,"tools",1,"paths") end
        unmark(s,k); return true,"Order cancelled"
    end
    local o={k=k,kind=t.kind,remaining=duration[t.kind]}
    s.orders[#s.orders+1]=o
    s.map.queue[k]=o; s.reassign=true
    return true,t.kind=="ruin" and "Search ordered" or "Harvest marked"
end
function E.staff(s,b,delta)
    if not b or not b.done then return false end
    b.want=C.clamp(b.want+delta,0,D.building[b.type].jobs)
    s.reassign=true
    return true
end
E.recipe=Supply.recipe
function E.progress(s,b)
    local r=E.recipe(s,b)
    return min(1,(b.batch or 0)/(r and r.days or 1.65))
end
function E.cycle(s,b)
    local d=D.building[b.type]
    if d.ward then
        b.recipe=3-b.recipe
        s.reassign=true
        return true,"Next season  ·  "..V.program(b,true).name
    end
    if b.type=="field" then
        local selected=Crops.prepare(s,b)[1]
        return Crops.choose(s,b,selected=="roots" and "grain" or selected=="grain" and "flax" or "roots")
    end
    if not d.recipes or #d.recipes<2 then return false end
    b.recipe=(b.recipe%#d.recipes)+1
    s.reassign=true
    return true,d.recipes[b.recipe].label
end
local function outputfull(s,id)
    local n=s.stock[id]+(s.map.cargo[id] or 0)
    if n>=C.target(s,id)-.01 then return true end
    if D.item[id].rot~=nil and C.food(s)>=C.foodcap(s) then return true end
    return false
end
E.field_status=Supply.field_status
-- A stock instruction can block work with a full depot. Report which
-- reserve could be changed and how much must remain free for one opening.
local function shortage(s,id,need)
    if s.stock[id]>=need then
        return D.item[id].name.." reserved",nil,id,need
    end
    return "Needs "..D.item[id].name:lower(),id
end
-- A joint recipe can keep its crew busy while one particular output is full.
-- The supply book asks about that output. Assignment asks about the whole job.
-- Return the missing item separately so signs can lead to its supply page.
function E.block(s,b,output)
    if not b.done then return end
    local id=b.type
    local d=D.building[id]
    if d.jobs==0 then return end
    -- A paid term survives the pause. The crew is only needed to renew it.
    if (d.ward or E.services[id]) and V.active(s,b) then
        return "Active for "..C.units(b.until_day-s.day,"day")
    end
    if b.want==0 then return "Paused" end
    if d.ward then
        if (b.quality or 0)<1 then return "Needs neighbours" end
        local cost=V.program(b,true).cost
        local ok,key=C.can(s,cost,true)
        if key=="firewood" and C.fuel_reserved(s,cost.firewood) then return "Home fuel reserved" end
        if not ok then return shortage(s,key,cost[key]) end
        return
    end
    if id=="field" or id=="orchard" then
        local state=E.field_status(s,b)
        if state then return state end
        local ripe=id=="field" and b.growth>=1 or id=="orchard" and s.day%96>=48
        local fruit=Crops.id(b)
        if ripe and outputfull(s,fruit) then
            return D.item[fruit].rot and C.food(s)>=C.foodcap(s) and "Food storage full" or "Stock target met"
        end
        return
    end
    local wait=Supply.weather_wait(s,b)
    if wait then return wait end
    if E.services[id] then
        local f=E.services[id]
        if C.spare(s,f.good)<1 then return shortage(s,f.good,1) end
    end
    if id=="college" then
        if (b.until_day or 0)>s.day then return "In session" end
        if C.spare(s,"folio")<1 then return shortage(s,"folio",1) end
    end
    if id=="bath" or id=="tavern" then
        local need=id=="bath" and "firewood" or "ale"
        if s.buff[id]>3 then return "Serving the village" end
        if id=="bath" and C.fuel_reserved(s,2) then return "Home fuel reserved" end
        if C.spare(s,need)<2 then return shortage(s,need,2) end
    end
    if id=="clinic" then
        if s.buff.clinic>3 then return "Patients resting" end
        if C.spare(s,"herbs")<1 then return shortage(s,"herbs",1) end
    end
    if d.terrain=="ore" or d.terrain=="stone" then
        if b.quality==0 then return "Rock exhausted" end
    end
    local r=E.recipe(s,b)
    if not r then return end
    local limited=next(r.out)~=nil
    for key in pairs(r.out) do
        if (not output or key==output) and (not outputfull(s,key) or s.map.ordersDue and H.demand(s,b.k,key)) then
            limited=false
        end
    end
    if limited then
        for key in pairs(r.out) do
            if (not output or key==output) and D.item[key].rot and s.stock[key]+(s.map.cargo[key] or 0)<C.target(s,key)-.01 then
                return "Food storage full"
            end
        end
        return "Stock target met"
    end
    if id=="forester" then
        local trees,empty=Supply.tree_options(s,b)
        if b.recipe==2 and #empty==0 then return "No planting space" end
        if b.recipe~=2 and #trees==0 and (b.recipe==3 or #empty==0) then return "Waiting for trees" end
    end
    if Supply.fuel_reserved(s,r) then return "Home fuel reserved" end
    local ok,missing=C.can(s,r.need,true)
    if not ok then return shortage(s,missing,r.need[missing]) end
    if r.need.ore and id~="smith" and s.stock.ore-r.need.ore<6 and
       s.stock.tools<min(C.target(s,"tools"),max(4,ceil(#s.people/6))) then
        for _,smith in ipairs(s.map.bytype.smith or {}) do
            if smith.want>0 then return "Iron held for tools" end
        end
    end
    if s.map.workorder then return Guild.blocks(s,b,r) end
end
-- The stock book should open on a good the crew can still deliver.
-- Keep the usual primary output for food forecasts and recipes.
function E.product(s,b)
    local id=Supply.first(s,b)
    if not id or not outputfull(s,id) then return id end
    local r=E.recipe(s,b)
    if r and not E.block(s,b) and E.block(s,b,id) then
        for _,key in ipairs(D.stock_order) do
            if r.out[key] and not E.block(s,b,key) then return key end
        end
    end
    return id
end
function E.rate(s,b,p)
    local speed=(s.stock.tools>=1 and 1 or .61)*(s.mood<27 and .83 or s.mood>82 and 1.09 or 1)
    if p then
        if p.trait==6 then speed=speed*1.12 end
        if p.sick>0 then speed=speed*.54 end
        if b.done then speed=speed*(1+T.level(p,D.roles[b.type])*.0031)
        elseif W.neighbour(s,p,"Stone") then speed=speed*1.26 end
        if p.health<52 then speed=speed*.74 end
    end
    local effect=s.map.era
    if effect then
        if not b.done then speed=speed*(effect.builders or 1)
        else
            speed=speed*(effect[b.type] or 1)
            if D.roles[b.type]=="Craft" then speed=speed*(effect.craft or 1) end
            if b.type=="school" or b.type=="college" then speed=speed*(effect.study or 1) end
        end
    end
    if b.done then
        if s.map.heirjobs then speed=speed*(s.map.heirjobs[b.k] or 1) end
        if s.province and s.province~=1 then speed=speed*Regions.rate(s,b) end
        if b.district then speed=speed*b.district end
        if b.type=="gather" or b.type=="hunt" or b.type=="fish" or b.type=="healer" or b.type=="quarry" or b.type=="mine" then
            speed=speed*(b.quality or 1)
        end
        if b.type=="fish" and C.season(s)==4 then speed=speed*(s.weather==9 and .26 or .59) end
        if b.type=="hunt" and C.season(s)==4 then speed=speed*1.19 end
        if b.type=="gather" and s.weather==6 then speed=speed*.61 end
        if s.tech.looms and (b.type=="tailor" or b.type=="weave") then speed=speed*1.45 end
        if b.type=="hives" and W.service(s,b.k,"orchard",4) then speed=speed*1.19 end
        if b.type=="mill" and s.weather==4 then speed=speed*1.38 end
        if s.boons.stream and b.type=="fish" then speed=speed*1.22 end
        if b.lit then speed=speed*(C.season(s)==4 and 1.18 or 1.08) end
        if W.count(s,"clocktower")>0 then speed=speed*1.11 end
        if b.type=="fish" and W.active(s,nil,"port") then speed=speed*1.3 end
        if s.boons.anvil and (b.type=="smith" or b.type=="mine") then speed=speed*1.25 end
    end
    if s.weather==9 and not s.map.count.sundial then speed=speed*.86 end
    return speed*(s.policy.shift==1 and .84 or s.policy.shift==3 and 1.19 or 1)
end
-- A load can be on the road while the next batch is already underway.
-- Rebuild the walking and supply indexes without changing that shift.
local function index_shift(s,resume)
    local m=s.map
    Keepsakes.index(s)
    m.cargo={}
    for _,p in ipairs(s.people) do
        if p.load then
            for key,n in pairs(p.load) do m.cargo[key]=(m.cargo[key] or 0)+n end
        end
    end
    H.refresh(s,resume)
end
function E.resume(s)
    -- A newly finished building may already have requested a new crew.
    -- Leave it for the same next tick as in an uninterrupted game.
    if s.reassign==nil then return E.assign(s) end
    for _,p in ipairs(s.people) do
        if (p.progress or 0)>0 then return E.assign(s) end
    end
    index_shift(s,true)
    Guild.prepare(s,true)
    -- Older saves cached "Paused" for paid terms and "Needs" for protected
    -- stock. Refresh those labels for Jobs without starting a new shift.
    for _,b in ipairs(s.buildings) do
        if b.wait and b.staff==0 and (b.wait=="Paused" or b.wait:find("^Needs ")) then
            local wait,_,reserved=E.block(s,b)
            if reserved or (E.services[b.type] or D.building[b.type].ward) and V.active(s,b) then
                b.wait=wait
            end
        end
    end
end
local function work_tile(s,b)
    return b.type=="bridge" and W.span(s,b.k).near or b.k
end
-- A crew on the opposite shore may have a long detour to a new site.
-- Estimate steps via the open crossings without pathfinding for every
-- candidate. Settlers already on a deck have to leave by a landing.
local function builder_distance(from,to,s)
    local m=s.map
    local far=m.tiles[to].far
    if m.bridges[from] then
        local span=W.span(s,from)
        local landing=far and span.far or span.near
        return abs(from-landing)+W.distance(landing,to)
    end
    if m.tiles[from].far==far then return W.distance(from,to) end
    local best=math.huge
    for _,bridge in ipairs(m.bytype.bridge) do
        local span=W.span(s,bridge.k)
        local entry,exit=span.near,span.far
        if not far then entry,exit=exit,entry end
        best=min(best,W.distance(from,entry)+#span.tiles+1+W.distance(exit,to))
    end
    return best
end
function E.assign(s)
    local free={}
    local m=s.map
    local promise=s.promise
    if promise and promise.ticks>=Keepsakes.books[promise.skill].days*D.ticks then promise=nil end
    for _,p in ipairs(s.people) do
        -- Bring unfinished work in earlier saves to the worker's site once.
        if (p.progress or 0)>0 then
            local b=m.build[p.job]
            if b and b.done then
                local r=E.recipe(s,b)
                b.batch=(b.batch or 0)+p.progress*(r and r.days or 1.65)
            end
            p.progress=0
        end
        if not p.away and C.adult(s,p) then free[#free+1]=p end
    end
    local function enlist(job,skill)
        if #free==0 then return false end
        local index,best=1,-1e6
        local hall=m.outlying[abs(job)]
        local b=m.build[job]
        local dest=b and work_tile(s,b) or abs(job)
        -- Choose once per opening. Only construction needs the map argument.
        local distance=m.far and b and not b.done and builder_distance or W.distance
        -- A student can't give themselves a lesson. When filling the first
        -- teaching post, use a non-student if one is still available.
        local first=b and b.done and b.staff==0 and (b.type=="school" or b.type=="college")
        local teacher=false
        for i,p in ipairs(free) do
            local level=skill and T.level(p,skill) or 0
            local score=(p.job==job and 88 or 0)+(level>0 and 44+level*.24 or 0)
                +(p.calling and (p.calling==skill and 211 or -179) or 0)
                +(hall and m.outlying[p.home]==hall and 102 or 0)
                +(promise and promise.maker==p.id and (promise.skill==skill and 990 or -810) or 0)
                -distance(p.k,dest,s)*.53-(p.sick>0 and 25 or 0)
            local available=first and not p.course or false
            if available and not teacher or available==teacher and score>best then
                best=score;index=i;teacher=available
            end
        end
        local p=table.remove(free,index)
        if p.job~=job then p.progress=0 end
        p.job=job
        return true
    end
    index_shift(s)
    local plan=Guild.prepare(s)
    local sites,priority,regular={},{},{}
    for _,b in ipairs(s.buildings) do
        b.staff=0
        if not b.done then
            sites[#sites+1]=b
        elseif D.building[b.type].jobs>0 then
            b.quality=W.survey(s,b.k,b.type)
            b.lit=W.active(s,b.k,"lamp") or nil
            b.district=V.boost(s,b)
            b.mentor=V.power(s,b.k,"lyceum",1)
            b.care_tools=V.power(s,b.k,"artificers",2)
            b.wait=E.block(s,b)
            if not b.wait then
                local list=b.priority and priority or regular
                list[#list+1]=b
            end
        end
    end
    table.sort(sites,function(a,b)
        if a.priority~=b.priority then return a.priority end
        return a.since<b.since or a.since==b.since and a.k<b.k
    end)
    local function fill(list)
        for n=1,3 do
            for _,b in ipairs(list) do
                if b.staff<n and b.want>=n and enlist(b.k,D.roles[b.type]) then b.staff=b.staff+1 end
            end
        end
    end
    fill(priority)
    local function builder()
        for _,b in ipairs(sites) do
            if b.staff<(D.building[b.type].monument and 8 or b.type=="beacon" and 6 or 3) and enlist(b.k) then b.staff=b.staff+1;return true end
        end
        for _,o in ipairs(s.orders) do
            if not o.worker and enlist(-o.k) then o.worker=true;return true end
        end
    end
    for _,o in ipairs(s.orders) do o.worker=nil end
    if #sites>0 or #s.orders>0 then
        for _=1,s.policy.builders do
            if not builder() then break end
        end
    end
    -- Give the open order one hand at each ready link, after the player's
    -- stars and reserved builders. Keep most of the village in normal rotation.
    if plan then
        local left=ceil(#free/3)
        for _,b in ipairs(plan.posts) do
            if left<=0 then break end
            if not b.wait and b.staff==0 and enlist(b.k,D.roles[b.type]) then
                b.staff=1;left=left-1
            end
        end
    end
    fill(regular)
    while #free>0 and builder() do end
    for _,p in ipairs(free) do p.job=nil; p.progress=0 end
    Commons.assign(s,free)
    s.reassign=false
end

local function finish_build(s,b)
    if s.lastPath then s.lastPath[b.k]=nil end
    b.track_before=nil
    b.done=true; b.remaining=0; b.since=s.day; b.staff=0
    if b.clearing=="tree" then C.adjust(s,"log",3,"production") end
    b.clearing=nil; b.growth_before=nil
    W.index(s); C.house(s,b); s.reassign=true
    C.log(s,D.building[b.type].name.." finished.","build",b.k)
    C.fx(s,b.k,"ready",1)
    s.built=s.built+1
    if b.type=="beacon" then s.victory=true end
end
local function haul(s,p,k,load)
    p.drop=W.depot(s,k); p.load=load; p.loadsite=k
    p.freight=next(load)~=nil and W.active(s,k,"station") or nil
    for id,n in pairs(load) do
        s.map.cargo[id]=(s.map.cargo[id] or 0)+n
        local b=s.map.build[k]
        if b then b.produced[id]=(b.produced[id] or 0)+n end
        C.fx(s,k,id,n)
    end
end
local function deliver(s,p)
    C.give(s,p.load,"production")
    local load=s.map.ordersDue and H.collect(s,p.loadsite,p.load) or p.load
    if s.workorder then Guild.collect(s,load) end
    if s.almanac.front then Almanac.collect(s,load) end
    local b=s.map.build[p.loadsite]
    if b then b.delivered=b.delivered+1 end
    for id,n in pairs(p.load) do s.map.cargo[id]=max(0,(s.map.cargo[id] or 0)-n) end
    p.drop=nil; p.load=nil; p.loadsite=nil;p.freight=nil
end
local function cut(s,b)
    local trees,empty=Supply.tree_options(s,b)
    local speed=s.map.count.greentower and 2 or 1
    local n=0
    if b.recipe~=2 and #trees>0 then
        local k=trees[W.rand(s,#trees)]
        local days=(s.boons.cedar and 21 or 28)/(1+V.power(s,b.k,"woodward",1))
        W.change(s,k,b.recipe==1 and s.day+ceil(days/speed) or 0)
        n=b.recipe==1 and 6 or 8
    end
    if b.recipe~=3 and #empty>0 and (b.recipe==2 or n==0 or #trees<12) then
        for i=1,min(#empty,b.recipe==2 and 3 or 1) do
            local k=table.remove(empty,W.rand(s,#empty))
            W.change(s,k,s.day+ceil((s.boons.cedar and 15 or 22)/speed))
        end
    end
    return n>0 and {log=n} or {}
end
local function process(s,p,b)
    local wait=E.block(s,b)
    if wait then b.wait=wait;s.reassign=true;return false end
    local d=D.building[b.type]
    local r=E.recipe(s,b)
    local load={}
    if d.ward then
        local plan=V.program(b,true)
        C.pay(s,plan.cost,"works:"..b.type)
        b.active_program=b.recipe
        b.until_day=s.day+24
        if b.type=="lyceum" and b.recipe==1 then C.knowledge(s,2*V.level(b)) end
        s.reassign=true
        C.fx(s,b.k,"ready",1)
    elseif r then
        C.pay(s,r.need,"works:"..b.type)
        if b.type=="forester" then load=cut(s,b)
        else
            for id,n in pairs(r.out) do
                if not outputfull(s,id) or H.demand(s,b.k,id) then
                    load[id]=n+(s.map.patrons and H.extra(s,b,id) or 0)
                end
            end
        end
    elseif E.services[b.type] then
        local f=E.services[b.type]
        C.adjust(s,f.good,-1,"works:"..b.type)
        b.until_day=s.day+f.days;s.reassign=true
        C.fx(s,b.k,f.good,1)
    elseif d.service=="teach" then
        C.adjust(s,"folio",-1,"works:"..b.type);b.until_day=s.day+6;s.reassign=true
        C.knowledge(s,1.65);C.fx(s,b.k,"book",1)
        for _,q in ipairs(s.people) do
            if C.adult(s,q) then q.practice=min(100,q.practice+1.1)
            elseif q.practice<96 then q.practice=min(96,q.practice+4) end
        end
        T.teach(s,b,p)
    elseif d.service=="study" then
        C.knowledge(s,.19)
        C.fx(s,b.k,"book",1)
        for _,q in ipairs(s.people) do
            if q.practice<75 and not C.adult(s,q) then q.practice=min(75,q.practice+1.2) end
        end
        T.teach(s,b,p)
    elseif d.service=="ale" then
        C.adjust(s,"ale",-2,"works:tavern"); s.buff.tavern=s.buff.tavern+6
        C.fx(s,b.k,"heart",1)
    elseif d.service=="bath" then
        C.adjust(s,"firewood",-2,"works:bath"); s.buff.bath=s.buff.bath+6
        C.fx(s,b.k,"heart",1)
    elseif d.service=="heal" then
        C.adjust(s,"herbs",-1,"works:clinic"); s.buff.clinic=s.buff.clinic+6
        for _,q in ipairs(s.people) do if q.sick>0 then q.sick=max(0,q.sick-3);q.health=min(100,q.health+8);if q.sick==0 then q.treated=nil end end end
        C.fx(s,b.k,"heart",1)
    end
    b.cycle=b.cycle+1
    haul(s,p,b.k,load)
    return true
end
local function farm(s,p,b,work)
    if E.field_status(s,b) then return end
    if b.type=="field" and b.sown<1 then
        b.sown=min(1,b.sown+work/6.5)
        if b.sown==1 then s.reassign=true; C.fx(s,b.k,b.crop,0) end
    elseif b.type=="orchard" and s.day%96<48 then
        b.care=min(9,b.care+work)
        if b.care==9 then s.reassign=true end
    else
        local id=b.type=="orchard" and "apple" or b.crop
        if outputfull(s,id) then
            b.wait=D.item[id].rot and C.food(s)>=C.foodcap(s) and "Food storage full" or "Stock target met"
            s.reassign=true
            return
        end
        if not b.yield then b.yield=Crops.estimate(s,b) end
        local batch=floor(b.harvest*5+.0001)
        b.harvest=min(1,b.harvest+work/7.2)
        local n=floor(b.harvest*5+.0001)
        if n>batch then
            haul(s,p,b.k,{[id]=floor(b.yield*n/5)-floor(b.yield*batch/5)})
            if n==5 then b.harvest=1; s.reassign=true; Crops.note(s,b,"picked") end
        end
    end
end
function E.fields(s)
    for _,b in ipairs(s.buildings) do
        if b.done and (b.type=="field" or b.type=="orchard") then
            if s.day%96==0 then
                Crops.spring(b)
            elseif s.day%96==72 then
                if b.harvest<1 and Crops.started(b) then Crops.note(s,b,"frost") end
            elseif b.type=="field" and b.sown==1 and b.growth<1 and s.day%96<72 then
                local rate=s.temp<0 and 0 or s.temp<5 and .56 or 1
                if s.weather==6 and not s.map.count.dyehouse and not W.service(s,b.k,"well") and V.power(s,b.k,"grange",1)==0 then b.dry=(b.dry or 0)+1; rate=.86 end
                if s.weather==11 and not s.map.count.vaultedspring then rate=rate*.3;b.dry=(b.dry or 0)+1 end
                if s.weather==1 then rate=1.17 end
                local days=Crops.days[b.crop]
                b.growth=min(1,b.growth+rate/days)
                if b.growth>=1 then Crops.note(s,b,"ready") end
            end
        end
    end
end
local function relax(s,p)
    if not p.wander or s.day*12+s.tick>=p.pause_until then
        local home=p.home>0 and p.home or W.center
        local x,y=W.xy(home)
        local k=W.key(x+W.rand(s,7)-4,y+W.rand(s,7)-4)
        local t=s.map.tiles[k]
        if not t or t.wet or t.far~=s.map.tiles[home].far or t.kind then k=home end
        if not C.adult(s,p) and s.day%3==0 and W.count(s,"school")>0 then
            local dist=18
            for _,b in ipairs(s.map.bytype.school) do
                local d=W.distance(home,b.k)
                if d<dist and b.want>0 then dist=d;k=b.k end
            end
        end
        p.wander=k; p.pause_until=s.day*12+s.tick+W.rand(s,13)+6
    end
    W.walk(s,p,p.wander,true)
end
local function gather_resource(s,p,o)
    if W.walk(s,p,o.k) then
        o.remaining=o.remaining-E.rate(s,o,p)/12
        if o.remaining<=0 and s.map.queue[o.k]==o then
            local k=o.k
            unmark(s,k)
            if o.kind~="ridge" then W.change(s,k,0) end
            if o.pave then
                W.set_road(s,k,true)
                W.index(s)
                C.fx(s,k,"path",1)
            end
            if o.kind=="ruin" then
                C.knowledge(s,3);s.ruins=s.ruins+1
                C.log(s,"An old trail marker concealed a cache. Gained tools, silver and 3 knowledge.","book",k)
            end
            if o.kind~="ridge" then
                haul(s,p,k,yields[o.kind])
                s.harvested=s.harvested+1
            end
        end
        return true
    end
end
function E.tick(s)
    if s.reassign then E.assign(s) end
    -- A woodcutter can clear another walker's next tile during this
    -- shift. Capture all the starting positions before costs change.
    for _,p in ipairs(s.people) do
        if not p.away then
            p.stepFrom=p.k
            p.px,p.py=W.position(s,p)
        end
    end
    for _,p in ipairs(s.people) do
        if not p.away then
            local working=false
            local wear=1
            if p.drop then
                if W.walk(s,p,p.drop) then deliver(s,p) end
            elseif p.duty then
                Commons.work(s,p)
            elseif not p.job then
                relax(s,p)
            elseif p.job<0 then
                local o=s.map.queue[-p.job]
                if o then working=gather_resource(s,p,o) else s.reassign=true end
            else
                local b=s.map.build[p.job]
                if not b then s.reassign=true
                else
                    if W.walk(s,p,work_tile(s,b)) then
                        local work=E.rate(s,b,p)/12
                        if not b.done then
                            working=true
                            b.remaining=b.remaining-work*(1+.45*(s.benefits and s.benefits.raise or 0))
                            if b.remaining<=0 then finish_build(s,b) end
                        elseif not b.wait and b.staff>0 then
                            working=true
                            if b.type=="field" or b.type=="orchard" then farm(s,p,b,work)
                            else
                                local r=E.recipe(s,b)
                                -- Work belongs to the site. Keep worker-days when storage
                                -- fills, a shift changes, or another worker finishes a load.
                                local duration=r and r.days or 1.65
                                b.batch=(b.batch or 0)+work
                                if b.batch>=duration then
                                    if process(s,p,b) then b.batch=b.batch-duration
                                    else b.batch=max(duration,b.batch-work) end
                                end
                            end
                            local skill=D.roles[b.type]
                            local promise=s.promise
                            if promise and promise.maker==p.id and promise.skill==skill then
                                promise.ticks=min(promise.ticks+1,Keepsakes.books[skill].days*D.ticks)
                            end
                            wear=1-(b.care_tools or 0)
                            work=work*(1+(b.mentor or 0))*(1+.85*(s.benefits and s.benefits.learn or 0))
                            if W.neighbour(s,p,"Food") then work=work*1.45 end
                            T.work(s,p,skill,work)
                        end
                    end
                end
            end
            if working then s.wear=s.wear+wear*(W.neighbour(s,p,"Craft") and .75 or 1) end
        end
    end
end
return E

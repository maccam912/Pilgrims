-- A hall serves a place, not a global multiplier. Each season of service costs
-- goods and a steward's time. Membership is rebuilt only when a hall changes.
local V={keys={"hearthcourt","woodward","grange","quay","artificers","lyceum"}}
local defs={}
local D
local function program(name,cost,base,step,text,targets)
    local types={}
    for k in (targets or ""):gmatch("[^ ]+") do types[k]=true end
    return {name=name,cost=cost,base=base,step=step,text=text,targets=types}
end
function V.register(data,def,group)
    D=data
    local function hall(key,name,tech,cost,labor,role,desc,near,count,labels,p1,p2,col)
        local d={needed=count,near=near,labels=labels,programs={p1,p2},color=col}
        defs[key]=d
        local extra={ward=true,tech=tech,radius=7,store=key=="quay" or key=="grange"}
        def(key,name,0,0,0,labor,1,"Steward",desc,extra)
        D.building[key].cost=cost;D.roles[key]=role
    end
    group("Districts",V.keys)
    hall("hearthcourt","Hearth hall","guilds",{plank=19,stone=22,coin=50},17,"Care",
        "Serve two homes and a well within seven tiles. Choose shared fires or nursing. Space district halls ten tiles apart.",
        {cabin=1,house=1,rowhouse=1,hall=1},2,"homes",
        program("Shared fires",{plank=2,firewood=6},23,8,"Nearby homes need %d%% less fuel."),
        program("Visiting nurses",{herbs=3,cloth=1},48,11,"The chance of illness at nearby homes drops by %d%%."),"ED9664")
    hall("woodward","Rangers’ lodge","guilds",{log=35,tools=6,coin=65},16,"Wild",
        "Protect a wood of 24 trees and two forest workplaces within seven tiles. Choose timber or wildlife.",
        {forester=1,hunt=1,gather=1,healer=1,sawyer=1},2,"forest works",
        program("Coppicing",{tools=1,log=4},26,9,"Foresters and sawmills work %d%% faster. Cut trees regrow sooner.","forester sawyer"),
        program("Game reserve",{grain=5,herbs=1},36,12,"Hunters, gatherers and herbalists work %d%% faster.","hunt gather healer"),"75D492")
    hall("grange","Grange","masonry",{brick=25,plank=22,coin=75},21,"Soil",
        "A farm depot serving three plots, hives or folds within seven tiles. Choose irrigation or winter fodder.",
        {field=1,orchard=1,fold=1,hives=1,garden=1},3,"farms",
        program("Irrigation",{barrel=2,tools=1},21,9,"Fields and orchards yield %d%% more. Dry spells no longer harm nearby crops."),
        program("Winter fodder",{roots=18,plank=2},37,10,"Folds and bees work %d%% faster. Folds need no grain in winter.","hives fold"),"EABE45")
    hall("quay","Quay office","brining",{brick=27,plank=19,barrel=6,coin=120},21,"Food",
        "Place on the bank near two river works. A depot for the boats. Choose better fishing or cheaper caravans.",
        {fish=1,sawyer=1,papermill=1,port=1,boatyard=1,preserve=1,saltpan=1},2,"river works",
        program("Net mending",{canvas=2,tools=1},28,9,"Piers, salt pans and preserving houses work %d%% faster.","fish saltpan preserve"),
        program("Boat convoy",{boat=1},24,8,"All outbound freight is %d%% quicker. Local boatyards gain the same bonus.","boatyard"),"76CBEE")
    D.building.quay.terrain="bank"
    hall("artificers","Iron guild","mechanics",{brick=33,steel=18,gear=5,coin=190},26,"Craft",
        "Place near three mines or workshops. Choose faster extraction or lasting tools for nearby workers.",
        {mine=1,quarry=1,copperpit=1,crystalpit=1,steelworks=1,smith=1,kiln=1,gearworks=1,claypit=1,brickworks=1,cartwright=1},3,"heavy works",
        program("Ore sorting",{coal=7,steel=3},33,12,"Pits, mines, quarries, brick and steel works run %d%% faster.","quarry mine copperpit crystalpit claypit brickworks steelworks"),
        program("Edge grinding",{steel=2,stone=4},50,14,"All jobs in the district put %d%% less wear on tools."),"F58B70")
    hall("lyceum","Lyceum","writing",{brick=38,folio=12,canvas=8,coin=230},29,"Care",
        "Two teaching or precision workshops make a district. Train apprentices or encourage fine instrument making.",
        {school=1,college=1,binder=1,surveyor=1,optic=1,clockmaker=1,lanternwright=1,inkshop=1,gearworks=1},2,"studios",
        program("Apprentices",{folio=2,ink=2},76,24,"Workers in the district gain practice %d%% faster. The town gains knowledge."),
        program("Fine instruments",{glass=3,gear=1},35,12,"Clocks, lenses, charts, lanterns and gears are made %d%% faster.","clockmaker optic surveyor lanternwright gearworks"),"DC9BDD")
end
function V.spec(id) return defs[id] end
function V.level(b) return b.level or 1 end
function V.radius(b) return 6+V.level(b) end
function V.active(s,b) return b.done and (b.until_day or 0)>s.day end
function V.program(b,next)
    return defs[b.type].programs[(not next and b.active_program) or b.recipe]
end
function V.bonus(b,p)
    return p.base+p.step*(V.level(b)-1)
end
function V.detail(b,selection)
    local p=defs[b.type].programs[selection or b.recipe]
    return p.text:format(V.bonus(b,p))
end
-- Opening a service is automatic, so only stock above the reserve is
-- available. Improvements are explicit purchases and use the whole store.
function V.shortfall(s,p,C)
    local ok,id,n=C.can(s,p.cost,true)
    if ok then return end
    local name=D.item[id].name
    local keep=C.work_reserve(s,id)
    local free=math.max(0,math.floor(s.stock[id]-keep))
    local home=id=="firewood" and C.fuel_reserved(s,p.cost[id])
    local label=home and keep==C.home_reserve(s) and " for homes" or " reserved"
    local details=keep>0 and name.." · "..free.." free · "..keep..label or nil
    -- Offer a reserve adjustment only when that alone can free this input.
    local reserved=not home and s.stock[id]>=p.cost[id] and id or nil
    return name.." · "..n.." short",details,home,reserved
end
function V.status(s,b,C)
    if not b.done then return "Building" end
    -- The current term is paid for even if the next one is paused.
    if V.active(s,b) then
        local time=C.units(b.until_day-s.day,"day").." left"
        if b.want==0 then return time.." · Renewal off" end
        return V.program(b).name.." · "..time
    end
    if b.want==0 then return "Service paused" end
    if b.quality and b.quality<1 then return "Needs neighbours" end
    local short,_,home,reserved=V.shortfall(s,V.program(b,true),C)
    if home then return "Home fuel reserved" end
    if reserved then return D.item[reserved].name.." reserved" end
    if short then return short end
    return b.staff==0 and "Needs a steward" or "Opening"
end
function V.index(s,W)
    local m=s.map
    local halls={}
    for _,b in ipairs(s.buildings) do if defs[b.type] then halls[#halls+1]=b end end
    m.halls=halls;m.wards={}
    for _,b in ipairs(halls) do
        if b.done then
            local r=V.radius(b)
            for _,q in ipairs(s.buildings) do
                if q.k~=b.k and W.within(b.k,q.k,r) then
                    local slot=m.wards[q.k] or {}
                    slot[#slot+1]=b
                    m.wards[q.k]=slot
                end
            end
        end
    end
end
function V.spaced(s,k,W)
    for _,a in ipairs(s.map.halls) do
        if k~=a.k and W.within(k,a.k,9.999) then return false end
    end
    return true
end
function V.survey(s,k,id,W)
    if not V.spaced(s,k,W) then return 0,"Leave ten tiles between district halls" end
    local spec=defs[id]
    local n,trees,well=0,0,false
    local hall=s.map.build[k]
    local r=hall and V.radius(hall) or 7
    for _,b in ipairs(s.buildings) do
        if b.done and W.within(b.k,k,r) then
            if spec.near[b.type] then n=n+1 end
            if b.type=="well" then well=true end
        end
    end
    local ready=n>=spec.needed
    local text=n.." / "..spec.needed.." "..spec.labels
    if id=="hearthcourt" then
        ready=ready and well
        text=text..(well and " · Well" or " · Needs a well")
    elseif id=="woodward" then
        W.near(s,k,r,function(t)
            if t.kind=="tree" and k~=t.k then trees=trees+1 end
        end)
        ready=ready and trees>=24
        text=text.." · "..trees.." / 24 trees"
    end
    return ready and 1 or .5,text
end
function V.power(s,k,id,selection)
    local list=(not k and s.map.halls) or s.map.wards[k]
    if not list then return 0 end
    local best=0
    for _,b in ipairs(list) do
        if b.type==id and b.active_program==selection and V.active(s,b) then
            local p=V.program(b)
            best=math.max(best,V.bonus(b,p))
        end
    end
    return best*.01
end
function V.boost(s,b)
    local nearby=s.map.wards[b.k]
    if not nearby then return end
    local best=0
    for _,hall in ipairs(nearby) do
        if V.active(s,hall) then
            local p=V.program(hall)
            if p.targets[b.type] then best=math.max(best,V.bonus(hall,p)) end
        end
    end
    return 1+best*.01
end
local price={{brick=48,plank=26,cart=3,coin=320},{brick=96,gear=12,glass=24,clock=3,coin=1320}}
local sessions={9,48}
function V.upgrade(s,b,C,W,apply)
    local level=V.level(b)
    local cost=price[level]
    if not cost then return false,"Fully improved" end
    local n=sessions[level]
    if (b.cycle or 0)<n then return false,"Serve "..n.." seasons",cost,n end
    local ok,key,count=C.can(s,cost)
    if not ok then return false,"Need "..C.amount(key,count),cost,n end
    if apply then
        C.pay(s,cost,"districts")
        b.level=level+1
        W.index(s);s.reassign=true
        C.log(s,D.building[b.type].name.." now serves a radius of "..V.radius(b).." tiles.","build",b.k)
    end
    return true,"Improve to level "..(level+1),cost,n
end
function V.count(s,level,onlyActive)
    local n=0
    for _,b in ipairs(s.map.halls) do
        if b.done and V.level(b)>=(level or 1) and (not onlyActive or V.active(s,b)) then n=n+1 end
    end
    return n
end
return V

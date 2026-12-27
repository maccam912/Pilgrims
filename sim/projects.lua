local D=require("sim.data")
local C=require("sim.core")
local W=require("sim.world")
local R=require("sim.realm")
local V=require("sim.wards")
local Q=require("sim.commons")
local T=require("sim.training")
local Orders=require("sim.orderbook")
local Story=require("sim.story")
local P={stories=require("sim.chronicles")}
P.years={2,8,22,48,82,120}
P.grants={85,370,1460,3900,8140,14500}
P.ideas={0,28,98,255,420,815}
P.reward={
    "Seal a charter. Set standing trade orders and fund the commons.",
    "A training fund helps workers learn a new trade 25% faster.",
    "The town may now build its own landmark.",
    "A permanent relay crew adds a caravan slot and lowers freight costs.",
    "Caravans can carry twice as much. Merchants bring a larger purse.",
    "This town takes its seat at the high council."
}
local function count(t)
    local n=0
    for _ in pairs(t) do n=n+1 end
    return n
end
local function buildings(s,check)
    local n=0
    for _,b in ipairs(s.buildings) do
        if b.done and check(b,D.building[b.type]) then n=n+1 end
    end
    return n
end
local function trees(s)
    local seen={}
    for _,b in ipairs(s.map.bytype.woodward or {}) do
        W.near(s,b.k,V.radius(b),function(t) if t.kind=="tree" then seen[t.k]=true end end)
    end
    return count(seen)
end
local function watch(s)
    local all=0
    local n=buildings(s,function(b)
        all=all+1
        return b.type=="watch" or W.service(s,b.k,"watch")
    end)
    return math.floor(100*n/math.max(1,all))
end
local metrics={
    charter={"Home charter","scroll",function(s) return s.chartered and 1 or 0 end,"The town council keeps the list of founding milestones."},
    healed={"Treatments given","tonic",function(s) return s.chapterwork.healed or 0 end,"Sick residents take a tonic from stores, or herbs if no tonic is left. Each illness counts once, even without an infirmary."},
    grown={"Coming of age","people",function(s) return s.chapterwork.grown or 0 end,"Children join the workforce at twelve. For births, keep a bed free, homes warm, 12 days of food and morale of at least 53."},
    occupants={"Residents","people",function(s) return #s.people end,"Keep beds free for families and visitors. Check Births and Visitors in Village policies."},
    neighbours={"Trading partners","cart",function(s) return count(s.chapterwork.routes) end,"Each partner must send this town one shipment of goods worth at least 80 silver. Smaller loads do not add up. Gifts of silver do not count."},
    departures={"Volunteer settlers","chart",function(s) return s.chapterwork.travellers end,"Send founding or relief parties to another land."},
    seals={"Charters on the road","scroll",function(s) return R.summary(s).seals end,"A town seals a charter in its first local chapter."},
    relics={"Trail relics","compass",function(s) return s.relics end,"The six trails from the expedition camp each have one relic."},
    mastery={"Skilled adults","people",function(s) return T.count(s) end,"A worker with 67 or more practice counts as skilled. Training allows paid lessons and free job preferences."},
    mastersCare={"Care masters","healer",function(s) return T.count(s,"Care") end,"Reach 67 practice in Care. Enrol workers for lessons or keep them teaching, healing or binding books."},
    mastersCraft={"Craft masters","tools",function(s) return T.count(s,"Craft") end,"Reach 67 practice in Craft. Enrol workers for lessons or employ tailors, weavers, smiths and glassmakers."},
    mastersFood={"Food masters","bread",function(s) return T.count(s,"Food") end,"Reach 67 practice in Food. Enrol workers for lessons or keep mills, bakeries, breweries and smokehouses busy."},
    roads={"Path tiles","path",function(s) return count(s.roads) end,"Busy ground becomes a path on its own. To reach more of the valley, preview a route from the hall. Only finished tiles count."},
    trees={"Protected trees","fir1",trees,"Count each mature tree within the radius of a rangers’ lodge once. Establish new woodland districts for more space."},
    sites={"Site workshops","crystal",function(s) return buildings(s,function(_,d) return d.site end) end,"Build on named deposits using the Sites tab of the map."},
    far={"Far bank buildings","bridge",function(s) return buildings(s,function(b) return s.map.tiles[b.k].far and b.type~="bridge" end) end,"Connect a bridge and build on the opposite shore."},
    outpost={"Distant depots","shed",function(s) return buildings(s,function(b,d) return d.store and W.distance(W.center,b.k)>=16 end) end,"Place granaries, markets, storehouses or other depots at least 16 walking tiles from the hall."},
    lit={"Lit workplaces","lamp",function(s) return buildings(s,function(b,d) return d.jobs>0 and W.active(s,b.k,"lamp") end) end,"Keep lanterns in stock and place lamplighters’ halls near workplaces."},
    ice={"Ice cellars","barn",function(s) return s.tech.icehouse and 1 or 0 end,"Research Ice cellars to improve food storage."},
    tempering={"Tempering","smith",function(s) return s.tech.tempering and 1 or 0 end,"Research Tempering to extend tool life."},
    districts3={"Level 3 districts","hearthcourt",function(s) return V.count(s,3) end,"Serve 48 seasons and buy both improvements at each of these district halls."},
    pollinated={"Pollinated orchards","hives",function(s) return buildings(s,function(b) return b.type=="orchard" and W.service(s,b.k,"hives",4) end) end,"Build hives within four tiles of each orchard."},
    watered={"Watered plots","well",function(s) return buildings(s,function(b) return (b.type=="field" or b.type=="orchard") and W.service(s,b.k,"well") end) end,"Place a well within five tiles of each orchard or field."},
    watch={"Watch coverage (%)","watch",watch,"Count the percentage of buildings within eight tiles of a watchtower. Include the towers themselves."},
    mead={"Mead breweries","brewery",function(s) return buildings(s,function(b) return b.type=="brewery" and b.recipe==2 and b.want>0 end) end,"Set an open brewery to brew mead from honey."},
    fisheries={"Open fisheries","fish",function(s)
        return buildings(s,function(b) return b.type=="fish" and b.want>0 and W.survey(s,b.k,"fish")>=1 end)
    end,"Each fishing pier needs its own stretch of river with no other working pier within four tiles."},
    insulated={"Insulated beds","rowhouse",function(s) return W.count(s,"house")*6+W.count(s,"rowhouse")*8 end,"Stone houses and brick terraces protect residents from wind."},
    fuelStock={"Stored firewood","firewood",function(s) return math.floor(s.stock.firewood) end,"Stock the hearths. Storehouses and markets add room for fuel."},
    foodDays={"Days of food","food",function(s) return math.floor(C.days(s)) end,"Add granaries and ice cellars. Food days use your current ration."},
    pantry={"Pantry variety","food",function(s)
        local n=0
        for _,id in ipairs(D.food) do if s.stock[id]>=12 then n=n+1 end end
        return n
    end,"Stock at least twelve servings of each different edible good at once."}
}
P.metrics=metrics
local function goal(s,g)
    local kind,id,need=unpack(g,1,3)
    local name,icon,info,n
    if kind=="build" then
        name=D.building[id].name;icon=id;n=W.count(s,id)
        info=C.building_description(s,id)
    elseif kind=="hall" then
        name=D.building[id].name.." level";icon=id;n=0
        for _,hall in ipairs(s.map.bytype[id] or {}) do
            if hall.cycle>0 then n=math.max(n,V.level(hall)) end
        end
        info="Run a season at this district hall. For higher levels, tap Services and improve it after 9 or 48 seasons."
    elseif kind=="make" or kind=="send" then
        icon=id;name=D.item[id].name..(kind=="make" and " made" or " sent")
        n=math.floor((kind=="make" and s.totals or s.chapterwork.sent)[id] or 0)
        info=kind=="make" and D.item[id].desc.." Imports do not count." or "Send this good to other towns from Lantern Roads. Every unit sent counts."
    else
        local m=assert(metrics[kind],kind)
        name,icon,info,n=m[1],m[2],m[4],m[3](s)
    end
    return {key=id,kind=kind,label=name,icon=icon,n=n,need=need,ok=n>=need,info=info}
end
function P.chapter(s,stage)
    local n=stage or s.chapterwork.stage+1
    return P.stories[s.province][n],n
end
function P.conditions(s,stage)
    local t,n=P.chapter(s,stage)
    if not t then return {} end
    local years=s.chapterwork.years
    local out={{label="Prosperous years",icon="sun",n=years,need=P.years[n],ok=years>=P.years[n],kind="years",
        info="Each year needs 75 days with 28 or more people, enough beds, food and fuel, and morale of 60 or more. This year has "..s.chapterwork.healthy.." good days."}}
    if n==4 then out[#out+1]=goal(s,{"build",D.monuments[s.province],1}) end
    for _,g in ipairs(t.goals) do out[#out+1]=goal(s,g) end
    return out
end
-- A full store can pause local production years before a chapter's
-- lifetime total is met. Draft a sale only for the current grant and
-- never replace an existing trade instruction or manual target.
function P.sale(s,n,id)
    if n~=s.chapterwork.stage+1 or not Orders.open(s) or s.limits[id] then return end
    local t=P.chapter(s,n)
    if not t then return end
    local r=Orders.read(s,id)
    if r.mode~=1 or Orders.surplus(s,id)<1 then return end
    r.line=math.max(r.keep,t.goods[id] or 0,math.ceil(C.target(s,id)/2))
    if s.stock[id]<r.line+1 then return end
    for _,k in ipairs(Story.wares(s)) do
        if k==id then
            r.mode=3;r.volume=4
            return r
        end
    end
end
function P.ready(s,n,rows)
    local t,stage=P.chapter(s,n)
    if not t then return false,"All six chapters complete" end
    if s.over then return false,"Reopen the town first" end
    if stage<=s.chapterwork.stage then return false,"Chapter complete" end
    if stage>s.chapterwork.stage+1 then return false,"Finish chapter "..(s.chapterwork.stage+1) end
    for i,r in ipairs(rows or P.conditions(s,stage)) do
        if not r.ok then return false,r.label.."   "..r.n.." / "..r.need,i end
    end
    local ok,id,num=C.can(s,t.goods)
    if not ok then return false,"Short "..C.amount(id,num),nil,id end
    if s.ideas<P.ideas[stage] then return false,"Need "..(P.ideas[stage]-s.ideas).." more knowledge",nil,"knowledge" end
    if s.stock.coin<P.grants[stage] then
        return false,"Need "..math.ceil(P.grants[stage]-s.stock.coin).." more silver",nil,"coin"
    end
    return true,"Ready for council"
end
function P.complete(s,stage)
    local t,n=P.chapter(s,stage)
    local ok,why=P.ready(s,n)
    if not ok then return false,why end
    C.pay(s,t.goods,"projects")
    C.adjust(s,"coin",-P.grants[n],"projects");s.ideas=s.ideas-P.ideas[n]
    s.chapterwork.stage=n;s.chartered=true
    Q.init(s)
    s.chapterwork.dates=s.chapterwork.dates or {}
    s.chapterwork.dates[n]=s.day
    s.realm.fame=s.realm.fame+n
    local note=s.name.." completed "..t.name.."."
    C.log(s,note,t.icon,W.center)
    R.record(s,note,t.icon)
    s.reassign=true
    return true,note
end
return P

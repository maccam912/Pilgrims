-- Each chapter checks the same quantities the player sees in the book.
local C=require("sim.core")
local D=require("sim.data")
local W=require("sim.world")
local M={}

local function goal(name,icon,read,need,action,label)
    return {name=name,icon=icon,read=read,need=need,action=action,label=label}
end
local function building(id)
    local g=goal(D.building[id].name,id,function(s) return W.count(s,id) end,1)
    g.site=id
    return g
end
local function made(id,n)
    return goal(D.item[id].name,id,function(s) return s.totals[id] or 0 end,n,"supply:"..id,"Supply")
end
local function population(s) return #s.people end
local function residents(n)
    return goal("Residents","people",population,n,"policy","Arrivals")
end
local function winters(n)
    return goal("Winters","snow",function(s) return s.winters end,n,"calendar","Calendar")
end
local function far(s)
    for _,b in ipairs(s.buildings) do
        if b.done and s.map.tiles[b.k].far then return 1 end
    end
    return 0
end
local function target(g,s)
    return type(g.need)=="function" and g.need(s) or g.need
end
local function chapter(tip,name,text,ideas,silver,icon,goals,any)
    local function pass(s)
        for _,g in ipairs(goals) do
            local ready=g.read(s)>=target(g,s)
            if any and ready then return true end
            if not any and not ready then return false end
        end
        return not any
    end
    return {tip=tip,name=name,text=text,pass=pass,ideas=ideas,silver=silver,icon=icon,goals=goals,any=any}
end
local beds=goal("Beds","cabin",C.beds,population)
local relic=goal("Relics","compass",function(s) return s.relics end,1,"trails","Expeditions")
local crossing=goal("Far bank buildings","bridge",far,1)
local beacon=goal("Great beacon","beacon",function(s) return s.victory and 1 or 0 end,1)
M.chapters={
    chapter("House every settler","A roof for each","Each log cabin has four beds. Choose a spot near the hall, then let the builders finish.",1,5,"cabin",{beds}),
    chapter("Open a fishing pier or lodge","Beyond the berry patch","Gatherers rest in winter. Put a fishing pier on the riverbank or a hunting lodge near trees.",1,6,"fish",{building("fish"),building("hunt")},true),
    chapter("Split firewood","Kindling","Build and staff a woodcutter. It takes two logs to deliver a load of ten firewood.",2,7,"cutter",{made("firewood",10)}),
    chapter("Store 90 food and 80 firewood","The winter store","Have both stocks ready at dawn. Add fishers for food and keep logs coming to the woodcutter.",2,9,"barn",{
        goal("Food","food",C.food,90,"outlook:1","Food forecast"),
        goal("Firewood","firewood",function(s) return s.stock.firewood end,80,"outlook:2","Heat forecast")}),
    chapter("Keep a living forest","A lasting wood","Build a forester by a stand of trees. Leave it on Thin & plant for renewable logs.",2,10,"forester",{building("forester")}),
    chapter("Make tools and coats","Warm hands","A smithy can forge tools from ore and logs. A tailor can sew coats from hides. Only local deliveries count.",2,10,"tailor",{made("tools",2),made("coat",3)}),
    chapter("Last through winter","The first thaw","Reach the second spring. Use winter to cut stone, tend fires and plan your first crops.",3,15,"house",{winters(1)}),
    chapter("Bring in a harvest","Furrow and sheaf","A staffed field sows and reaps itself. Grow apples in an orchard. Any one of these local harvests counts.",3,14,"field",{made("roots",55),made("grain",40),made("flax",30),made("apple",40)},true),
    chapter("Welcome 18 settlers","A busy square","Build a market and leave spare beds for new families. Visitors need room to stay.",4,24,"market",{building("market"),residents(18)}),
    chapter("Link both banks","A way across","A sawmill supplies planks. Place a bridge in the channel and finish a building across the water.",4,20,"bridge",{crossing}),
    chapter("Craft bread or cloth","Work of many hands","Mill grain and bake the flour, or weave wool or flax into cloth. Only local deliveries count.",4,25,"mill",{made("bread",70),made("cloth",24)},true),
    chapter("Bring home a relic","Over the pass","Learn Trail maps, raise a trail camp and send two settlers in search of a lost relic.",4,30,"camp",{relic}),
    chapter("Reach 30 in good spirits","Where we belong","Keep spare beds for visitors. A tavern, a chapel or hot baths can lift spirits.",5,30,"tavern",{residents(30),goal("Morale","heart",function(s) return s.mood end,76,"mood","Morale")}),
    chapter("Complete 8 requests","Known on the road","Build a trading post and fill caravan requests. New offers arrive at the start of each season.",5,42,"trade",{building("trade"),goal("Requests","scroll",function(s) return s.requests end,8,"requests","Requests")}),
    chapter("Study 15 discoveries","A shared inheritance","Staff a school, search ruins, trade and complete journeys. Only finished studies count.",5,50,"school",{goal("Discoveries","book",C.techs,15,"knowledge","Knowledge")}),
    chapter("Raise the beacon","The fire on the hill","Bring back three relics from different trails. Learn Signal fires and raise the great beacon across the river.",6,85,"beacon",{beacon}),
    chapter("Shelter 55 through 8 winters","A town takes root","Keep a bed for everyone, including new arrivals, to seal the valley charter.",10,125,"hall",{winters(8),residents(55),beds})
}

-- A planned home is a useful destination, but never counts as shelter.
local function site(s,id)
    for _,b in ipairs(s.buildings) do
        if not b.done and b.type==id then return b end
    end
end
function M.housing(s,spare)
    local missing=#s.people+(spare or 0)-C.beds(s)
    local active,idle,pending=nil,nil,0
    for _,b in ipairs(s.buildings) do
        local n=D.building[b.type].beds
        if n and not b.done then
            if b.staff>0 then
                active=active or b
                missing=missing-n
            else idle=idle or b;pending=pending+n end
        end
    end
    if missing<=0 then return active end
    if missing<=pending then return idle end
end

-- Both the founding charter and the later civic goals use this crossing.
function M.crossing(s)
    if not s.map.far then
        local b=site(s,"bridge")
        if b then return "look:"..b.k,"View site",b end
        return "browse:bridge",D.building.bridge.name
    end
    for _,b in ipairs(s.buildings) do
        if not b.done and s.map.tiles[b.k].far then return "look:"..b.k,"View site",b end
    end
    return "far_bank","Build across"
end
function M.first_span(s)
    local pin=s.blueprint
    if pin and pin.id=="bridge" and W.allowed(s,"bridge",pin.k) then return pin.k end
    -- Sawmills and piers often occupy the bank opposite the hall. Prefer
    -- nearby open banks so that the two ends are visible in the preview.
    local best,score
    for y=-8,8 do
        local span=W.span(s,W.key(0,y),true)
        if W.allowed(s,"bridge",span.center) then
            local distance=W.distance(W.center,span.near)+#span.tiles
            local blocked=s.map.build[span.near] or s.map.build[span.far]
            local cost=distance+(blocked and 20 or 0)
            if not score or cost<score then best,score=span.center,cost end
        end
    end
    return best
end
function M.far_site(s)
    -- Keep the landing open. Suggest a nearby clearing, never a path or
    -- a tile that would need tree removal. The player can move the preview.
    local best,shortest
    local landings={}
    local bridges=s.map.bytype.bridge or {}
    for _,b in ipairs(bridges) do landings[W.span(s,b.k).far]=true end
    for _,b in ipairs(bridges) do
        local span=W.span(s,b.k)
        W.near(s,span.far,8,function(t,d)
            if not landings[t.k] and t.far and not t.kind and not s.roads[t.k] and not s.tracks[t.k]
              and (not shortest or d<shortest) and W.allowed(s,"shed",t.k) then
                best,shortest=t.k,d
            end
        end)
    end
    return best
end

local function link(s,g,need)
    local function build(id,b)
        b=b or site(s,id)
        if b then return "look:"..b.k,"View site",b end
        return "browse:"..id,D.building[id].name
    end
    if g==beds or g.read==population and C.beds(s)<need then
        local b=M.housing(s,need-#s.people)
        if b then return build(b.type,b) end
        return "browse:cabin","Log cabin"
    end
    if g.site then return build(g.site) end
    if g==crossing then return M.crossing(s) end
    if g==beacon then
        if s.relics<3 then return "trails","Expeditions" end
        if not s.tech.beacons then return "examine:beacons","Signal fires" end
        return build("beacon")
    end
    if g==relic and W.count(s,"camp")==0 then return build("camp") end
    if g.action=="supply:firewood" and W.count(s,"cutter")==0 then return build("cutter") end
    return g.action,g.label
end

function M.report(s)
    local c=M.chapters[s.chapter]
    if not c then return end
    local rows,focus={}
    for i,g in ipairs(c.goals) do
        local n,need=g.read(s),target(g,s)
        local action,label,b=link(s,g,need)
        local row={name=g.name,icon=g.icon,n=n,need=need,ready=n>=need,action=action,label=label,site=b}
        if g.read==population then row.beds=C.beds(s) end
        rows[i]=row
        if not row.ready and (not focus or c.any and (b or n/need>focus.n/focus.need)) then focus=row end
    end
    if c.pass(s) then focus=nil end
    return rows,focus
end
return M

-- A survey is a preview. Only confirmation creates paths and work orders.
-- The previous survey is reversible, including its unfinished clearances.
local W=require("sim.world")
local E=require("sim.work")
local C=require("sim.core")
local D=require("sim.data")
local P={}
local abs=math.abs
local clearing={tree=2.15,stone=3.4,ore=4.1}
-- A path crosses an occupied yard without laying a tile. Keep the
-- player's choice underneath so it survives demolition.
function P.kept(s,k)
    return s.tracks[k]==-1 and not s.map.build[k]
end
function P.endpoint(s,k)
    local m=s.map
    local t=m.tiles[k]
    if not t or abs(t.x)>=W.R or abs(t.y)>=W.R then return false,"Beyond the valley" end
    if t.wet and not m.bridges[k] or t.far and not m.far then return false,"Build a bridge to cross" end
    if t.kind=="ruin" then return false,"Search the ruins first" end
    if t.kind=="sapling" then return false,"Choose a tile beside the sapling" end
    if not m.queue[k] and W.protected(s,k) then return false,"A worksite needs this last outcrop" end
    return true
end
-- Reserve one productive outcrop per works, even if a path crosses several
-- at once. Prefer a rock away from both ends so a selected end stays usable.
local function reserves(s,from,to)
    local keep={}
    local function reserve(k,id)
        local best,score
        W.outcrops(s,k,id,nil,function(t,d)
            local rank=(t.kind=="ridge" or keep[t.k]) and -1 or
                (t.k==from or t.k==to) and 999 or d
            if not score or rank<score then best,score=t.k,rank end
        end)
        if best and s.map.tiles[best].kind~="ridge" then keep[best]=true end
        return best
    end
    for _,b in ipairs(s.buildings) do
        if b.type=="mine" or b.type=="quarry" then reserve(b.k,b.type) end
    end
    local pin=W.pinned_works(s)
    if pin then
        local k=reserve(pin.k,pin.id)
        if keep[k] and (k==from or k==to) then
            return nil,"Leave an outcrop for your pinned "..D.building[pin.id].name:lower()
        end
    end
    return keep
end
local function tile(s,from,to,k,t,keep)
    local m=s.map
    if m.bridges[k] or s.roads[k] or m.queue[k] and m.queue[k].pave then return "reuse",.48 end
    if m.build[k] then return "yard",(k==from or k==to) and 1 or 12 end
    if t.site then
        if k==from or k==to then return "site",1 end
        if W.site_landing(s,k) then return "reuse",1 end
        return
    end
    if t.wet or keep[k] then return end
    if not t.kind then return "new",1 end
    if t.kind=="ridge" then return "steps",s.tech.roads and 9.5 or 1000 end
    if clearing[t.kind] then return t.kind,m.queue[k] and 1.05 or clearing[t.kind] end
end
function P.plan(s,from,to,avoidClear,crossing)
    if from==to then return nil,"Choose a different destination" end
    local ok,note=P.endpoint(s,from)
    if not ok then return nil,note end
    ok,note=P.endpoint(s,to)
    if not ok then return nil,note end
    -- The bridge inspector requests this particular deck. Ordinary surveys
    -- remain free to choose a less expensive crossing elsewhere.
    if crossing then
        local span=W.span(s,crossing)
        if not span or not s.map.bridges[crossing] then return nil,"Finish this bridge first" end
        crossing=span.center
        ok,note=P.endpoint(s,span.near)
        if not ok then return nil,note end
        if avoidClear and P.kept(s,span.near) then return nil,"Home landing kept clear" end
    end
    local keep,reason=reserves(s,from,to)
    if not keep then return nil,reason end
    if keep[from] or keep[to] then return nil,"Leave a deposit for the nearby works" end
    if avoidClear and (P.kept(s,from) or P.kept(s,to)) then return nil,"Ground kept clear. Tap it to allow paths." end
    local route=W.survey_path(s,from,to,function(k,t,bend)
        if crossing and t.wet and s.map.build[k].k~=crossing then return end
        if avoidClear and P.kept(s,k) then return end
        local _,cost=tile(s,from,to,k,t,keep)
        return cost and cost+(bend and .17 or 0)
    end)
    if not route then return nil,"No crossing here. Try a nearby tile." end
    table.insert(route,1,from)
    local a={from=from,to=to,avoidClear=avoidClear,steps=route,marks={},new=0,tree=0,stone=0,ore=0,clear=0,yards=0,stairs=0}
    a.crossing=crossing
    for _,k in ipairs(route) do
        local id=tile(s,from,to,k,s.map.tiles[k],keep)
        a.marks[k]=id
        if clearing[id] then
            a[id]=a[id]+1
            a.clear=a.clear+1
        elseif id=="steps" then a.stairs=a.stairs+1
        elseif id=="new" then a.new=a.new+1
        elseif id=="yard" and k~=from and k~=to then a.yards=a.yards+1 end
    end
    a.add=a.new+a.clear+a.stairs
    return a
end
-- A crew may finish while the survey is open. Read current orders and
-- yards, not the state at the time the route was drawn.
function P.pending(s,k)
    local b=s.map.build[k]
    local o=s.map.queue[k]
    return b and not b.done or o and o.pave
end
function P.waiting(s,a)
    local n,first=0
    for _,k in ipairs(a.steps) do
        if P.pending(s,k) then
            first=first or k
            n=n+1
        end
    end
    return n,first
end
-- A finished survey is useful for tracing a route, even when there's
-- nothing to lay. Count just the ground tiles, separate from decks and yards.
function P.existing(s,a)
    local walked,roads,decks,yards=0,0,0,0
    for _,k in ipairs(a.steps) do
        if s.map.bridges[k] then decks=decks+1
        elseif s.map.build[k] then yards=yards+1
        elseif s.roads[k] then
            roads=roads+1
            if W.formed(s,k) then walked=walked+1 end
        end
    end
    return walked,roads,decks,yards
end
function P.ready(s,a)
    if not a then return false,"Choose both ends" end
    if a.add<1 then
        local n,k=P.waiting(s,a)
        if k then return false,C.units(n,"unfinished job").." on this route",k end
        return false,"Already connected"
    end
    if a.stairs>0 then
        if not s.tech.roads then return false,"Learn Cobbled paths to carve steps" end
        if s.stock.tools<a.stairs then return false,"Steps need "..C.units(a.stairs,"tool") end
    end
    return true
end
function P.lay(s,a)
    local ok,reason=P.ready(s,a)
    if not ok then return false,reason end
    -- The clock can advance while the player inspects the preview. A change
    -- that would fell a different tree must be shown before spending labour.
    local check,note=P.plan(s,a.from,a.to,a.avoidClear,a.crossing)
    if not check then return false,note end
    for i,k in ipairs(a.steps) do
        if check.steps[i]~=k or check.marks[k]~=a.marks[k] then
            return false,"Land changed. Review the new route.",check
        end
    end
    local last,tracks={},{}
    if a.stairs>0 then C.adjust(s,"tools",-a.stairs,"paths") end
    for _,k in ipairs(a.steps) do
        local id=a.marks[k]
        if id=="new" or id=="steps" or clearing[id] then tracks[k]=s.tracks[k] end
        if id=="new" then
            W.set_road(s,k,true)
            last[k]=1
        elseif id=="steps" then
            local order={k=k,kind="ridge",remaining=E.gather_days("ridge"),pave=true}
            s.orders[#s.orders+1]=order;s.map.queue[k]=order
            last[k]=3
        elseif clearing[id] then
            local order=s.map.queue[k]
            if order then last[k]=2
            else
                assert(E.mark(s,k,true))
                order=s.map.queue[k]
                last[k]=3
            end
            order.pave=true
        end
    end
    s.lastPath,s.lastTracks=last,tracks
    W.index(s);s.reassign=true
    local jobs=a.clear+a.stairs
    local note=C.units(a.add,"path tile")..(jobs>0 and "  ·  "..C.units(jobs,"crew order") or " laid")
    C.log(s,note,"path",a.to)
    return true,note
end
function P.undo(s)
    if not s.lastPath or not next(s.lastPath) then return false,"No recent survey" end
    local last,tracks=s.lastPath,s.lastTracks
    s.lastPath,s.lastTracks=nil,nil
    for k,mode in pairs(last) do
        local order=s.map.queue[k]
        local b=s.map.build[k]
        local prior=tracks and tracks[k]
        if order and order.pave then
            if mode==3 then E.mark(s,k,false) else order.pave=nil end
        elseif b and not b.done and b.had_road then
            -- A pending build hides the road. Undoing it before cancelling
            -- the build must not bring a piece of the route back later.
            b.had_road=nil
            if prior and prior>0 then b.track_before=prior else s.tracks[k]=prior end
        elseif not b then
            s.roads[k]=nil
            if mode==1 or prior then s.tracks[k]=prior end
        end
    end
    W.index(s);s.reassign=true
    C.log(s,"Lifted the last path. Harvested goods remain in stores.","path")
    return true,"Last path lifted"
end
return P

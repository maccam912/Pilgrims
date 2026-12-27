local G=require("sim.game")
local D,C,E,W=G.data,G.core,G.work,G.world
local jobs={tree="Felling a tree",stone="Gathering stone",ore="Digging iron ore",ridge="Carving steps",ruin="Searching a ruin"}
local trips={tree="Walking to the tree",stone="Heading for stone",ore="Heading for iron ore",ridge="Walking to the ridge",ruin="Walking to the ruin"}
local function role(s,p)
    if p.away then return "On the trail" end
    if not C.adult(s,p) then return W.count(s,"school")>0 and "Pupil" or "Child" end
    if p.duty then return G.commons.offices[p.duty].role end
    if not p.job then return "Available" end
    if p.job<0 then return "Gathering" end
    local b=s.map.build[p.job]
    if not b then return "Available" end
    return b.done and D.building[b.type].role or "Builder"
end
local function current(s,p)
    if p.away then
        return G.story.routes[s.trip.id].name.."  ·  Home in "..C.units(s.trip.due-s.day,"day")
    end
    if p.drop then
        local what=C.items(p.load)
        if what~="" then return "Delivering "..what end
        return "Restocking supplies"
    end
    if p.duty then
        local b=p.visit and s.map.build[p.visit]
        return b and "Serving the "..D.building[b.type].name:lower() or "On local rounds"
    end
    if p.job then
        if p.job<0 then
            local o=s.map.queue[-p.job]
            if not o then return "Between shifts" end
            return (p.k==o.k and jobs or trips)[o.kind] or "Gathering"
        end
        local b=s.map.build[p.job]
        if not b then return "Between shifts" end
        local d=D.building[b.type]
        if not b.done then
            local site=b.type=="bridge" and W.span(s,b.k).near or b.k
            if p.k~=site then return "Heading to "..d.name:lower().." site" end
            return "Building "..d.name:lower()
        end
        if p.k~=b.k then return "Walking to "..d.name:lower() end
        return "Working at "..d.name:lower()
    end
    return C.adult(s,p) and "Between shifts" or "Out in the village"
end
return {role=role,current=current}

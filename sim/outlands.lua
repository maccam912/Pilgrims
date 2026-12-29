-- A patent attaches to a permanent natural site. The works on top of it
-- may be lost to a fire, dismantled or rebuilt without changing the grant.
local L={reach=4,radius=7,minimum=32}
local floor=math.floor
local names={
    claybank={"Redbank","Sparrow Kiln","Umber Cross","Potters’ End","Oven Hill"},
    brine={"White Mere","The Salterns","Pale Water","Rushlight","Foam Bank"},
    coppervein={"Mint Scar","Penny Gap","Verde Hill","Bell Rock","Deep Fold"},
    crystal={"Shard Fell","High Mirror","Crow Glass","Lantern Crag","Flint Flank"},
    crocus={"April Bank","Thread Hill","Dyers’ Croft","Lilac Rise","Saffron End"},
    hotspring={"Thawford","Steam Hollow","Winterbloom","Bright Bath","January Green","Old Wells"}
}
function L.name(s,site,W)
    local t=s.map.tiles[site]
    local ns=names[t.site]
    local ix=floor(#ns*W.noise(s.seed,11,23,#t.site))
    for _,k in ipairs(s.map.lodes[t.site]) do
        if k==site then return ns[ix%#ns+1] end
        if L.distant(k,W) then ix=ix+1 end
    end
end
function L.distant(k,W)
    return not W.within(k,W.center,L.minimum-.001)
end
function L.anchor(s,k,W)
    local m=s.map
    local b=m.build[k]
    if b and b.type=="hamlet" then return b.source,L.name(s,b.source,W) end
    local t=m.tiles[k]
    local best,score
    for _,key in ipairs(m.sites) do
        if t.far==m.tiles[key].far and W.within(key,k,L.reach) and L.distant(key,W) then
            local q=m.tiles[key]
            local d=(t.x-q.x)^2+(t.y-q.y)^2
            if not score or score>d then best,score=key,d end
        end
    end
    if not best then return nil,"Within 4 tiles of a distant site" end
    for _,b in ipairs(m.hamlets) do
        if b.source==best then return nil,"This site already has a hall" end
        if W.within(k,b.k,L.radius*2) then return nil,"Leave more than 14 tiles between halls" end
    end
    return best,L.name(s,best,W).."  ·  "..W.land.sites[m.tiles[best].site].name
end
-- The first cart can follow the same ground as a walker. Keep its route
-- and travel times for the trip, even if a faster trail forms along the way.
function L.route(s,W,b,previous)
    local path=b.cartPath
    if path then
        for i=2,#path do
            local k=path[i]
            -- A new building on the route changes the journey time even
            -- when the step remains legal. Recalculate on removal too.
            if previous and previous[k]~=s.map.build[k] or not W.can_step(s.map,path[i-1],k) then
                path=nil;break
            end
        end
    end
    if not path then
        local steps=W.path(s,b.k,W.center)
        if steps then
            path={b.k,times={0}}
            for i,k in ipairs(steps) do
                path[i+1]=k
                path.times[i+1]=path.times[i]+W.step_cost(s,path[i],k,W.center)
            end
            path.cost=path.times[#path]
        end
    end
    if b.journey then b.cartPath=path end
    s.map.roadsHome[b.k]=path
    return path
end
function L.index(s,W,previous)
    local m=s.map
    m.hamlets={};m.outlying={};m.roadsHome={};m.claimed={}
    m.patrons=nil;m.ordersDue=nil
    for _,b in ipairs(s.buildings) do
        if b.type=="hamlet" then
            m.hamlets[#m.hamlets+1]=b
            m.claimed[b.source]=b
        end
    end
    if #m.hamlets==0 then return end
    for _,b in ipairs(m.hamlets) do
        L.route(s,W,b,previous)
        for _,q in ipairs(s.buildings) do
            if W.within(q.k,b.k,L.radius) and m.tiles[q.k].far==m.tiles[b.k].far then
                m.outlying[q.k]=b
            end
        end
    end
end
function L.site(s,site,W)
    local t=s.map.tiles[site]
    if t.far and not s.map.far then return nil,"Build a bridge to this bank" end
    if s.map.claimed[site] then return nil,"Already settled" end
    local best,score
    W.near(s,site,L.reach,function(q,d)
        if d>0 and W.allowed(s,"hamlet",q.k) and L.anchor(s,q.k,W)==site then
            local rank=d+(q.kind and 2.4 or 0)+(q.bank and 1 or 0)+W.distance(W.center,q.k)*.022
            if not score or rank<score then score,best=rank,q.k end
        end
    end)
    if best then return best end
    return nil,"No room for a hall"
end
function L.sites(s,W,kind)
    local list={}
    for _,k in ipairs(s.map.lodes[kind] or {}) do
        if L.distant(k,W) then list[#list+1]=k end
    end
    table.sort(list,function(a,b)
        local function rank(k)
            local t=s.map.tiles[k]
            return (s.map.claimed[k] and -200 or 0)+(t.far and not s.map.far and 500 or 0)+W.distance(k,W.center)
        end
        local x,y=rank(a),rank(b)
        return x<y or x==y and a<b
    end)
    return list
end
return L

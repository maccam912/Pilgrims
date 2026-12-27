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
-- Finished yards join adjacent streets. A river only conducts traffic
-- across complete bridge decks. Never treat a queued path as paved.
local function route(s,W,b)
    local m=s.map
    local k=b.k
    local function cost(key,t,bend)
        -- Prefer roads to crossing yards, even around a block of workshops.
        if s.roads[key] or m.bridges[key] or W.site_landing(s,key) then return bend and .65 or .48 end
        if m.build[key] and m.build[key].done then return key==W.center and 1 or 7 end
        if b.approach and b.approach[key] then return 8 end
    end
    local path=W.survey_path(s,k,W.center,cost)
    if b.approach==nil then
        -- A pre-1.28 cart route could join a bridge through a railing.
        -- Preserve that hall's access around the corner to the landing.
        -- No terrain is changed and lifting a road still breaks the link.
        b.approach=false
        local old=not path and W.survey_path(s,k,W.center,cost,true)
        if old then
            local prev=k
            b.approach={}
            for _,q in ipairs(old) do
                if W.railing(m,prev,q) then
                    local around=W.survey_path(s,prev,q,function() return 1 end)
                    for _,v in ipairs(around or {}) do
                        if v~=k and not cost(v) then b.approach[v]=true end
                    end
                end
                prev=q
            end
            path=W.survey_path(s,k,W.center,cost)
        end
    end
    if path then table.insert(path,1,k) end
    return path
end
function L.index(s,W)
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
        m.roadsHome[b.k]=route(s,W,b)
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

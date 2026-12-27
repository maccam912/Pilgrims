-- Terrain is regenerated from the charter seed. Only changes to it are saved.
local D=require("sim.data")
local Land=require("sim.land")
local V=require("sim.wards")
local Outlands=require("sim.outlands")
local R=64
local N=2*R+1
local W={R=R,N=N,center=R*N+R+1,land=Land}
local floor,abs,min,max,sin,cos=math.floor,math.abs,math.min,math.max,math.sin,math.cos
function W.key(x,y)
    if x < -R or x>R or y < -R or y>R then return 0 end
    return (y+R)*N+x+R+1
end
function W.xy(k) return (k-1)%N-R, floor((k-1)/N)-R end
function W.distance(a,b)
    local x,y=W.xy(a); local xx,yy=W.xy(b)
    return abs(x-xx)+abs(y-yy)
end
function W.within(a,b,radius)
    local x,y=W.xy(a); local xx,yy=W.xy(b)
    return (x-xx)^2+(y-yy)^2 <= radius*radius
end
function W.rand(s,n)
    s.rng=(s.rng*48271)%2147483647
    return n and floor(s.rng/2147483647*n)+1 or s.rng/2147483647
end
function W.noise(seed,x,y,i)
    -- 31 bit Park-Miller steps stay exact in Lua doubles.
    local v=(seed*7919+(x+101)*103993+(y+101)*57899+i*1299709)%2147483647
    v=(v*48271)%2147483647
    v=(v*16807)%2147483647
    v=(v*(v%36943+3019))%2147483647
    return v/2147483647
end
function W.river(s,y)
    local p=s.phase
    local center=5.42+1.42*sin(y*.284+p)+.67*sin(y*.571+p*.5)
    local width=s.width+.132*cos(y*.473+p)
    if s.map and abs(y)>8 then
        local u=min(1,(abs(y)-8)/24)
        local mix=u*u*(3-2*u)
        center=center+mix*(y*s.map.sweep+s.map.bend*sin(y*.128+p))
        width=width+mix*s.map.bend*.087*(1+cos(y*.201+p))
    end
    return center,width
end
-- One timber crossing per river row. The rounded river centre is the
-- persistent key used by jobs and saves, even on an even-width crossing.
-- The first dry tile on each side remains available for other buildings.
function W.span(s,k,byRow)
    local m=s.map
    local t=m.tiles[k]
    if not t or not (t.wet or byRow) then return end
    local y=t.y
    if m.spans[y] then return m.spans[y] end
    local center=W.key(floor(W.river(s,y)+.5),y)
    local near,far=center-1,center+1
    while m.tiles[near].wet do near=near-1 end
    while m.tiles[far].wet do far=far+1 end
    local tiles={}
    for q=near+1,far-1 do tiles[#tiles+1]=q end
    local span={center=center,near=near,far=far,tiles=tiles}
    m.spans[y]=span
    return span
end
local function tile(s,x,y,region)
    local k=W.key(x,y)
    local center,width=W.river(s,y)
    local shore=abs(x-center)-width
    local dist=x*x+y*y
    local n=W.noise(s.seed,x,y,1)
    local r=W.noise(s.seed,x,y,2)
    local t={k=k,x=x,y=y,far=x>center+width,bank=shore>=0 and shore<=1.04,
        wet=shore<0,flavor=n,alt=r,shore=shore}
    local richness=sin(x*.62+s.phase)+cos(y*.4)+cos(x*.237-y*.324)
    t.fert=floor(max(.68,min(1.24,.95+richness*.1+(.5-n)*.18+(shore<3 and .131 or 0)))*100+.5)
    if t.wet then t.base="water"
    elseif abs(x)==R or abs(y)==R then t.base="ridge"
    elseif not t.bank and dist>13 then
        local high=sin((x+y)*.292+s.phase)+cos(x*.46-y*.34)+r*.75
        local timber=richness*.116
        if dist>119 and s.map.shade>0 then high,timber=Land.habitat(s,t,high,richness) end
        if dist>113 and high>2.075 or dist>30 and high>2.456 then t.base="ridge"
        elseif r<.058+max(0,high)*.018 then t.base="stone"
        elseif r<.09+max(0,high)*.018+(s.region==2 and .038 or 0)+(s.map.land.mines or 0)*.124 and (t.far or s.region~=4) then t.base="ore"
        elseif n<.43+timber+region.wood then t.base="tree"
        end
    end
    if not t.wet and not t.bank then
        if (x==-4 and y==0) or (x==-4 and y==1) or (x==-3 and y==3) or
            (y==-4 and (x==-1 or x==1)) or (x==-5 and y>=-3 and y<=3) then t.base="tree" end
        if x==-2 and y==-4 or x==-1 and y==4 then t.base="stone" end
        if s.region~=4 and x==3 and y==-4 then t.base="ore" end
        if x==-5 and y==-4 or x==13 and y==-2 or x==9 and y==12 or x==-13 and y==5 then t.base="ruin" end
    end
    t.kind=t.base
    return t
end
local function rebuild(s,t)
    local change=s.changes[t.k]
    t.kind=t.base
    t.grows=nil
    if change~=nil then
        if change==0 then t.kind=nil
        elseif change<0 then t.kind="tree"
        elseif change>s.day then t.kind="sapling"; t.grows=change
        else t.kind="tree" end
    end
    if s.roads[t.k] and t.base~="ridge" then t.kind=nil; t.grows=nil end
end
function W.reset_paths(s)
    local m=s.map
    m.paths={};m.depots={};m.terrainChanges={}
end
-- Bridge decks run along X. Even at a bend, a dry tile beside the
-- railing is not a landing. This also keeps parallel crossings separate.
function W.railing(m,k,q)
    return abs(k-q)==N and (m.bridges[k] or m.bridges[q])
end
-- A bridge apron can cross a reserved river site without paving over it.
-- Once construction starts the yard takes over and must be finished first.
function W.site_landing(s,k)
    local m=s.map
    local t=m.tiles[k]
    return t and t.site and not t.kind and not m.build[k] and (m.bridges[k-1] or m.bridges[k+1])
end
function W.change(s,k,new)
    local m=s.map
    local t=m.tiles[k]
    local old=t.kind
    s.changes[k]=new
    if s.tracks and (s.tracks[k] or 0)>0 then s.tracks[k]=nil end
    rebuild(s,t)
    m.revision=m.revision+1
    -- A sapling is as easy to cross as grass. A mature tree or an ore
    -- outcrop changes both the route and the cost to the nearest store.
    if old~=t.kind and (old=="tree" or t.kind=="tree" or old=="ore" or t.kind=="ore") then
        m.terrainChanges[#m.terrainChanges+1]=k
    end
end
function W.index(s)
    local m=s.map
    local live=m.paths~=nil
    m.build={}; m.stores={}; m.bytype={}; m.bridges={}; m.landings={}; m.queue={}
    m.count={}; m.far=false
    for _,b in ipairs(s.buildings) do
        m.build[b.k]=b
        local d=D.building[b.type]
        if b.type=="bridge" then
            -- Protect both approaches from planting as soon as work starts.
            local span=W.span(s,b.k)
            m.landings[span.near]=true;m.landings[span.far]=true
            for _,k in ipairs(span.tiles) do
                m.build[k]=b
                if b.done then m.bridges[k]=true end
            end
            if b.done then m.far=true end
        end
        if b.done then
            local list=m.bytype[b.type] or {}
            list[#list+1]=b; m.bytype[b.type]=list; m.count[b.type]=#list
            if d.store then m.stores[#m.stores+1]=b.k end
        end
    end
    for _,v in ipairs(s.orders) do m.queue[v.k]=v end
    V.index(s,W)
    Outlands.index(s,W)
    m.revision=m.revision+1
    W.reset_paths(s)
    -- Only live changes invalidate a journey. Restoring an unchanged
    -- map mid-shift must leave the saved route and progress alone.
    if live then
        for _,p in ipairs(s.people) do
            local nextKey=p.path and p.path[p.at]
            if nextKey then p.replan=true end
            if p.drop then
                local from=nextKey and (p.pace or 0)>0 and nextKey or p.k
                p.drop=W.depot(s,from)
            end
        end
    end
end
function W.restore(s)
    s.tracks=s.tracks or {}
    local region=D.climates[s.region]
    s.phase=region.phase+(s.seed%71)*.081
    s.width=(s.region==4 and 1.515 or 1.056)
    s.map={tiles={},spans={},revision=0,frame={},effects={},build={}}
    Land.profile(s,W)
    for y=-R,R do for x=-R,R do
        local t=tile(s,x,y,region)
        s.map.tiles[t.k]=t
    end end
    Land.lay(s,W)
    for _,t in ipairs(s.map.tiles) do
        rebuild(s,t)
        if t.kind=="ruin" then s.map.ruins[#s.map.ruins+1]=t.k end
    end
    W.index(s)
    -- Replan only saved journeys that used a side entrance. Keep the
    -- destination, cargo and job. The worker can resume from this tile.
    for _,p in ipairs(s.people or {}) do
        if p.path and p.at then
            local k=p.k
            for i=p.at,#p.path do
                local q=p.path[i]
                if W.railing(s.map,k,q) then
                    p.path=nil;p.at=nil;p.pace=0;p.stepFrom=nil
                    p.px,p.py=W.xy(p.k)
                    break
                end
                k=q
            end
        end
    end
end
function W.near(s,k,r,visit)
    local x,y=W.xy(k)
    for dy=-r,r do for dx=-r,r do
        if dx*dx+dy*dy<=r*r then
            local t=s.map.tiles[W.key(x+dx,y+dy)]
            if t then visit(t,dx*dx+dy*dy) end
        end
    end end
end
function W.count(s,id) return s.map.count[id] or 0 end
function W.service(s,k,id,r)
    for _,b in ipairs(s.map.bytype[id] or {}) do
        if b.k~=k and W.within(k,b.k,r or D.building[id].radius) then return true end
    end
    return false
end
function W.active(s,k,id)
    for _,b in ipairs(s.map.bytype[id] or {}) do
        if (b.until_day or 0)>s.day and (not k or W.within(k,b.k,D.building[id].radius)) then return true end
    end
    return false
end
-- Use the same trees and planting sites for a proposed forester and its
-- eventual crew. The building's own tile will be cleared before work starts.
function W.tree_options(s,k,method)
    local trees,empty={},{}
    local m,pin=s.map,s.blueprint
    local far,b=m.tiles[k].far,m.build[k]
    local clearcut=(method or b and b.type=="forester" and b.recipe)==3
    -- Pinning or moving a bridge does not rebuild the map.
    local span=pin and pin.id=="bridge" and W.span(s,pin.k)
    local pinned=span and (far and span.far or span.near)
    W.near(s,k,D.building.forester.radius,function(q)
        if q.k~=k and q.far==far and not q.wet and not q.site
                and not m.build[q.k] and not m.queue[q.k] and not s.roads[q.k] then
            -- Thin & plant replaces a felled tree with a sapling. Only
            -- clear-cut can take an older tree without blocking the survey.
            if (m.landings[q.k] or q.k==pinned) and not (clearcut and q.kind=="tree") then return end
            if q.kind=="tree" then trees[#trees+1]=q.k
            elseif not q.kind then
                -- Leave worn lanes and ground marked Keep clear open.
                local marks=s.tracks[q.k] or 0
                if marks>=0 and marks<W.faint_marks then empty[#empty+1]=q.k end
            end
        end
    end)
    return trees,empty
end
-- A placement forecast includes other orders. Working sites still use
-- only finished neighbours, and only fishing lets a paused rival opt out.
local function competitors(s,k,id,preview)
    local sites=preview and s.buildings or s.map.bytype[id] or {}
    local n=0
    for _,b in ipairs(sites) do
        if b.type==id and b.k~=k and W.within(k,b.k,4) and
            (id=="fish" and b.want>0 or id~="fish" and s.map.tiles[k].far==s.map.tiles[b.k].far) then
            n=n+1
        end
    end
    return n
end
local function rock(kind,id)
    return id=="quarry" and (kind=="stone" or kind=="ridge") or id=="mine" and kind=="ore"
end
function W.outcrops(s,k,id,pending,visit)
    local q,far=0,s.map.tiles[k].far
    W.near(s,k,D.building[id].radius,function(t,distance)
        if t.k~=k and t.far==far and rock(t.kind,id) and not s.map.build[t.k]
            and not s.map.queue[t.k] and not (pending and pending[t.k]==1) then
            q=q+1
            if visit then visit(t,distance) end
        end
    end)
    return q
end
-- Pins are plans, not construction orders. Avoid sacrificing the last
-- outcrop in recommendations, while leaving manual Gather available.
function W.pinned_works(s)
    local p=s.blueprint
    if p and (p.id=="mine" or p.id=="quarry") and W.allowed(s,p.id,p.k) then return p end
end
function W.pinned_outcrop(s)
    local p=W.pinned_works(s)
    if not p then return end
    local k
    if W.outcrops(s,p.k,p.id,nil,function(t) k=t.k end)==1 then return k end
end
-- A marked outcrop still exists. Players can cancel the gathering order
-- to work it indefinitely. Only count the far bank once the bridge opens.
function W.deposit(s,id)
    local marked,across
    for _,t in ipairs(s.map.tiles) do
        if rock(t.kind,id) and not s.map.build[t.k] then
            if t.far and not s.map.far then across=true
            elseif not s.map.queue[t.k] then return "open"
            elseif not marked or W.distance(t.k,W.center)<W.distance(marked,W.center) then marked=t.k end
        end
    end
    if marked then return "marked",marked end
    return across and "bridge" or "exhausted"
end
-- Include unfinished works and earlier marks in a gather preview (1).
-- Never remove a worksite's last outcrop, even in a single sweep.
function W.protected(s,k,pending)
    local kind=s.map.tiles[k].kind
    local id=kind=="stone" and "quarry" or kind=="ore" and "mine"
    if not id then return end
    for _,b in ipairs(s.buildings) do
        if b.type==id and W.within(k,b.k,D.building[id].radius) and
           s.map.tiles[k].far==s.map.tiles[b.k].far then
            local q=W.survey(s,b.k,id,pending)
            if q<=1 then return b end
        end
    end
end
function W.survey(s,k,id,pending,method)
    local d=D.building[id]
    local t=s.map.tiles[k]
    if not t then return 0,"Outside the valley" end
    if id=="hamlet" then
        local anchor,why=Outlands.anchor(s,k,W)
        return anchor and 1 or 0,why
    end
    if d and d.ward then return V.survey(s,k,id,W) end
    if d and d.site then
        local info=Land.sites[d.site]
        return t.site==d.site and 1 or 0,info.name
    end
    if id=="field" or id=="orchard" then
        local f=t.fert*D.climates[s.region].farm*(s.map.land.farm or 1)
        if id=="orchard" and s.province==12 then f=f*1.8 end
        local t=s.map.era
        if t then
            f=f*(t.harvest or 1)*(id=="orchard" and t.fruit or 1)
            if t.dry and not W.service(s,k,"well") then f=f*t.dry end
        end
        f=f*(1+V.power(s,k,"grange",1))
        if W.service(s,k,"hives",4) then f=f*1.18 end
        return f/100,"Fertility "..floor(f+.5).."%"
    end
    local site=s.map.build[k]
    local preview=not site or not site.done
    if id=="fish" then
        local n=competitors(s,k,id,preview)
        local f=(s.region==4 and 1.22 or 1)/math.min(3.3,1+n*.56)
        return f,(n==0 and "Open water" or "Shared fishing").." · "..floor(f*100+.5).."% yield"
    end
    if id=="forester" then
        method=method or site and site.type==id and site.recipe or 1
        local trees,empty=W.tree_options(s,k,method)
        local n=#trees
        -- Rank by available work, without changing the crew's work rate.
        -- Planting fills three spots per shift. Both logging methods
        -- prefer the same balance between mature trees and travel time.
        local count=method==2 and #empty or n
        local cap=method==2 and 30 or 13
        local rating=min(1.2,.24+.76*count/cap)
        if W.service(s,k,id,2) then rating=rating*.71 end
        local note=n..(n==1 and " tree to cut" or " trees to cut")
        if method==2 then
            note=count==0 and "No planting space" or count..(count==1 and " planting spot" or " planting spots")
        elseif method==3 and n==0 then note="No trees to cut"
        elseif preview and n==0 then
            note=#empty>0 and "No free trees · Plants first" or "No trees or planting space"
        end
        return rating,note,n,#empty
    end
    if id=="mine" or id=="quarry" then
        local q=W.outcrops(s,k,id,pending)
        return min(1.25,q>0 and .91+.09*q or 0),q>0 and q.." nearby outcrop"..(q>1 and "s" or "") or "Needs nearby "..(id=="mine" and "iron" or "stone")
    end
    if d.terrain=="wood" then
        local n=0
        W.near(s,k,d.radius,function(a)
            if a.k~=k and a.far==t.far and not s.map.build[a.k] then
                if a.kind=="tree" and not (preview and s.map.queue[a.k]) then n=n+1 end
            end
        end)
        local cap=id=="hunt" and 21 or 13
        local rating=min(1.2,.24+.76*n/cap)
        if competitors(s,k,id,preview)>0 then rating=rating*.71 end
        return rating,n..(n==1 and " tree" or " trees").." · "..floor(rating*100+.5).."% yield"
    end
    return 1,""
end
function W.allowed(s,id,k,method)
    local t=s.map.tiles[k]
    local b=D.building[id]
    if not t or abs(t.x)>=R or abs(t.y)>=R then return false,"Beyond the valley" end
    if s.map.build[k] then return false,"Already occupied" end
    if s.map.queue[k] then return false,"Work already ordered" end
    if id=="bridge" then
        if not t.wet then return false,"Tap a river tile" end
        return true,"Spans the full river"
    end
    if t.wet then return false,"Choose dry land" end
    if t.far and not s.map.far then return false,"Build a bridge to cross" end
    if b and b.site and t.site~=b.site then return false,"Find a "..Land.sites[b.site].name:lower() end
    if t.site and (not b or b.site~=t.site) and not (id=="road" and s.roads[k]) then
        return false,"Reserved for a "..Land.sites[t.site].name:lower()
    end
    if t.kind=="ridge" then
        if id=="road" and s.roads[k] then return true,"Lift the steps" end
        return false,id=="road" and "Use Connect to carve steps" or "Steep ridge"
    end
    if t.kind=="ruin" then return false,"Search the ruin first" end
    if t.kind=="stone" or t.kind=="ore" then return false,"Gather the rocks first" end
    if b and b.terrain=="bank" and not t.bank then return false,"Choose the riverbank" end
    if b and b.terrain=="far" and not t.far then return false,"Choose the far bank" end
    if id=="road" then
        if t.kind then return false,"Clear this tile first" end
        return true,s.roads[k] and "Lift the path" or "Lay a path"
    end
    local quality,note,trees,space=W.survey(s,k,id,nil,method)
    if quality==0 then return false,note end
    if t.kind=="tree" then note=(note~="" and note.." · " or "").."Clear tree" end
    return true,note~="" and note or "Open ground",quality,trees,space
end

-- One daily work trip forms a path in 32 days, or 13 with Cobbled paths.
-- After discovery, wear lasts between less frequent deliveries too.
-- Two daily strolls still fade completely by the next dawn.
W.path_marks=192
W.faint_marks=32
local cobbled=.409
function W.road_cost(s) return s.tech.roads and cobbled or .55 end
-- Older paths and hand-laid tiles carry true. Paths worn into the ground
-- record the local day they formed. Both are traversable immediately.
function W.formed(s,k)
    local value=s.roads[k]
    return type(value)=="number" and value or nil
end
function W.set_road(s,k,lay,day)
    if lay then s.roads[k]=day or true; s.tracks[k]=nil
    else s.roads[k]=nil; s.tracks[k]=-1 end
end
local function tread(s,k,stroll)
    if s.roads[k] or s.map.build[k] then return end
    local t=s.map.tiles[k]
    if t.kind or t.wet or t.site or s.map.queue[k] then return end
    local n=s.tracks[k] or 0
    if n<0 then return end
    local wear=stroll and 1 or 8
    if s.tech.roads then wear=stroll and .25 or 16 end
    s.tracks[k]=n+wear
end
function W.paths_at_dawn(s)
    local first
    local fade=s.tech.roads and .5 or 2
    for k,n in pairs(s.tracks) do
        if n>=W.path_marks then
            if W.allowed(s,"road",k) then
                W.set_road(s,k,true,s.day)
                if not first or k<first then first=k end
            else s.tracks[k]=nil end
        elseif n>0 then
            s.tracks[k]=n>fade and n-fade or nil
        end
    end
    -- Reprice all routes once, even when a whole lane opens together.
    if first then W.index(s);s.reassign=true end
    return first
end

-- Cardinal movement uses a weighted A* search. Roads change actual travel time.
local delta={1,-1,N,-N}
local function stepcost(s,k,target)
    local m=s.map
    if s.roads[k] or m.bridges[k] then return W.road_cost(s) end
    if m.build[k] and k~=target then return 2.9 end
    local kind=m.tiles[k].kind
    return kind=="tree" and 1.44 or kind=="ridge" and 4.4 or kind=="ore" and 1.6 or 1
end
-- Each search is synchronous. Reuse one scratch arena across all villagers
-- and calendars. Positive marks belong to the open set, negative to closed.
-- Returned paths have their own storage and remain valid across searches.
local marks,dist,prior,heap,score={},{},{},{},{}
for i=1,N*N do marks[i]=0;dist[i]=0;prior[i]=0 end
local epoch=0
local function push(size,q,d)
    size=size+1
    local at=size
    while at>1 do
        local j=floor(at/2)
        if d>=score[j] then break end
        heap[at],score[at]=heap[j],score[j];at=j
    end
    heap[at],score[at]=q,d
    return size
end
local function pop(size)
    local val,f=heap[size],score[size]
    size=size-1
    if size>0 then
        local i=1
        while i*2<=size do
            local j=i*2
            if j<size and score[j+1]<score[j] then j=j+1 end
            if f<=score[j] then break end
            heap[i],score[i]=heap[j],score[j]; i=j
        end
        heap[i],score[i]=val,f
    end
    return size
end
local function search(s,from,to,survey,legacy)
    local m=s.map
    local tiles,bridges,build,roads=m.tiles,m.bridges,m.build,s.roads
    if not tiles[to] or tiles[to].wet and not bridges[to] then return nil,1e6 end
    if from==to then return {},0 end
    local tx,ty=W.xy(to)
    local pace=W.road_cost(s)
    epoch=epoch+1
    local pass=epoch
    marks[from]=pass;dist[from]=0
    local size=1
    heap[1],score[1]=from,0
    while size>0 do
        local k=heap[1]
        if k==to then
            local result={}
            local n=0
            while k~=from do n=n+1;k=prior[k] end
            k=to
            for i=n,1,-1 do result[i]=k;k=prior[k] end
            return result,dist[to]
        end
        size=pop(size)
        if marks[k]~=-pass then
            marks[k]=-pass
            local cost=dist[k]
            for i=1,4 do
                local q=k+delta[i]
                local mark=marks[q]
                if mark~=-pass then
                    local t=tiles[q]
                    if t and abs(t.x)<R and abs(t.y)<R and (not t.wet or bridges[q])
                        and (legacy or not W.railing(m,k,q)) then
                        local kind=t.kind
                        local step
                        if survey then
                            step=survey(q,t,k~=from and k-prior[k]~=delta[i])
                        else
                            step=(roads[q] or bridges[q]) and pace or
                                build[q] and q~=to and 2.9 or kind=="tree" and 1.44 or
                                kind=="ridge" and 4.4 or kind=="ore" and 1.6 or 1
                        end
                        local nextcost=step and cost+step
                        if nextcost and (mark~=pass or nextcost<dist[q]) then
                            marks[q]=pass;dist[q]=nextcost;prior[q]=k
                            local d=nextcost+(abs(t.x-tx)+abs(t.y-ty))*cobbled
                            size=push(size,q,d)
                        end
                    end
                end
            end
        end
    end
    return nil,1e6
end
-- A stand that keeps the first gatherers fed may be a costly place to
-- start cutting timber. Count each shared tree once, even between huts.
local function forage_trees(s)
    local used={}
    for _,b in ipairs(s.buildings) do
        if b.type=="gather" and b.want>0 then
            local side=s.map.tiles[b.k].far
            W.near(s,b.k,D.building.gather.radius,function(t)
                if t.far==side and t.kind=="tree" and not s.map.queue[t.k] then used[t.k]=true end
            end)
        end
    end
    return used
end
-- Search backwards from all stores in one pass. Only run on request.
-- A woodland workshop can move a few tiles to spare an established
-- lane. A mine may have only one usable site beside its outcrop.
local function find_workshop(s,id,wood,method)
    local base=D.ticks*D.building[id].recipes[1].days
    local planting=id=="forester" and method==2
    local used=id=="forester" and not planting and forage_trees(s)
    local m=s.map
    epoch=epoch+1
    local pass,size=epoch,0
    for _,k in ipairs(m.stores) do
        marks[k]=pass;dist[k]=0
        size=push(size,k,0)
    end
    local site,best=nil,math.huge
    while size>0 do
        -- Even a site at maximum yield can't improve this walk.
        if 2*score[1]+base/1.25>best+1e-7 then break end
        local k=heap[1]
        size=pop(size)
        if marks[k]~=-pass then
            marks[k]=-pass
            local cost,t=dist[k],m.tiles[k]
            local pin=s.blueprint
            local wear=s.tracks[k] or 0
            local lane=s.roads[k] or wear>=W.faint_marks or wear<0
            if not (pin and pin.k==k and pin.id~=id) and not (wood and lane) then
                local ok,_,quality,trees,space=W.allowed(s,id,k,method)
                if ok and planting then
                    ok=space>0
                elseif ok and id=="forester" and trees==0 then
                    -- Only Thin & plant can start logging by planting first.
                    ok=method~=3 and space>0
                    quality=.13
                end
                if ok then
                    local loss=(t.kind and 4 or 0)+(t.bank and 4 or 0)
                        +(s.roads[k] and 12 or lane and 4 or 0)
                    if used then
                        W.near(s,k,D.building.forester.radius,function(q)
                            if used[q.k] and q.far==t.far then loss=loss+1 end
                        end)
                    end
                    local value=2*cost+base/quality+loss+W.distance(k,W.center)/6
                    if value<best-1e-7 or abs(value-best)<1e-7 and k<site then
                        site,best=k,value
                    end
                end
            end
            -- The return trip enters k, not its predecessor. Walking
            -- into the destination store has no through-building cost.
            local nextcost=cost+stepcost(s,k,cost==0 and k or nil)
            for i=1,4 do
                local q=k+delta[i]
                local v=m.tiles[q]
                if marks[q]~=-pass and (marks[q]~=pass or nextcost<dist[q]) and v and
                    abs(v.x)<R and abs(v.y)<R and (not v.wet or m.bridges[q]) and not W.railing(m,k,q) then
                    marks[q]=pass;dist[q]=nextcost
                    size=push(size,q,nextcost)
                end
            end
        end
    end
    if not site then return nil,"blocked" end
    return site
end
function W.find_rock(s,id)
    assert(id=="mine" or id=="quarry")
    local status,marked=W.deposit(s,id)
    if status~="open" then return nil,status,marked end
    return find_workshop(s,id,false)
end
function W.find_wood(s,id,method)
    assert(D.building[id].terrain=="wood")
    return find_workshop(s,id,true,method)
end
-- Survey costs must be at least .409, the lower bound in the heuristic.
-- Surveys never populate the walking cache.
function W.survey_path(s,from,to,weight,legacy)
    return search(s,from,to,weight,legacy)
end
-- Only an expanded square or one of its four neighbours could have
-- affected the search. The cheapest step is .409, so even a perfectly
-- straight road via a distant change cannot reach that part of the map
-- within the old cost. Include one step on each side for the neighbours.
local function affected(changes,cache,from,to,cost)
    if cache.checked==#changes then return false end
    local radius=cost/cobbled+2.000001
    for i=cache.checked+1,#changes do
        local tile=changes[i]
        if W.distance(from,tile)+(to and W.distance(tile,to) or 0)<=radius then return true end
    end
    cache.checked=#changes
end
function W.path(s,from,to)
    local key=from*(N*N+1)+to
    local m=s.map
    local cache=m.paths[key]
    if cache and not affected(m.terrainChanges,cache,from,to,cache.length) then return cache.path,cache.length end
    local path,length=search(s,from,to)
    m.paths[key]={path=path,length=length,checked=#m.terrainChanges}
    return path,length
end
function W.depot(s,k)
    local m=s.map
    local prior=m.depots[k]
    -- Another store could become nearer, so check distance from the
    -- start only, regardless of which store won the previous search.
    if prior and not affected(m.terrainChanges,prior,k,nil,prior.cost) then return prior.k,prior.cost end
    -- Start with a short route to bound the search. An older hall may
    -- be across the valley. Still resolve exact ties in building order.
    local nearest,distance=nil,1e6
    for _,a in ipairs(m.stores) do
        local d=W.distance(k,a)
        if d<distance then nearest,distance=a,d end
    end
    local bound=1e6
    if nearest then
        local _,length=W.path(s,k,nearest)
        bound=length
    end
    local goal,cost=W.center,1e6
    local pace=W.road_cost(s)
    for _,a in ipairs(m.stores) do
        local lower=W.distance(k,a)*pace
        if lower<=math.min(cost,bound)+1e-7 then
            local length=bound
            if a~=nearest then
                local _,n=W.path(s,k,a)
                length=n
            end
            if length<cost then cost=length; goal=a end
        end
    end
    m.depots[k]={k=goal,cost=cost,checked=#m.terrainChanges}
    return goal,cost
end
function W.neighbour(s,p,skill)
    local nearby=s.map.heirhomes and s.map.heirhomes[p.home]
    return nearby and nearby[skill]
end
function W.walk(s,p,goal,stroll)
    if p.replan then
        -- Do this on the next step. The renderer still needs the old
        -- corners until then. Never splice into a shared cached path.
        p.replan=nil
        local edge=p.path and p.path[p.at]
        if edge and (p.pace or 0)>0 and (goal==p.to or goal==p.drop) then
            local tail=W.path(s,edge,goal)
            if tail then
                local route={edge}
                for i,k in ipairs(tail) do route[i+1]=k end
                p.path=route;p.to=goal;p.at=1
            end
        else
            p.path=nil
        end
    end
    if p.k==goal then p.path=nil; p.to=nil; p.pace=0; return true end
    if p.to~=goal or not p.path then
        p.path=W.path(s,p.k,goal)
        p.at=1; p.to=goal; p.pace=0
    end
    if not p.path then return false end
    p.pace=(p.pace or 0)+(s.map.era and s.map.era.pace or 1)*(p.trait==1 and 1.2 or 1)*(p.sick>0 and .71 or 1)*(p.freight and 1.95 or 1)*(1+.16*(s.benefits and s.benefits.pace or 0))
        *(W.neighbour(s,p,"Wild") and 1.18 or 1)
    while p.path[p.at] do
        local k=p.path[p.at]
        local cost=stepcost(s,k,goal)
        if p.pace<cost then break end
        p.pace=p.pace-cost; p.k=k; p.at=p.at+1
        tread(s,k,stroll)
    end
    return p.k==goal
end
function W.position(s,p)
    local x,y=W.xy(p.k)
    if p.path and p.path[p.at] then
        local k=p.path[p.at]
        local dx,dy=W.xy(k)
        local f=min(1,p.pace/stepcost(s,k,p.to))
        x=x+(dx-x)*f; y=y+(dy-y)*f
    end
    return x,y
end
return W

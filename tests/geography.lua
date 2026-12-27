-- Survey placement, bank connectivity, and save / reload invariants. Flood fill
-- once from the hall and once across a bridge, independent of the A* walker.
local G=require("sim.game")
local W,E=G.world,G.work
local Play=require("tests.play")

-- Separate marked deposits from spent ones and leave unrelated pins alone.
do
    local s=G.new(45670,1,2)
    for _,t in ipairs(s.map.tiles) do if t.kind=="ore" then W.change(s,t.k,0) end end
    assert(select(2,W.find_rock(s,"mine"))=="exhausted")
    local rock=W.key(3,-4)
    W.change(s,rock,nil)
    assert(E.mark(s,rock,true))
    local k,reason,mark=W.find_rock(s,"mine")
    assert(not k and reason=="marked" and mark==rock)
    assert(E.mark(s,mark,false))
    k=assert(W.find_rock(s,"mine"))
    assert(W.allowed(s,"mine",k) and W.within(k,rock,2))
    s.blueprint={k=k,id="cabin"}
    local other=assert(W.find_rock(s,"mine"))
    assert(other~=k and s.blueprint.k==k)
    assert(E.place(s,"mine",W.key(-5,-6),true)) -- legacy, no remaining ore
    local ok,_,b=E.place(s,"mine",other,true)
    assert(ok and W.protected(s,rock)==b and not E.mark(s,rock,true))
    E.assign(s)
    assert(select(2,G.supply.select(s,"ore"))==b)
    assert(G.supply.status(s,"ore",E)~="Rock exhausted")
    for region=1,4 do
        for i=1,6 do
            s=G.new(45670+12851*i,region,2)
            if region==4 then
                assert(select(2,W.find_rock(s,"mine"))=="bridge")
                assert(E.place(s,"bridge",G.story.charter.first_span(s),true))
            end
            local copy=G.restore(G.pack(s))
            for _,id in ipairs({"mine","quarry"}) do
                local a=assert(W.find_rock(s,id))
                assert(W.allowed(s,id,a) and W.path(s,W.center,a))
                assert(W.find_rock(copy,id)==a)
                local n=0
                assert(W.outcrops(s,a,id,nil,function() n=n+1 end)==n and n>0)
            end
        end
    end
end

-- Site suggestions spare existing lanes, ignore inaccessible woods and
-- do not spend resources or change a pin. A bare plot can plant first.
for region=1,4 do
    local s=G.new(607844,region,2)
    for _,id in ipairs({"forester","gather","hunt","healer"}) do
        local k=assert(W.find_wood(s,id))
        assert(not s.roads[k] and not s.map.tiles[k].far and W.allowed(s,id,k))
        assert(W.find_wood(G.restore(G.pack(s)),id)==k)
        s.blueprint={id="cabin",k=k}
        assert(W.find_wood(s,id)~=k and s.blueprint.k==k)
        s.blueprint=nil
        for _,wear in ipairs({-1,W.faint_marks}) do
            s.tracks[k]=wear
            assert(W.find_wood(s,id)~=k and s.tracks[k]==wear)
        end
        s.tracks[k]=nil
    end
    for _,t in ipairs(s.map.tiles) do if not t.far and t.kind=="tree" then W.change(s,t.k,0) end end
    local k=assert(W.find_wood(s,"forester"))
    local trees,empty=W.tree_options(s,k)
    assert(#trees==0 and #empty>0)
    assert(select(2,W.allowed(s,"forester",k)):find("Plants first"))
end

-- A narrow channel separates woodland ranges but not the fishing water.
do
    local s=G.new(7346)
    local span=W.span(s,W.key(0,-1),true)
    assert(E.place(s,"bridge",span.center,true))
    local yield=W.survey(s,span.far,"hunt")
    assert(E.place(s,"hunt",span.near,true))
    assert(W.within(span.near,span.far,4) and W.survey(s,span.far,"hunt")==yield)
end
-- Repeat-build can stake both piers while the clock is paused. Show the
-- eventual rate, without slowing an open pier before its neighbour opens.
for _,region in ipairs({1,4}) do
    local s=G.new(855864,region)
    local function bank(y) return W.span(s,W.key(0,y),true).near end
    local a,b,c=bank(0),bank(-1),bank(-4)
    local base=region==4 and 1.22 or 1
    local ok,open=W.allowed(s,"fish",a)
    assert(ok and open:find("Open water") and W.survey(s,a,"fish")==base)
    assert(E.place(s,"fish",a))
    local valid,shared=W.allowed(s,"fish",b)
    assert(valid and shared:find("Shared fishing") and W.survey(s,b,"fish")==base/1.56)
    assert(select(2,W.allowed(s,"fish",c))==shared) -- exactly four tiles
    assert(select(2,W.allowed(s,"fish",bank(5)))==open)
    Play.run(s,4)
    local first=s.map.build[a]
    assert(first.done and E.staff(s,first,-1))
    assert(select(2,W.allowed(s,"fish",b))==open)
    assert(E.staff(s,first,1) and E.place(s,"fish",b))
    s=G.restore(G.pack(s))
    assert(s.map.build[a].quality==base and W.survey(s,c,"fish")==base/2.12)
    assert(E.remove(s,b) and select(2,W.allowed(s,"fish",c))==shared)
    assert(E.place(s,"fish",b))
    Play.run(s,4)
    assert(s.map.build[b].done and select(2,W.survey(s,b,"fish"))==shared)
    assert(s.map.build[a].quality==base/1.56)
end

-- A forester can plant on bare ground even if every tree is already
-- promised to gathering crews. Its own site is never part of either count.
do
    local s=G.new(855864)
    local k=W.key(-2,-2)
    W.change(s,k,-1)
    local trees,ground=W.tree_options(s,k)
    assert(#trees>1 and #ground>0)
    for _,key in ipairs(trees) do assert(key~=k and E.mark(s,key,true)) end
    local ok,note=W.allowed(s,"forester",k)
    assert(ok and note:find("Plants first") and note:find("Clear tree"))
    for _,key in ipairs(ground) do s.tracks[key]=-1 end
    assert(select(2,W.allowed(s,"forester",k)):find("No trees or planting space"))
    assert(E.mark(s,trees[1],false))
    assert(select(2,W.allowed(s,"forester",k)):find("1 tree to cut"))
    assert(E.place(s,"forester",k))
    local free,empty=G.supply.tree_options(s,s.map.build[k])
    assert(#free==1 and free[1]==trees[1] and #empty==0)
end

-- A sapling on either landing can block a path survey for a season.
-- Pins change without rebuilding the map. A cancelled site frees both banks.
do
    local s=G.new(27033,2,2)
    local span=W.span(s,W.key(0,-2),true)
    local function contains(list,k)
        for _,q in ipairs(list) do if q==k then return true end end
        return false
    end
    local function check(open)
        for _,k in ipairs({span.near,span.far}) do
            local _,empty=W.tree_options(s,k-2*W.N)
            assert(contains(empty,k)==open and contains(empty,k-W.N))
        end
    end
    check(true)
    s.blueprint={id="bridge",k=span.center}
    check(false)
    s.blueprint=nil
    check(true)
    s.stock.plank=5
    assert(E.place(s,"bridge",span.center))
    check(false)
    assert(E.remove(s,span.center))
    check(true)
    assert(E.place(s,"bridge",span.center))
    Play.run(s,10)
    assert(s.map.bridges[span.center])
    s=G.restore(G.pack(s))
    check(false)
    local k,planted=span.far-W.N,0
    assert(E.place(s,"forester",k,false,2))
    Play.run(s,14)
    W.near(s,k,4,function(t) if t.kind=="sapling" then planted=planted+1 end end)
    assert(planted>0 and not s.map.tiles[span.far].kind)
    assert(G.paths.plan(s,W.center,span.far,true,span.center))
    -- A mature tree from an older town must not start another regrowth
    -- cycle on the landing. A clear-cut can still harvest it.
    W.change(s,span.far,-1)
    local b=s.map.build[k]
    assert(E.cycle(s,b) and b.recipe==3)
    assert(contains(W.tree_options(s,k),span.far))
    assert(E.cycle(s,b) and b.recipe==1)
    assert(not contains(W.tree_options(s,k),span.far))
end

-- Hunters still benefit from marked trees until they are felled. A new
-- lodge forecasts the cleared forest and any competing lodge under way.
do
    local s=G.new(855864)
    local a,b=W.key(2,1),W.key(2,2)
    local before=W.survey(s,b,"hunt")
    assert(E.place(s,"hunt",a) and W.survey(s,b,"hunt")==before*.71)
    Play.run(s,4)
    assert(E.staff(s,s.map.build[a],-1) and W.survey(s,b,"hunt")==before*.71)
    assert(E.staff(s,s.map.build[a],1))
    local active=W.survey(s,a,"hunt")
    local tree
    W.near(s,a,5,function(t)
        if t.kind=="tree" and not t.far and W.within(b,t.k,5) then tree=t.k end
    end)
    assert(tree and E.mark(s,tree,true))
    local after=W.survey(s,b,"hunt")
    assert(after<before*.71 and W.survey(s,a,"hunt")==active)
    Play.run(s,5)
    assert(W.survey(s,b,"hunt")==after and W.survey(s,a,"hunt")<active)
end
print("Placement forecasts matched pending piers, planting space and woodland clearances")

local function reachable(s,start)
    local reached,queue={[start]=true},{start}
    local i=1
    local steps={1,-1,W.N,-W.N}
    while queue[i] do
        for _,d in ipairs(steps) do
            local k=queue[i]+d
            local t=s.map.tiles[k]
            if t and not reached[k] and math.abs(t.x)<W.R and math.abs(t.y)<W.R and
                (not t.wet or s.map.bridges[k]) then
                reached[k]=true;queue[#queue+1]=k
            end
        end
        i=i+1
    end
    return reached,#queue
end
local count=tonumber(arg[1]) or 32
local abroad=arg[2]=="abroad"
local dry,far,sites=0,0,0
for i=1,count do
    local s=G.new(i*6229,1+(i-1)%4,2,abroad and 2+(i-1)%12 or 1)
    local front=reachable(s,W.center)
    for j,t in ipairs(s.map.tiles) do
        if math.max(math.abs(t.x),math.abs(t.y))<W.R and not t.wet then
            assert(not not front[j]==not t.far,("map %s at %d,%d"):format(s.seed,t.x,t.y))
        end
    end
    local y=i%63-31
    local k=W.key(math.floor(W.river(s,y)+.5),y)
    E.place(s,"bridge",k,true)
    local all,n=reachable(s,W.center)
    dry=dry+n
    local initial=table.concat(s.map.sites,",")
    for _,kind in ipairs(W.land.types) do
        local lodes=s.map.lodes[kind]
        assert(#lodes==(s.map.land.site==kind and 8 or 4),kind.." missing in "..s.seed)
        for _,l in ipairs(lodes) do
            assert(all[l])
            if not front[l] then far=far+1 end
            sites=sites+1
        end
    end
    W.change(s,s.map.sites[3],0)
    local state=G.restore(G.pack(s))
    assert(initial==table.concat(state.map.sites,","),"A load changed the seed")
end
print(string.format("%d seeds, %.0f dry interior tiles per seed, %d sites tested, %d across water",count,dry/count,sites,far))

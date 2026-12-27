local G=require("sim.game")
local W,E,P=G.world,G.work,G.paths
local Play=require("tests.play")
local count=tonumber(arg[1]) or 24
local total,traced,far,clear,tiles,slowest=0,0,0,0,0,0
local function bridge(s,y)
    return E.place(s,"bridge",W.key(math.floor(W.river(s,y)+.5),y),true)
end
local function npaths(s)
    local n=0
    for _ in pairs(s.roads) do n=n+1 end
    return n
end
-- A store close by in a straight line can be a long walk. Compare
-- against every actual route, including ties and a new crossing.
do
    local s=G.new(9248,4)
    assert(W.depot(s,W.key(0,-1))==W.center)
    local span=W.span(s,W.key(math.floor(W.river(s,0)+.5),0),true)
    local x=W.xy(span.center)
    assert(E.place(s,"market",W.key(-9,-5),true))
    assert(E.place(s,"barn",W.key(x+4,0),true))
    local function check()
        for y=-7,5 do for i=-12,x+5 do
            local k=W.key(i,y)
            if not s.map.tiles[k].wet or s.map.bridges[k] then
                local depot,cost=W.depot(s,k)
                local best,least=W.center,1e6
                for _,dest in ipairs(s.map.stores) do
                    local _,n=W.path(s,k,dest)
                    if n<least then best,least=dest,n end
                end
                assert(best==depot and least==cost)
            end
        end end
    end
    check()
    assert(bridge(s,0))
    check()
    s.tech.roads=true
    W.index(s)
    check()
end
for i=1,count do
    local s=G.new(i*6229,1+(i-1)%4,2,1+(i-1)%13)
    for _,k in ipairs(s.map.sites) do
        if s.map.tiles[k].far then assert(not P.plan(s,W.center,k));far=far+1 end
    end
    assert(bridge(s,0))
    local same=npaths(s)
    s.tech.roads=true;s.stock.tools=100
    for _,k in ipairs(s.map.sites) do
        total=total+1
        local time=os.clock()
        local p,why=P.plan(s,W.center,k)
        slowest=math.max(slowest,os.clock()-time)
        if p then
            traced=traced+1
            local last
            for j,v in ipairs(p.steps) do
                local t=s.map.tiles[v]
                assert(t.kind~="ruin" and (t.kind~="ridge" or p.marks[v]=="steps"))
                assert(not t.wet or s.map.bridges[v])
                assert(not t.site or v==k or W.site_landing(s,v) and p.marks[v]=="reuse")
                assert(not last or W.distance(v,last)==1)
                last=v
            end
            assert(last==k and p.marks[k]=="site")
            assert(P.lay(s,p))
            assert(npaths(s)==same+p.new and #s.orders==p.clear+p.stairs)
            assert(not s.roads[k] and W.allowed(s,W.land.sites[s.map.tiles[k].site].works,k))
            for _,o in ipairs(s.orders) do assert(o.pave) end
            clear=clear+p.clear;tiles=tiles+p.add
            assert(P.undo(s))
            assert(npaths(s)==same and #s.orders==0 and s.stock.tools==100)
        end
    end
end
print(("Surveys %d/%d (%d blocked at first by water). %d new tiles, %d clearances, %.1f ms slowest"):format(traced,total,far,tiles,clear,1000*slowest))
assert(traced==total)
do
    local s=G.new(6229)
    local k=W.key(6,-11)
    local p=assert(P.plan(s,W.center,k))
    assert(p.stairs>0 and not P.lay(s,p))
    s.tech.roads=true;s.stock.tools=0
    p=assert(P.plan(s,W.center,k))
    assert(not P.lay(s,p))
    s.stock.tools=8
    local q=W.key(5,-11)
    assert(s.map.tiles[q].kind=="ridge")
    p=assert(P.plan(s,k,q))
    assert(p.stairs==1 and P.lay(s,p))
    assert(s.stock.tools==7 and s.map.queue[q].pave)
    Play.run(s,12)
    assert(s.roads[q])
    s=G.restore(G.pack(s))
    assert(s.map.tiles[q].kind=="ridge" and not W.allowed(s,"cabin",q))
    local tools=s.stock.tools
    assert(P.undo(s) and s.stock.tools==tools)
    assert(s.map.tiles[q].kind=="ridge" and not s.roads[q])
end
do
    -- Plan over an existing gather order. Restoring then undoing should keep
    -- both original work and unrelated walkways. Manual edits supersede undo.
    local s=G.new()
    local tree=W.key(-4,0)
    assert(E.mark(s,tree))
    local p=assert(P.plan(s,W.center,tree))
    assert(p.clear>0 and P.lay(s,p))
    assert(s.map.queue[tree].pave)
    s=G.restore(G.pack(s))
    assert(s.map.queue[tree].pave)
    local again=assert(P.plan(s,W.center,tree))
    local ok,note,waiting=P.ready(s,again)
    assert(not ok and note:find("unfinished") and waiting==tree and not P.lay(s,again))
    assert(P.undo(s) and not s.map.queue[tree].pave)
    assert(#s.orders==1)
    assert(E.mark(s,tree,false))
    local dest=W.key(2,1)
    assert(P.lay(s,assert(P.plan(s,W.center,dest))))
    assert(E.road(s,dest,false) and E.road(s,dest,true))
    P.undo(s)
    assert(s.roads[dest])
    local land=W.key(0,2)
    p=assert(P.plan(s,W.center,land))
    W.change(s,land,-1)
    assert(not P.lay(s,p) and #s.orders==0 and not s.roads[land])
    -- Gather a tree by walking to it. The path must appear upon clearance.
    local logs=s.stock.log
    assert(P.lay(s,assert(P.plan(s,W.center,tree))))
    assert(not s.roads[tree] and s.map.queue[tree].pave)
    Play.run(s,5)
    assert(s.roads[tree] and not s.map.queue[tree] and s.stock.log>=logs+7)
    assert(P.undo(s) and not s.roads[tree] and not s.map.tiles[tree].kind)
end
do
    local s=G.new()
    local k=W.key(1,0)
    E.place(s,"mine",k,true)
    local first,second=W.key(2,0),W.key(2,1)
    W.near(s,k,G.data.building.mine.radius,function(t)
        if t.kind=="ore" then W.change(s,t.k,0) end
    end)
    for _,key in ipairs({first,second}) do s.map.tiles[key].kind="ore" end
    assert(not P.plan(s,first,second))
    assert(P.lay(s,assert(P.plan(s,W.center,first))))
    assert(W.protected(s,second))
    assert(not P.plan(s,W.center,second))
    assert(not E.mark(s,second))
end
do
    local s=G.new()
    local k=W.key(2,-1)
    assert(s.roads[k] and E.place(s,"cabin",k))
    local p=assert(P.plan(s,W.center,k))
    assert(p.add==0 and select(3,P.ready(s,p))==k)
    assert(E.remove(s,k))
    assert(s.roads[k] and select(2,P.ready(s,p))=="Already connected")
end
-- A pin is not a work order. Keep the only nearby rock out of suggested
-- harvests and automatic surveys, but allow an explicit manual harvest.
for _,spec in ipairs({{3,"mine","ore"},{23,"quarry","stone"}}) do
    local seed,id,kind=unpack(spec)
    local s=G.new(seed,1,2)
    local k=assert(W.find_rock(s,id))
    local first=assert(G.outlook.nearest(s,kind))
    s.blueprint={k=k,id=id,pause=true}
    assert(W.pinned_outcrop(s)==first)
    local other=assert(G.outlook.nearest(s,kind))
    assert(other~=first)
    local path,why=P.plan(s,W.center,first)
    assert(not path and why:find("pinned"))
    assert(E.mark(s,other,true) and W.allowed(s,id,k))
    assert(E.mark(s,first,true) and not W.allowed(s,id,k))
    assert(E.mark(s,first,false) and W.allowed(s,id,k))
    s.blueprint=nil
    assert(P.plan(s,W.center,first))
end
if arg[2] then
    local s=require("tests.import")(arg[2])
    local k=W.key(47,-46)
    local _,before=W.path(s,W.center,k)
    local p=assert(P.plan(s,W.center,k))
    assert(P.lay(s,p))
    local days=0
    local start=s.day
    while #s.orders>0 and days<100 and not s.over do
        Play.run(s,1)
        days=days+1
    end
    local _,after=W.path(s,W.center,k)
    print(("From the hall to (47, -46), %d path tiles, %d clearances, %d days, walking cost %.1f -> %.1f"):format(p.add,p.clear,s.day-start,before,after))
    assert(not s.over and #s.orders==0 and after<before*.75)
    for _,v in ipairs(p.steps) do assert(s.roads[v] or s.map.build[v]) end
end
print("Path work, undo, old orders, manual changes, save, harvest and mine protection passed")

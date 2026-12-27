-- Opening the book should never spend a tool, remove a tree or change the
-- walking network. Suggested routes remain normal, reversible surveys.
local G,B=require("sim.game"),require("sim.pathbook")
local W,E,P=G.world,G.work,G.paths
local total,across=0,0
-- A kept-clear square can force a detour. Approval must check the same
-- route, including after a change to another protected square.
do
    local s=G.new()
    local k,goal=W.key(1,0),W.key(3,0)
    assert(P.plan(s,W.center,goal).marks[k]=="new")
    s.tracks[k]=-1
    local p=assert(P.plan(s,W.center,goal,true))
    assert(not p.marks[k] and p.add>0)
    local side=W.key(3,-1)
    assert(p.marks[side]=="new")
    s.tracks[side]=-1
    local ok,why,changed=P.lay(s,p)
    assert(not ok and changed and not changed.marks[side] and not changed.marks[k],why)
    assert(P.lay(s,changed) and not s.roads[k] and not s.roads[side])
end
-- Protected ground under a yard is never paved. A shed can still receive
-- deliveries, and taking it down should expose the original opt-out.
do
    local s=G.new(13562,1,2)
    local k=W.key(-8,0)
    assert(E.road(s,k,true) and E.road(s,k,false))
    assert(P.kept(s,k) and not P.plan(s,W.center,k,true))
    assert(E.place(s,"shed",k))
    require("tests.play").run(s,12,function() return 0 end)
    s=G.restore(G.pack(s))
    assert(s.map.build[k].done and not P.kept(s,k))
    local p
    for _,item in ipairs(B.report(s).routes) do
        if item.plan.to==k then p=item.plan end
    end
    assert(p and p.marks[k]=="yard" and P.plan(s,k,W.center,true))
    assert(P.lay(s,p))
    assert(s.tracks[k]==-1 and not s.roads[k])
    assert(E.remove(s,k) and P.kept(s,k) and not P.plan(s,W.center,k,true))
end
-- Two short storehouse links finish the chapter. The northern one uses
-- a tool to cross the ridge. The other only needs a tree cut.
do
    local s=G.new(7346,1,2,7)
    s.chapterwork.stage=3;s.tech.roads=true;s.stock.tools=1
    local east,north=W.key(3,0),W.key(1,-3)
    assert(E.place(s,"shed",east,true) and E.place(s,"shed",north,true))
    local rock=W.key(1,-2)
    s.map.tiles[rock].kind="ridge"
    W.change(s,W.key(2,0),-1)
    W.set_road(s,W.key(1,0),true,1)
    for _,k in ipairs({north,east}) do
        for _,dir in ipairs({1,-1,W.key(0,1)-W.center,W.key(0,-1)-W.center}) do
            local side=k+dir
            if side~=rock and side~=W.key(2,0) then s.tracks[side]=-1 end
        end
    end
    local remaining=B.report(s).need
    for k,t in ipairs(s.map.tiles) do
        if remaining<=1 then break end
        if t.x< -7 and W.allowed(s,"road",k) and not s.roads[k] then
            W.set_road(s,k,true,1);remaining=remaining-1
        end
    end
    W.index(s)
    local book=B.report(s)
    local first,second=book.routes[1].plan,book.routes[2].plan
    assert(book.need==1 and first.to==east and first.tree==1 and first.stairs==0)
    assert(second.to==north and second.stairs==1 and second.add==first.add)
    assert(P.lay(s,first) and s.stock.tools==1)
end
for i=1,tonumber(arg[1]) or 8 do
    local s=G.new(7346*i,1+(i-1)%4,2,7)
    s.chapterwork.stage=3
    local k,q=W.key(1,0),W.key(2,0)
    s.tracks[k]=W.faint_marks;s.tracks[q]=W.path_marks-1
    local rev,tools=s.map.revision,s.stock.tools
    local book=B.report(s)
    assert(book.laid==10 and book.queued==0 and book.goal==166 and book.need==156)
    assert(book.tracks[1].k==q and book.tracks[2].k==k and #book.tracks==2)
    assert(#book.routes>0 and #s.orders==0 and rev==s.map.revision and tools==s.stock.tools)
    for _,r in ipairs(book.routes) do assert(not s.map.tiles[r.plan.to].far) end
    local p=book.routes[1].plan
    local protect
    for _,tile in ipairs(p.steps) do
        if p.marks[tile]=="new" then protect=tile;break end
    end
    if protect then
        s.tracks[protect]=-1
        for _,r in ipairs(B.report(s).routes) do assert(not r.plan.marks[protect]) end
        s.tracks[protect]=nil
    end
    local center=math.floor(W.river(s,0)+.5)
    assert(E.place(s,"bridge",W.key(center,0),true))
    s.tech.roads=true;s.stock.tools=100
    local routes=B.report(s).routes
    local other=B.report(s).routes
    for j,r in ipairs(routes) do
        local route=r.plan
        assert(other[j].plan.to==route.to and P.ready(s,route))
        if s.map.tiles[route.to].far then across=across+1 end
        total=total+1
    end
    p=routes[1].plan
    -- Large shortfalls should take a few previews, without approving
    -- a swathe of unnecessary clearances to reach an undeveloped site.
    for _,r in ipairs(routes) do
        local q=r.plan
        assert(p.add/(4+p.clear+2*p.stairs)>=q.add/(4+q.clear+2*q.stairs))
    end
    assert(P.lay(s,p))
    local laid=B.report(s)
    assert(laid.queued==p.stairs+p.clear and laid.laid==10+p.new and laid.need==156-p.add)
    assert(P.undo(s) and #s.orders==0 and s.stock.tools==100)
    s.chapterwork.stage=4
    assert(not B.report(s).goal)
end
assert(across>0)
print(("%d suggestions, %d across the river, protected ground, preview, order counts and undo passed"):format(total,across))

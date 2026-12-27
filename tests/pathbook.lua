-- Opening the book should never spend a tool, remove a tree or change the
-- walking network. Suggested routes remain normal, reversible surveys.
local G,B=require("sim.game"),require("sim.pathbook")
local W,E,P=G.world,G.work,G.paths
local total,across=0,0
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
    assert(P.lay(s,p))
    local laid=B.report(s)
    assert(laid.queued==p.stairs+p.clear and laid.laid==10+p.new and laid.need==156-p.add)
    assert(P.undo(s) and #s.orders==0 and s.stock.tools==100)
    s.chapterwork.stage=4
    assert(not B.report(s).goal)
end
assert(across>0)
print(("%d suggestions, %d across the river, protected ground, preview, order counts and undo passed"):format(total,across))

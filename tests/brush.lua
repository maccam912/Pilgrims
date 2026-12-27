-- Corner cases in drawing and lifting paths. Connector choices should
-- survive reversal, not pave blocked ground, and preserve survey undo.
local G,B=require("sim.game"),require("sim.brush")
local W,E,P=G.world,G.work,G.paths
local s=G.new()
local start,finish=W.key(1,2),W.key(2,3)
local a,b=W.key(2,2),W.key(1,3)
local function drag(x,y) return B.visit(s,B.visit(s,nil,x),y) end
local function apply(t)
    local rev=s.map.revision
    local ok,note,undo=B.apply(s,t)
    assert(ok,note)
    assert(s.map.revision==rev+1)
    return undo
end
for n=0,3 do
    W.change(s,a,n%2==1 and -1 or 0)
    W.change(s,b,n>=2 and -1 or 0)
    local t=drag(start,finish)
    assert(t.count==(n==3 and 2 or 3))
    local undo=apply(t)
    assert(s.roads[start] and s.roads[finish])
    assert((not not s.roads[a])==(n==0 or n==2) and (not not s.roads[b])==(n==1))
    local lift=apply(drag(finish,start))
    for _,k in ipairs({a,b,start,finish}) do assert(not s.roads[k]) end
    assert(B.undo(s,lift) and B.undo(s,undo))
    assert(not next(s.tracks))
end
W.change(s,a,0);W.change(s,b,0)
assert(E.road(s,b,true))
local reuse=apply(drag(start,finish))
assert(not s.roads[a] and s.roads[b])
assert(B.undo(s,reuse) and s.roads[b])
assert(E.road(s,b,false))
-- A tree planted between touch and release is safe.
local t=drag(start,finish)
W.change(s,finish,12)
local undo=apply(t)
assert(not s.roads[finish] and s.map.tiles[finish].kind=="sapling")
assert(B.undo(s,undo))
W.change(s,finish,0)
-- Unpave a survey tile, undo that stroke, then undo the survey.
local dest=W.key(2,1)
s.tracks[dest]=54
assert(P.lay(s,assert(P.plan(s,W.center,dest))))
local lift=apply(B.visit(s,nil,dest))
assert(not s.roads[dest] and not s.lastPath[dest])
assert(B.undo(s,lift) and s.lastPath[dest] and P.undo(s))
assert(not s.roads[dest] and s.tracks[dest]==54)
-- A new sapling prevents a stale undo from replacing it with a path.
assert(E.road(s,dest,true))
lift=apply(B.visit(s,nil,dest))
W.change(s,dest,21)
assert(not B.undo(s,lift) and not s.roads[dest])
local corners=0
for i=1,tonumber(arg[1]) or 8 do
    s=G.new(7355*i,1+(i-1)%4,2)
    for x=-35,-1 do for y=-28,28 do
        local p,q=W.key(x,y),W.key(x+1,y+1)
        local l,r=W.key(x+1,y),W.key(x,y+1)
        if not s.roads[p] and not s.roads[q] and W.allowed(s,"road",p) and W.allowed(s,"road",q) then
            local fwd,rev=drag(p,q),drag(q,p)
            local open=W.allowed(s,"road",l) or W.allowed(s,"road",r)
            assert(fwd.cells[l]==rev.cells[l] and fwd.cells[r]==rev.cells[r])
            assert(not open or s.roads[l] or s.roads[r] or fwd.cells[l] or fwd.cells[r])
            for k,v in pairs(fwd.cells) do assert(v==1 and W.allowed(s,"road",k)) end
            corners=corners+1
        end
    end end
end
print(corners,"corners passed in both directions, survey undo, intervening growth and reuse passed")

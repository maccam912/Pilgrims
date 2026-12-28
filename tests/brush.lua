-- The only remaining brush is for gathering.
local G,B=require("sim.game"),require("sim.brush")
local W,E=G.world,G.work
local start,finish=W.key(1,2),W.key(2,3)
local a,b=W.key(2,2),W.key(1,3)
assert(not B.visit and not B.apply and not B.undo and not E.road)
local function gather(v,...)
    local preview
    for _,k in ipairs({...}) do preview=B.gather(v,preview,k) end
    return preview
end
do
    -- An interrupted sweep can be discarded without disturbing earlier jobs.
    local v=G.new()
    for _,k in ipairs({start,finish,a,b}) do W.change(v,k,-1) end
    assert(E.mark(v,b))
    local old=v.map.queue[b]
    local t=gather(v,start,finish,b,start)
    assert(t.count==2 and t.cells[start]==1 and t.cells[finish]==1 and not t.cells[a])
    assert(#v.orders==1 and v.map.queue[b]==old and #G.restore(G.pack(v)).orders==1)
    assert(B.apply_gather(v,t) and #v.orders==3 and v.map.queue[b]==old)
    t=gather(v,start,a,b,start)
    assert(t.count==2 and t.cells[b]==-1 and #v.orders==3)
    assert(E.mark(v,b,false) and E.mark(v,b,true)) -- A replacement job must survive.
    assert(B.apply_gather(v,t) and v.map.queue[b] and v.map.queue[finish] and not v.map.queue[start])
    t=gather(v,a)
    W.change(v,a,15)
    assert(not B.apply_gather(v,t) and not v.map.queue[a])
end
for _,id in ipairs({"quarry","mine"}) do
    local v=G.new()
    local k=W.key(1,0)
    assert(E.place(v,id,k,true))
    W.near(v,k,G.data.building[id].radius,function(tile)
        if tile.kind=="stone" or tile.kind=="ridge" or tile.kind=="ore" then W.change(v,tile.k,0) end
    end)
    local first,last=W.key(2,0),W.key(2,1)
    for _,key in ipairs({first,last}) do v.map.tiles[key].kind=id=="mine" and "ore" or "stone" end
    local t=gather(v,first,last,first)
    assert(t.count==1 and t.cells[first]==1 and t.cells[last]==0 and #v.orders==0)
    assert(not W.protected(v,last))
    local ok,note=B.apply_gather(v,t)
    assert(ok and note:find("Last outcrop") and v.map.queue[first] and W.protected(v,last))
    assert(not B.apply_gather(v,gather(v,last)) and #v.orders==1)
    assert(E.mark(v,first,false))
    t=gather(v,last,first)
    assert(t.cells[first]==0 and t.cells[last]==1)
    assert(E.mark(v,first,true))
    assert(not B.apply_gather(v,t) and not v.map.queue[last])
end
print("Gather previews, mixed and repeated tiles, changed orders and final outcrops passed")

-- Exercise the same movement, dawn, brush and survey code as the valley.
local G=require("sim.game")
local W,E,P,Play=G.world,G.work,G.paths,require("tests.play")
local function reload(s)
    local tmp=os.tmpname()
    require("tests.export")(s,tmp)
    local saved=require("tests.import")(tmp)
    os.remove(tmp)
    return saved
end
local function trip(s,from,to,stroll,freight)
    local p={k=from,sick=0,freight=freight}
    for _=1,40 do if W.walk(s,p,to,stroll) then return end end
    error("Unreachable destination")
end
local k,mid,far=W.key(1,0),W.key(2,0),W.key(3,0)
do
    local B,Book=require("sim.brush"),require("sim.pathbook")
    local s=G.new()
    assert(#Book.report(s).formed==0)
    s.tracks[k]=W.path_marks;s.tracks[mid]=W.path_marks
    Play.run(s,1)
    assert(s.pathNotice and W.formed(s,k)==1 and W.formed(s,mid)==1)
    s.tracks[far]=W.path_marks
    Play.run(s,1)
    local n=0
    for _,log in ipairs(s.journal) do if log.kind=="path" then n=n+1;assert(log.k==k) end end
    assert(n==1)
    local rows=Book.report(reload(s)).formed
    assert(#rows==3 and rows[1].k==far and rows[1].day==2 and rows[2].k==k and rows[3].k==mid)
    local ok,_,stroke=B.apply(s,B.visit(s,nil,k))
    assert(ok and not W.formed(s,k))
    assert(B.undo(s,stroke) and W.formed(s,k)==1)
    assert(E.place(s,"cabin",k))
    s=reload(s)
    assert(not W.formed(s,k) and E.remove(s,k) and W.formed(s,k)==1)
    assert(E.road(s,k,false) and E.road(s,k,true))
    assert(not W.formed(s,k) and #Book.report(s).formed==2)
end
do
    local s=G.new()
    s.tracks=nil -- pre-footpath journal
    s=reload(s)
    local _,before=W.path(s,W.center,far)
    assert(before==3)
    for day=1,32 do
        trip(s,W.center,far,false,true)
        assert(not s.roads[k] and not s.roads[mid] and not s.roads[far])
        assert(s.tracks[k]==s.tracks[mid] and s.tracks[mid]==s.tracks[far])
        W.paths_at_dawn(s)
        if day==15 then s=reload(s);assert(s.tracks[k]>=W.faint_marks) end
    end
    assert(s.roads[k] and s.roads[mid] and s.roads[far] and not next(s.tracks))
    local _,after=W.path(s,W.center,far)
    assert(math.abs(after-before*W.road_cost(s))<1e-6 and after<before)
    assert(E.road(s,mid,false))
    s=reload(s)
    for day=1,45 do
        trip(s,W.center,far)
        W.paths_at_dawn(s)
    end
    assert(not s.roads[mid] and s.roads[k] and s.roads[far])
    assert(P.lay(s,assert(P.plan(s,k,far))) and s.roads[mid])
    assert(P.undo(s) and s.tracks[mid]==-1 and not s.roads[mid])
    assert(E.road(s,mid,true) and not s.tracks[mid])
end
-- A delivery every eight days leaves a lasting trail only after Cobbled
-- paths. Two daily strolls along the next tile still fade overnight.
for _,learned in ipairs({false,true}) do
    local s=G.new()
    if learned then s.tech.roads=true end
    for day=1,128 do
        s.day=day
        if day%8==0 then trip(s,W.center,k,false,true) end
        trip(s,far,mid,true);trip(s,far,mid,true)
        assert(not s.roads[k])
        W.paths_at_dawn(s)
        assert(not s.roads[mid] and not s.tracks[mid])
        if day==64 then
            local marks=s.tracks[k]
            s=reload(s)
            assert(s.tracks[k]==marks and (not learned or marks%1==.5))
        end
    end
    if learned then
        assert(W.formed(s,k)==128 and not s.tracks[k])
        assert(E.road(s,k,false))
        for i=1,30 do trip(s,W.center,k) end
        W.paths_at_dawn(s)
        assert(s.tracks[k]==-1 and not s.roads[k])
    else assert(not s.roads[k]) end
end
do
    local s=G.new()
    local t=G.data.tech.roads
    s.tech.trails=true;s.ideas=t.cost
    assert(G.core.learn(s,"roads"))
    Play.run(s,t.days)
    assert(s.tech.roads)
    local start=s.day
    trip(s,far,mid)
    for day=1,32 do
        s.day=start+day
        trip(s,W.center,k)
        W.paths_at_dawn(s)
        if day==12 then assert(not s.roads[k]) end
        if day==13 then assert(W.formed(s,k)==start+13) end
    end
    assert(not s.tracks[mid] and not s.roads[mid],"Abandoned track did not fade")
end
do
    local s=G.new()
    for day=1,100 do
        trip(s,W.center,k,true)
        W.paths_at_dawn(s)
    end
    assert(not s.roads[k] and not s.tracks[k])
    for i=1,9 do trip(s,W.center,k) end
    local marks=s.tracks[k]
    assert(marks>=W.faint_marks)
    local p=assert(P.plan(s,W.center,k))
    assert(P.lay(s,p) and not s.tracks[k] and s.roads[k])
    s=reload(s)
    assert(P.undo(s) and s.tracks[k]==marks and not s.roads[k])
    for i=1,marks do W.paths_at_dawn(s) end
    assert(not s.tracks[k])
    -- A survey or a full day's load cannot override new works or terrain.
    for i=1,30 do trip(s,W.center,far) end
    assert(E.place(s,"cabin",k))
    W.change(s,mid,30)
    W.change(s,far,-1)
    W.paths_at_dawn(s)
    assert(not next(s.tracks) and not s.roads[k] and not s.roads[mid] and not s.roads[far])
    local site=s.map.sites[1]
    local span=W.span(s,W.center,true)
    assert(E.place(s,"bridge",span.center,true))
    for i=1,40 do trip(s,span.near,span.far) end
    assert(s.tracks[span.far] and not s.tracks[span.near])
    assert(not s.tracks[span.center])
    for _,tile in ipairs(s.map.tiles) do
        if not W.allowed(s,"road",tile.k) then s.tracks[tile.k]=W.path_marks end
    end
    W.paths_at_dawn(s)
    assert(not s.roads[site] and not s.roads[span.center])
    for key in pairs(s.roads) do assert(W.allowed(s,"road",key)) end
end
-- Cancelling a pending build and undoing a survey should restore the
-- same patch of ground, even in the other order or after a reload.
for _,marks in ipairs({-1,152}) do
    for _,action in ipairs({"cancel","cancel first","undo first"}) do
        local s=G.new()
        s.tracks[mid]=marks
        if action~="cancel" then assert(P.lay(s,assert(P.plan(s,W.center,far)))) end
        assert(E.place(s,"cabin",mid))
        s=reload(s)
        Play.run(s,1)
        assert(not s.map.build[mid].done)
        if action=="undo first" then assert(P.undo(s));s=reload(s) end
        assert(E.remove(s,mid))
        if action=="cancel first" then s=reload(s);assert(P.undo(s)) end
        assert(not s.roads[mid] and s.tracks[mid]==marks)
    end
end
do
    local s=G.new()
    s.tracks[k]=W.faint_marks;s.tracks[mid]=-1
    local _,ground=G.supply.tree_options(s,{k=W.center})
    local options={}
    for _,key in ipairs(ground) do options[key]=true end
    assert(options[far] and not options[k] and not options[mid])
    -- Older saves can already have regrowth on a protected tile.
    W.change(s,mid,-1)
    local plan=assert(P.plan(s,W.center,mid))
    assert(plan.marks[mid]=="tree" and P.lay(s,plan))
    Play.run(s,6)
    assert(s.roads[mid] and not s.tracks[mid])
    s=reload(s)
    assert(P.undo(s) and not s.roads[mid] and s.tracks[mid]==-1)
end
do
    local s=G.new()
    local path,cost=W.path(s,W.center,far)
    assert(cost==3 and select(2,W.depot(s,far))==3)
    W.change(s,W.key(-14,-12),-1)
    assert(W.path(s,W.center,far)==path)
    for _,kind in ipairs({-1,32,0,-1,0}) do
        W.change(s,mid,kind)
        local expected=kind==-1 and 3.44 or 3
        assert(math.abs(select(2,W.path(s,W.center,far))-expected)<1e-6)
        assert(math.abs(select(2,W.depot(s,far))-expected)<1e-6)
    end
end
print("Tracks, light use, recovery, speed, hauling, protected ground, survey undo and reload passed")
local n=tonumber(arg[1]) or 32
local complete,tiles,first,longest,alive,saved=0,0,0,0,0,0
for i=1,n do
    local s=G.new(7346*i,(i-1)%4+1)
    local old={}
    for key in pairs(s.roads) do old[key]=true end
    local day
    Play.run(s,96,function(t,choice)
        if not choice and not day then
            for key in pairs(s.roads) do if not old[key] then day=s.day;break end end
        end
        return Play.basic(t,choice)
    end)
    if not s.over then alive=alive+1 end
    local added={}
    for key in pairs(s.roads) do
        assert(W.allowed(s,"road",key))
        if not old[key] then
            added[#added+1]=key
            assert(not s.tracks[key] and not s.map.tiles[key].kind)
        end
    end
    if #added>0 then
        day=day or s.day
        first=first+day;longest=math.max(longest,day)
        complete=complete+1;tiles=tiles+#added
        local cost=0
        local function commute()
            local sum=0
            for _,b in ipairs(s.buildings) do
                if b.done and b.staff>0 then
                    local _,d=W.path(s,b.k,W.center)
                    sum=sum+d*b.staff
                end
            end
            return sum
        end
        cost=commute()
        for _,key in ipairs(added) do s.roads[key]=nil end
        W.index(s)
        saved=saved+commute()-cost
    end
end
assert(complete>0 and saved>0)
print(string.format("%d/%d first winters survived, %d towns grew %d path tiles, first path mean day %.1f, latest day %d. %.1f travel ticks saved per one-way trip by all staffed posts combined.",alive,n,complete,tiles,first/complete,longest,saved))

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

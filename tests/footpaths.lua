-- Only a completed crossing leaves wear. Save and restore actual journeys.
local G=require("sim.game")
local W,E,Play=G.world,G.work,require("tests.play")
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
local function close(x,y) assert(math.abs(x-y)<1e-6) end
do
    local s=G.new()
    assert(not next(s.roads) and not next(s.tracks) and not next(s.traffic))
    assert(not E.road and not G.paths and not W.allowed(s,"road",k))
    local p=s.people[1]
    p.k=k;p.sick=0;p.trait=0
    assert(not W.walk(s,p,mid))
    close(W.position(s,p),1.5)
    assert(W.wear(s,k,mid)==0)
    trip(s,mid,k)
    close(1/W.step_cost(s,k,mid),1.015)
    close(W.position(s,p),1.5)
    s=reload(s)
    p=s.people[1]
    close(W.position(s,p),1.5)
    assert(W.walk(s,p,mid) and p.k==mid)
    close(1/W.step_cost(s,mid,k),1.03)
    assert(W.step_cost(s,mid,far)==1)
    for i=1,32 do trip(s,k,mid) end
    close(1/W.step_cost(s,mid,k),1.45)
    -- A third walker gets the actual speedup on the first tick.
    p={k=k,sick=0}
    assert(not W.walk(s,p,mid))
    close(W.position(s,p),1+.5*1.45)
    s.tech.roads=true;W.index(s)
    close(1/W.step_cost(s,k,mid),1.60)
end
for _,direction in ipairs({1,-1}) do
    local s=G.new()
    local p={k=mid,sick=0,stepFrom=mid,px=2,py=0}
    local goal=far+W.N*direction
    assert(not W.walk(s,p,goal))
    local x,y=require("view.stride").sample(s,p,.5)
    close(x,2+.25/math.sqrt(2));close(y,direction*.25/math.sqrt(2))
    assert(not W.walk(s,p,goal) and W.walk(s,p,goal))
    assert(W.wear(s,mid,goal)==8)
end
for _,learned in ipairs({false,true}) do
    local s=G.new()
    if learned then
        local t=G.data.tech.roads
        s.tech.trails=true;s.ideas=t.cost
        assert(G.core.learn(s,"roads"))
        Play.run(s,t.days)
        assert(s.tech.roads)
    end
    local days=learned and 16 or 27
    local start=s.day
    for day=1,days do
        s.day=start+day
        trip(s,mid,far,false,true)
        trip(s,k,W.center,true);trip(s,W.center,k,true)
        assert(not s.roads[mid])
        W.paths_at_dawn(s)
        assert(W.wear(s,k,W.center)==0)
        if day==8 then s=reload(s) end
    end
    assert(W.formed(s,mid)==s.day and W.formed(s,far)==s.day)
    assert(1/W.step_cost(s,mid,far)>=1.3)
    for _=1,40 do trip(s,far,mid) end
    local old=W.step_cost(s,mid,far)
    for day=1,120 do
        W.paths_at_dawn(s)
        local cost=W.step_cost(s,mid,far)
        assert(cost>old and cost<=1)
        old=cost
        if day==50 then
            s=reload(s)
            assert(not s.roads[mid] and s.tracks[mid]>=W.faint_marks)
        end
    end
    assert(old==1 and not s.tracks[mid] and not s.roads[far])
end
do
    -- Parallel trails have no rungs. If all four sides really are used,
    -- draw three, hiding the weakest with stable ties in either direction.
    local s=G.new()
    local a,b,c,d=mid,far,far+W.N,mid+W.N
    for i=1,25 do W.tread(s,a,b);W.tread(s,c,d) end
    assert(W.link(s,a,b)>0 and W.link(s,c,d)>0 and W.link(s,a,d)==0 and W.link(s,b,c)==0)
    for i=1,25 do W.tread(s,b,c);W.tread(s,d,a) end
    local square={a,b,c,d,a}
    local visible=0
    for i=1,4 do
        local x,y=square[i],square[i+1]
        assert(W.wear(s,x,y)==200 and W.link(s,x,y)==W.link(s,y,x))
        if W.link(s,x,y)>0 then visible=visible+1 end
    end
    assert(visible==3)
    for i=2,4 do W.tread(s,square[i],square[i+1]) end
    assert(W.link(s,a,b)==0 and W.wear(s,a,b)==200)
    -- A loop on the two diagonal axes still forms a square on screen.
    for y=2,4 do for x=-8,-6 do W.change(s,W.key(x,y),0) end end
    local k=W.key(-7,3)
    square={k-1,k+W.N,k+1,k-W.N,k-1}
    visible=0
    for i=1,4 do
        for _=1,25 do W.tread(s,square[i],square[i+1]) end
    end
    for i=1,4 do
        if W.link(s,square[i],square[i+1])>0 then visible=visible+1 end
    end
    assert(visible==3)
end
do
    local s=G.new()
    local goal=far+W.N
    for i=1,30 do W.tread(s,mid,goal) end
    W.paths_at_dawn(s)
    assert(s.roads[goal] and s.roads[mid])
    assert(E.place(s,"cabin",far))
    assert(not s.roads[goal] and not s.tracks[mid] and W.wear(s,mid,goal)==0)
    assert(E.remove(s,far))
    assert(W.step_cost(s,mid,goal)==math.sqrt(2))
    W.change(s,far,-1)
    W.tread(s,mid,far);W.tread(s,mid,goal)
    assert(not next(s.traffic))
end
do
    local s=G.new()
    s.traffic=nil;s.pathHistory=nil;s.roads={[k]=true,[mid]=12};s.tracks={[far]=-1}
    s.lastPath={};s.lastTracks={}
    local tree=W.key(-4,0)
    assert(E.mark(s,tree))
    s.orders[1].pave=true
    local tools=s.stock.tools
    table.insert(s.orders,{kind="ridge",k=W.key(-13,2),pave=true})
    s=reload(s)
    assert(not s.lastPath and not s.lastTracks and not s.tracks[far])
    assert(#s.orders==1 and s.map.queue[tree] and not s.map.queue[tree].pave)
    assert(s.stock.tools==tools+1 and W.wear(s,k,mid)==W.full_marks)
    assert(not W.formed(s,k) and W.formed(s,mid)==12)
    s=reload(s)
    assert(s.stock.tools==tools+1)
    for day=1,120 do W.paths_at_dawn(s) end
    assert(not next(s.traffic) and not next(s.roads) and not next(s.tracks))
end
-- Follow the opening guide, including the second fisher. Compare the
-- same staffed commutes with and without the traffic the town created.
local n=tonumber(arg[1]) or 32
local complete,tiles,first,longest,alive,saved=0,0,0,0,0,0
for i=1,n do
    local s=G.new(7346*i,(i-1)%4+1)
    local day
    Play.run(s,96,function(t,choice)
        if choice then return Play.basic(t,true) end
        Play.basic(t,false)
        local pier=t.map.bytype.fish and t.map.bytype.fish[1]
        if pier and pier.want==1 then assert(E.staff(t,pier,1)) end
        if not day and next(t.roads) then day=t.day end
    end)
    if not s.over then alive=alive+1 end
    for key in pairs(s.roads) do
        assert(W.can_wear(s,key) and s.tracks[key]>=W.path_marks)
        tiles=tiles+1
    end
    if next(s.roads) then
        day=day or s.day
        first=first+day;longest=math.max(longest,day)
        complete=complete+1
        local function commute()
            local sum=0
            for _,b in ipairs(s.buildings) do
                if b.done and b.staff>0 then
                    local _,d=W.path(s,b.k,W.center)
                    sum=sum+d*b.staff/W.walk_speed
                end
            end
            return sum
        end
        local cost=commute()
        s.traffic={};W.reset_paths(s)
        local slow=commute()
        assert(slow>=cost-1e-6 and slow<=cost*1.45+1e-6)
        saved=saved+slow-cost
    end
end
print(("%d/%d first winters survived, %d towns grew %d path tiles. First path mean day %.1f, latest day %d. %.1f ticks saved per town on a one-way trip from each staffed post."):format(alive,n,complete,tiles,first/complete,longest,saved/n))
assert(alive==n and complete==n and saved>0)

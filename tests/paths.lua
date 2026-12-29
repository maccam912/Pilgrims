local G=require("sim.game")
local W,E=G.world,G.work
local count=tonumber(arg[1]) or 24
local function bridge(s,y)
    return E.place(s,"bridge",W.key(math.floor(W.river(s,y)+.5),y),true)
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
-- Independent Dijkstra search to check the A* cost on short trips.
local function reference(s,a,b)
    local frontier,seen={[a]=0},{}
    while next(frontier) do
        local k,cost=nil,math.huge
        for q,d in pairs(frontier) do
            if d<cost then k,cost=q,d end
        end
        if k==b then return cost end
        frontier[k]=nil;seen[k]=true
        for _,d in ipairs(W.directions) do
            local q=k+d
            if not seen[q] and W.can_step(s.map,k,q) then
                local price=cost+W.step_cost(s,k,q,b)
                if not frontier[q] or price<frontier[q] then frontier[q]=price end
            end
        end
    end
end
local function close(a,b) assert(math.abs(a-b)<1e-7,a.." differs from "..b) end
local function route(s,a,b)
    local path,cost=W.path(s,a,b)
    local back,other=W.path(s,b,a)
    assert(path and back and #path==#back)
    close(cost,other)
    local prev,sum=a,0
    for i,k in ipairs(path) do
        assert(prev==back[#path-i+1] and W.can_step(s.map,prev,k))
        sum=sum+W.step_cost(s,prev,k,b)
        prev=k
    end
    assert(prev==b)
    close(sum,cost)
    return path,cost
end
local function clearing()
    local s=G.new()
    for y=2,9 do for x=-14,-4 do W.change(s,W.key(x,y),0) end end
    return s
end
do
    local s=clearing()
    local a=W.key(-13,4)
    for _,d in ipairs({1,-1,W.N,-W.N,W.N+1,W.N-1,-W.N-1,1-W.N}) do
        local path,cost=route(s,a,a+d)
        assert(#path==1)
        close(cost,(math.abs(d)==1 or math.abs(d)==W.N) and 1 or math.sqrt(2))
    end
    local b=a+W.N+1
    for _,side in ipairs({a+1,a+W.N}) do
        assert(E.place(s,"cabin",side,true))
        assert(not W.can_step(s.map,a,b))
        local path,cost=route(s,a,b)
        assert(#path==2 and cost==2)
        assert(#route(s,a,side)==1)
        assert(E.remove(s,side))
        assert(#route(s,a,b)==1)
        W.change(s,side,-1)
        assert(#route(s,a,b)==2)
        W.change(s,side,0)
    end
    -- With equal alternatives the return trip has to take the same side.
    assert(E.place(s,"cabin",a+3,true))
    local detour,time=route(s,a+2,a+4)
    assert(#detour==4 and time==4) -- Walking around beats squeezing past.
    assert(select(2,route(s,a+2,a+3))==1) -- A visit to the cabin stays quick.
    local _,cost=route(s,a,a+7)
    close(cost,reference(s,a,a+7))
    local p=s.people[1]
    p.k=a;p.trait=0
    assert(not W.walk(s,p,b) and p.path[1]==b)
    assert(E.place(s,"cabin",a+1,true))
    assert(not W.walk(s,p,b) and p.path[1]==a+W.N)
    while not W.walk(s,p,b) do assert(p.k==a+W.N) end
    assert(W.wear(s,a,b)==0)
end
do
    -- A longer, busier detour wins on time. Even a tiny new imprint
    -- breaks an exact tie, including after both routes were cached.
    local s=clearing()
    local a=W.key(-13,5)
    local b=a+8
    local path,cost=route(s,a,b)
    close(cost,8)
    assert(path[1]==a+1)
    local tie=a+W.N+2
    local first=route(s,a,tie)[1]
    local alternate=first==a+1 and a+W.N+1 or a+1
    W.tread(s,a,alternate,true)
    assert(route(s,a,tie)[1]==alternate)
    for i=1,30 do
        W.tread(s,a,a+W.N+1)
        for k=a+1,b-2 do W.tread(s,k+W.N,k+W.N+1) end
        W.tread(s,b,b+W.N-1)
    end
    path,cost=route(s,a,b)
    assert(path[1]==a+W.N+1 and path[7]==b+W.N-1)
    close(cost,(6+2*math.sqrt(2))/1.45)
    close(cost,reference(s,a,b))
    for i=1,120 do W.paths_at_dawn(s) end
    close(select(2,route(s,a,b)),8)
end
do
    -- Load an old shift in which the middle of a 3x3 farm was skipped.
    local s=G.new()
    local k=W.key(-6,0)
    for y=-1,1 do for x=-1,1 do
        local q=k+x+y*W.N
        W.change(s,q,0)
        assert(E.place(s,"field",q,true,q==k and "flax" or "roots"))
    end end
    local field=s.map.build[k]
    field.priority=true
    field.wait="No route to storage"
    s.reassign=false
    s=G.restore(G.pack(s))
    field=s.map.build[k]
    assert(field.staff>0 and not field.wait)
    local play=require("tests.play")
    play.run(s,15)
    for _,b in ipairs(s.map.bytype.field) do assert(b.sown==1) end
    play.run(s,56)
    assert(field.harvest==1 and field.delivered==5 and s.stock.flax==field.yield)
end
do
    -- Two solid rings. No diagonal cuts, even when all exits are busy.
    local s=clearing()
    local k=W.key(-10,5)
    for y=-2,2 do for x=-2,2 do
        local q=k+x+y*W.N
        if q~=k then assert(E.place(s,"cabin",q,true)) end
    end end
    assert(W.access_warning(s,"cutter",k):find("Slower"))
    local path,cost=route(s,k+3,k)
    assert(#path==3 and path[1]==k+2 and path[2]==k+1 and cost==9)
    close(cost,reference(s,k+3,k))
    local p=s.people[1]
    p.k=k+3;p.trait=0
    assert(not W.walk(s,p,k))
    close(W.position(s,p),-7.125)
    s=G.restore(G.pack(s));p=s.people[1]
    for i=2,18 do assert(W.walk(s,p,k)==(i==18)) end
    assert(not s.tracks[k+2] and not s.tracks[k+1])
    assert(W.wear(s,k+1,k+2)==0 and W.can_deliver(s,k))
    assert(E.remove(s,k+1) and E.remove(s,k+2))
    -- The two approaches retain the imprint of the first crossing.
    close(select(2,route(s,k+3,k)),1+2/(1+W.bonus(s,8)))
end
do
    -- Gather, build on the cleared tile, then carry the first load out.
    local s=clearing()
    local k=W.key(-10,5)
    for _,d in ipairs(W.directions) do assert(E.place(s,"cabin",k+d,true)) end
    W.change(s,k,-1)
    assert(E.mark(s,k,true))
    local play=require("tests.play")
    play.run(s,8)
    assert(s.harvested==1 and not s.map.queue[k])
    assert(E.place(s,"cutter",k))
    play.run(s,15)
    local b=s.map.build[k]
    assert(b.done and b.delivered>0)
end
local total,far=0,0
for i=1,count do
    local s=G.new(i*6229,1+(i-1)%4,2,1+(i-1)%13)
    for _,k in ipairs(s.map.sites) do
        if s.map.tiles[k].far then assert(not W.path(s,W.center,k));far=far+1 end
    end
    assert(bridge(s,0))
    local goal=W.key(-6,i%9-4)
    for j=1,i%20 do W.tread(s,W.center,W.center-1) end
    local _,cost=route(s,W.center,goal)
    close(cost,reference(s,W.center,goal))
    for _,k in ipairs(s.map.sites) do
        route(s,W.center,k)
        total=total+1
    end
end
print(count,"maps matched Dijkstra.",total,"reversible site routes including",far,"across the river")
-- Pins still protect the last local deposit from suggested harvests.
for _,spec in ipairs({{3,"mine","ore"},{23,"quarry","stone"}}) do
    local seed,id,kind=unpack(spec)
    local s=G.new(seed,1,2)
    local k=assert(W.find_rock(s,id))
    local first=assert(G.outlook.nearest(s,kind))
    s.blueprint={k=k,id=id,pause=true}
    assert(W.pinned_outcrop(s)==first)
    local other=assert(G.outlook.nearest(s,kind))
    assert(other~=first)
    assert(E.mark(s,other,true) and W.allowed(s,id,k))
    assert(E.mark(s,first,true) and not W.allowed(s,id,k))
    assert(E.mark(s,first,false) and W.allowed(s,id,k))
end

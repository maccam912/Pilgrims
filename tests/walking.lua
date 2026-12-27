-- A fast carrier can cross several cobbled tiles per tick, including
-- both corners at the end of a bridge.
local G=require("sim.game")
local W,E,H=G.world,G.work,G.hamlets
local Stride=require("view.stride")
local abs=math.abs
local function reload(s)
    local file=os.tmpname()
    require("tests.export")(s,file)
    local loaded=require("tests.import")(file)
    os.remove(file)
    return loaded
end
local function sample(s,p,f,x,y)
    local u,v=Stride.sample(s,p,f)
    assert(abs(u-x)+abs(v-y)<1e-6,("at %g expected %g,%g got %g,%g"):format(f,x,y,u,v))
end
do
    local s=G.new()
    local p=s.people[1]
    p.path={W.key(0,1),W.key(1,1),W.key(2,1),W.key(2,2)}
    p.to=p.path[4]
    p.stepFrom=W.center;p.px=0;p.py=.5
    p.k=p.path[3];p.at=4;p.pace=.5
    local last=p.path[4]
    s.roads[last]=nil;W.change(s,last,0)
    sample(s,p,0,0,.5)
    sample(s,p,1/6,0,1)
    sample(s,p,.5,1,1)
    sample(s,p,5/6,2,1)
    sample(s,p,1,2,1.5)
    -- Switch jobs partway along an edge. Come back to the turn first.
    p.px=-.5;p.py=0
    sample(s,p,0,-.5,0)
    sample(s,p,.125,0,0)
    sample(s,p,.375,0,1)
    sample(s,p,.875,2,1)
    sample(s,p,1,2,1.5)
    p.stepFrom=p.path[2];p.px=1.25;p.py=1
    p.k=last;p.at=5;p.pace=0
    sample(s,p,0,1.25,1)
    sample(s,p,3/7,2,1)
    sample(s,p,1,2,2)
    local saved=G.restore(G.pack(s))
    sample(saved,saved.people[1],3/7,2,1)
end

-- An old path approached the bridge from the side, leaving two empty
-- squares between the lane and the far landing. Preserve only that link.
do
    local s=G.new(32935,3,2,5)
    local k=W.key(9,34)
    assert(E.place(s,"bridge",W.key(6,0),true))
    local span=W.span(s,W.key(6,0))
    local entry=W.key(7,1)
    local last=W.key(7,0)
    assert(span.far==W.key(8,0) and W.railing(s.map,last,entry))
    assert(E.place(s,"hamlet",k,true))
    local hall=s.map.build[k]
    local function lay(x,y)
        local key=W.key(x,y)
        if not s.map.build[key] then W.change(s,key,0);W.set_road(s,key,true) end
    end
    for x=1,5 do lay(x,0) end
    lay(7,1)
    local lane=assert(W.survey_path(s,entry,k,function(_,t)
        if t.y>0 and not t.wet and t.x~=8 then return 1 end
        if t.y>2 and not t.wet then return 1 end
    end))
    for _,v in ipairs(lane) do lay(W.xy(v)) end
    W.index(s)
    assert(not s.map.roadsHome[k])
    local function aligned(path,prev)
        for _,q in ipairs(path) do assert(not W.railing(s.map,prev,q));prev=q end
    end
    aligned(assert(W.path(s,W.center,entry)),W.center)
    local route=assert(G.paths.plan(s,W.center,entry))
    aligned(route.steps,W.center)
    assert(route.marks[span.far])
    hall.approach=nil;hall.journey=.5
    local p=s.people[1]
    p.k=last;p.path={entry};p.to=entry;p.at=1;p.pace=.1
    s=G.restore(G.pack(s))
    assert(not p.path and p.to==entry and p.k==last)
    assert(s.map.build[k].journey==.5 and not s.roads[span.far])
    aligned(assert(s.map.roadsHome[k]),k)
    s=G.restore(G.pack(s))
    aligned(assert(s.map.roadsHome[k]),k)
    W.set_road(s,entry,false);W.index(s)
    assert(not s.map.roadsHome[k] and not H.ready(s,s.map.build[k]))
end

local a={}
local steps,decks=0,0
for i=1,tonumber(arg[1]) or 26 do
    local s=G.new(i*6587,1+(i-1)%4,2,1+(i-1)%13)
    local r=W.span(s,W.center,true)
    assert(E.place(s,"bridge",r.center,true))
    s.tech.roads=true
    local from,to=r.near-W.N,r.far+W.N
    while s.map.tiles[from].wet do from=from-1 end
    while s.map.tiles[to].wet do to=to+1 end
    local p={id=i,k=from,sick=0,trait=1,freight=true}
    for _,k in ipairs({from,to,r.near,r.far}) do W.set_road(s,k,true) end
    W.index(s)
    for _,goal in ipairs({to,from}) do
        local lastX,lastY
        for step=1,30 do
            p.stepFrom=p.k;p.px,p.py=W.position(s,p)
            local arrived=W.walk(s,p,goal)
            for j=0,24 do
                a.part=j/24
                local x,y=Stride.view(a,s,p)
                if j==0 and lastX then assert(abs(x-lastX)+abs(y-lastY)<1e-6) end
                lastX,lastY=x,y
                local center,width=W.river(s,y)
                if abs(x-center)<width then
                    assert(abs(y)<=.22 and x>=s.map.tiles[r.near].x-.22 and x<=s.map.tiles[r.far].x+.22)
                    decks=decks+1
                end
                steps=steps+1
            end
            if arrived then break end
        end
        assert(p.k==goal)
    end
end
assert(decks>0)
print(steps.." samples, "..decks.." over water, job changes, bridge turns and legacy carts checked")

-- A shorter bridge opens while the builder is already on the road.
-- Preserve the current half-step until movement resumes, including on load.
do
    local s=G.new(239,2)
    local old=W.span(s,W.key(0,22),true)
    local new=W.span(s,W.center,true)
    assert(E.place(s,"bridge",old.center,true))
    local p=s.people[1]
    p.k=W.center;p.to=new.far;p.pace=.25;p.at=1;p.sick=0
    p.path=assert(W.path(s,p.k,p.to))
    local first=p.path[1]
    local length=#p.path
    assert(length>40)
    assert(E.place(s,"bridge",new.center,true))
    assert(p.replan and p.pace==.25 and p.path[1]==first)
    local loaded=reload(s)
    local other=loaded.people[1]
    local function walk(v,q)
        local x,y=W.position(v,q)
        q.stepFrom=q.k;q.px=x;q.py=y
        W.walk(v,q,new.far)
        sample(v,q,0,x,y)
        assert(q.path[1]==first and #q.path<length/2 and not q.replan)
        local crossed=false
        for _,k in ipairs(q.path) do
            if k==new.center then crossed=true end
            assert(k~=old.center)
        end
        assert(crossed)
        return table.concat(q.path,",")
    end
    assert(walk(s,p)==walk(loaded,other))
    assert(p.k==other.k and p.pace==other.pace)
end
do
    local s=G.new(239,2)
    local a,b=W.key(-22,0),W.key(-22,2)
    assert(E.place(s,"shed",a,true) and E.place(s,"shed",b,true))
    local p=s.people[1]
    p.k=W.key(-24,0);p.drop=a;p.to=a;p.pace=.32;p.at=1
    p.path=assert(W.path(s,p.k,a))
    p.load={log=7};p.loadsite=p.k;s.map.cargo.log=7
    assert(E.remove(s,a))
    assert(p.drop==b and p.load.log==7)
    local stock=s.stock.log
    for i=1,12 do
        assert(G.step(s))
        if not p.drop then break end
    end
    assert(not p.drop and p.k==b and s.stock.log==stock+7 and s.map.cargo.log==0)
end
print("Mid-trip bridge opening, reroute after reload and replacement depot checked")

-- Finishing the cabin leaves three builders just across the river. Reaching
-- the home bank from there takes a round trip via the old crossing 20 rows
-- away. Hire locals for the second bridge and for ordinary construction.
do
    local s=G.new(1)
    local old=W.span(s,W.key(0,-20),true)
    local span=W.span(s,W.center,true)
    local function tick(t)
        if t.event then assert(G.story.choose(t,0)) end
        assert(t.tick_count<350 and G.step(t))
    end
    local ok,why,saw=E.place(s,"sawyer",W.key(3,-1))
    assert(ok,why)
    while s.stock.plank<5 do tick(s) end
    assert(E.place(s,"bridge",old.center))
    while not s.map.far or s.stock.plank<5 do tick(s) end
    assert(E.staff(s,saw,-1))
    assert(E.place(s,"cabin",span.far))
    while not s.map.build[span.far].done do tick(s) end
    local detour=#W.path(s,span.far,span.near)
    assert(detour>40)
    local function start(t,id,k)
        assert(E.place(t,id,k))
        tick(t)
        assert(t.map.build[k].staff==3)
        for _,p in ipairs(t.people) do
            if p.job==k then
                assert(not t.map.tiles[p.k].far,"Builder sent on a detour via the old bridge")
                assert(p.to==span.near or p.k==span.near)
            end
        end
    end
    start(reload(s),"cabin",span.near)
    local before=s.tick_count
    start(s,"bridge",span.center)
    local loaded=reload(s)
    for i,p in ipairs(s.people) do assert(loaded.people[i].job==p.job) end
    while not s.map.bridges[span.center] do
        tick(s);tick(loaded)
        local b=s.map.build[span.center]
        assert(abs(loaded.map.build[span.center].remaining-b.remaining)<1e-6)
        if s.tick_count-before==G.data.ticks then assert(b.remaining<b.work) end
    end
    assert(loaded.map.bridges[span.center] and s.tick_count-before<detour)
end

-- Work in the other direction with two crossings open. The first three
-- people have walks of 2, 5 and 1 steps, including a worker partway over
-- the newer deck. The two tempting alternatives need 6 and 7 steps.
do
    local s=G.new(1)
    local old=W.span(s,W.key(0,-20),true)
    local close=W.span(s,W.key(0,-1),true)
    local site=W.span(s,W.center,true)
    assert(E.place(s,"bridge",old.center,true))
    assert(E.place(s,"bridge",close.center,true))
    assert(E.staff(s,s.map.bytype.gather[1],-1))
    local start={close.far-1,close.near,site.far+1,site.far+6,site.near}
    for i,p in ipairs(s.people) do p.k=start[i] or W.center end
    assert(E.place(s,"cabin",site.far))
    E.assign(s)
    for i,p in ipairs(s.people) do assert((p.job==site.far)==(i<=3)) end
end
print("Builder travel on both banks, multiple crossings and mid-construction reload checked")

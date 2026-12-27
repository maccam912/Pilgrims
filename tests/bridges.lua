-- Tap anywhere across a channel. Builders work from the home bank, then
-- both walkers and road surveys can use the entire crossing.
local G=require("sim.game")
local W,E=G.world,G.work
local function tick(s)
    if s.event then assert(G.story.choose(s,0)) end
    assert(G.step(s))
end
local function reload(s)
    local file=os.tmpname()
    require("tests.export")(s,file)
    local loaded=require("tests.import")(file)
    os.remove(file)
    return loaded
end
local function check(s,y)
    local x,width=W.river(s,y)
    local home=W.key(math.floor(x-width),y)
    local other=W.key(math.ceil(x+width),y)
    local center=W.key(math.floor(x+.5),y)
    local span=assert(W.span(s,center))
    assert(span.center==center and span.near==home and span.far==other)
    assert(s.map.tiles[home].bank and not s.map.tiles[home].far)
    assert(s.map.tiles[other].bank and s.map.tiles[other].far)
    assert(not W.span(s,home) and not W.span(s,other))
    assert(#span.tiles==other-home-1)
    for i,k in ipairs(span.tiles) do
        assert(k==home+i and s.map.tiles[k].wet and W.span(s,k)==span)
        assert(W.allowed(s,"bridge",k)==(math.abs(y)<W.R))
    end
    return span
end
local function build(s,span,fromFar,save)
    local first,last=span.tiles[1],span.tiles[#span.tiles]
    local start=s.tick_count
    local ok,why,b=E.place(s,"bridge",fromFar and last or first)
    assert(ok,why)
    assert(b.k==span.center and not s.map.far)
    assert(s.map.effects[#s.map.effects].k==first)
    for _,k in ipairs(span.tiles) do
        assert(s.map.build[k]==b and not s.map.bridges[k])
        assert(not W.allowed(s,"bridge",k) and not W.path(s,span.near,k))
    end
    assert(not G.paths.plan(s,span.near,span.far))
    local worked=false
    while not b.done do
        assert(s.tick_count-start<240,"Builders stalled in "..s.name)
        local before=b.remaining
        tick(s)
        for _,p in ipairs(s.people) do
            local t=s.map.tiles[p.k]
            assert(not t.wet and not t.far,"A settler crossed before the bridge opened")
            if p.job==b.k and not p.drop then
                assert(not p.to or p.to==span.near)
                if p.k==span.near and b.remaining<before then worked=true end
            end
        end
        if save and b.remaining<b.work*.6 then
            save=false
            s=reload(s)
            local loaded=assert(s.map.build[last])
            assert(loaded.k==b.k and math.abs(loaded.remaining-b.remaining)<.0001)
            assert(not s.map.far and not s.map.bridges[first])
            b=loaded
        end
    end
    assert(worked and s.map.far and W.count(s,"bridge")==1)
    local site=assert(G.story.charter.far_site(s))
    assert(site~=span.far and s.map.tiles[site].far and not s.map.tiles[site].kind)
    assert(not s.roads[site] and not s.tracks[site] and W.allowed(s,"shed",site))
    local walk=assert(W.path(s,span.near,span.far))
    -- A ruin at either end must still be searched before surveying a road.
    local route
    if G.paths.endpoint(s,span.near) and G.paths.endpoint(s,span.far) then
        route=assert(G.paths.plan(s,span.near,span.far))
    end
    for i,k in ipairs(span.tiles) do
        assert(walk[i]==k and s.map.bridges[k])
        if route then assert(route.marks[k]=="reuse") end
    end
    assert(walk[#span.tiles+1]==span.far and not E.remove(s,last))
    return s
end

-- Play the opening with real sawmill deliveries. The two wet tiles at
-- Alder Falls map to the same job even when cancelling from the other end.
local s=G.new(7346)
local span=check(s,0)
assert(span.near==W.key(5,0) and span.center==W.key(7,0))
assert(E.place(s,"sawyer",check(s,1).near))
while s.stock.plank<5 do assert(s.tick_count<200);tick(s) end
local before={log=s.stock.log,stone=s.stock.stone,plank=s.stock.plank}
assert(not W.span(s,0) and not E.place(s,"bridge",0))
assert(not E.place(s,"bridge",span.near) and not E.place(s,"bridge",span.far))
assert(not W.path(s,span.near,span.far))
assert(E.place(s,"bridge",span.tiles[1]))
assert(E.remove(s,span.tiles[2]))
for id,n in pairs(before) do assert(s.stock[id]==n) end
assert(not s.map.build[span.center] and not s.map.far)
s=reload(build(s,span,true,true))
assert(s.map.bridges[span.tiles[1]] and s.map.bridges[span.tiles[2]])
local ok,why,cabin=E.place(s,"cabin",span.far)
assert(ok,why)
local crossed={}
while not cabin.done do
    assert(s.tick_count<250)
    tick(s)
    for _,p in ipairs(s.people) do
        if p.job==cabin.k then crossed[p.k]=true end
    end
end
assert(crossed[span.tiles[1]] and crossed[span.tiles[2]] and crossed[span.far])
print("Alder Falls · sawmill, cancellation, two reloads and completed far-bank cabin at tick "..s.tick_count)

-- Legacy terrain regenerates a different river at distant rows. Loading
-- must keep the old anchor and the work remaining on this exact crossing.
local old=G.new(7346)
old.terrain_version=nil
old=G.restore(G.pack(old))
old.stock.plank=5
local legacy=check(old,-39)
old=reload(build(old,legacy,false,true))
assert(old.map.build[legacy.center].k==legacy.center and old.map.far)

-- On this bend the home landing is also the Potter's bank. Leave the
-- deposit available while the hamlet's cart travels across the apron.
do
    local v=G.new(4,4,2)
    local p=check(v,12)
    assert(v.map.tiles[p.near].site=="claybank" and not W.site_landing(v,p.near))
    assert(E.place(v,"bridge",p.center,true))
    local k=assert(G.hamlets.land.site(v,W.key(16,30),W))
    assert(E.place(v,"hamlet",k,true))
    local plan=assert(G.paths.plan(v,W.center,k))
    assert(plan.marks[p.near]=="reuse" and plan.marks[p.center]=="reuse")
    assert(G.paths.lay(v,plan))
    for n=1,240 do if v.map.roadsHome[k] then break end;tick(v) end
    v=reload(v)
    assert(not v.roads[p.near] and W.allowed(v,"claypit",p.near))
    local found
    for _,q in ipairs(v.map.roadsHome[k]) do if q==p.near then found=true end end
    assert(found)
    v.tech.earth=true;v.stock.plank=4
    assert(E.place(v,"claypit",p.near))
    assert(not v.map.roadsHome[k] and not W.site_landing(v,p.near))
    assert(E.remove(v,p.near) and v.map.roadsHome[k])
    assert(E.place(v,"claypit",p.near,true) and v.map.roadsHome[k])
    assert(not W.site_landing(v,p.near) and not v.roads[p.near])
end
-- A bridge-specific survey must keep the selected crossing when checked
-- again at confirmation, even when a different bridge is less expensive.
do
    local v=G.new(30,2)
    local p,other=check(v,12),check(v,0)
    assert(E.place(v,"bridge",other.center,true) and E.place(v,"bridge",p.center,true))
    local direct=assert(G.paths.plan(v,W.center,p.far))
    assert(direct.marks[other.center])
    local selected=assert(G.paths.plan(v,W.center,p.far,nil,p.tiles[1]))
    assert(selected.marks[p.center] and not selected.marks[other.center])
    assert(G.paths.lay(v,selected))
end
local count=tonumber(arg[1]) or 26
local rows,tiles,low,high=0,0,math.huge,0
for i=1,count do
    local valley=G.new(i*1733,1+(i-1)%4,2,1+(i-1)%13)
    local selected
    for y=-W.R,W.R do
        local q=check(valley,y)
        local n=#q.tiles
        if math.abs(y)<W.R then
            rows=rows+1;tiles=tiles+n
            low=math.min(low,n);high=math.max(high,n)
            if not selected or (i%2==0 and n>#selected.tiles or i%2==1 and n<#selected.tiles) then selected=q end
        end
    end
    valley.stock.plank=5
    build(valley,selected,i%2==0)
end
print(("%d crossings built · %d rows · %d wet tiles · spans of %d to %d"):format(count,rows,tiles,low,high))

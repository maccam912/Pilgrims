local G=require("sim.game")
local N=require("sim.neighbourhoods")
local W,C,D,E=G.world,G.core,G.data,G.work
local key=W.key
local function close(a,b)
    assert(math.abs(a-b)<1e-8,a.." ~= "..b)
end
local function place(s,id,x,y,order)
    local ok,why,b=E.place(s,id,key(x,y),not order)
    assert(ok,why)
    return b
end

-- Isolate every trade from site quality, weather and staffing changes.
local tested=0
for id,pair in pairs(N.partners) do
    assert(D.building[id].jobs>0)
    local s=G.new()
    local b=place(s,id,1,0)
    local base=E.rate(s,b)
    assert(base>0 and N.bonus(s,id,b.k)==0)
    local a=place(s,pair[1],1,-1)
    close(E.rate(s,b)/base,1.06)
    place(s,pair[1],2,0)
    close(E.rate(s,b)/base,1.06)
    local c=place(s,pair[2],2,-1)
    for _,q in ipairs({a,b,c}) do assert(N.bonus(s,q.type,q.k)==12,id) end
    close(E.rate(s,b)/base,1.12)
    assert(E.remove(s,c.k))
    close(E.rate(s,b),base*1.06)
    tested=tested+1
end
assert(tested==39)
print(tested,"workplaces checked both ways, including duplicate partners and removal")

do
    local s=G.new()
    local b=place(s,"bakery",-2,-1)
    local rate=E.rate(s,b)
    place(s,"mill",1,-2) -- just outside the circle
    place(s,"smith",-1,-1)
    close(E.rate(s,b),rate)
    local field=place(s,"field",1,-1,true) -- exactly three tiles
    assert(N.bonus(s,"bakery",b.k,true)==6)
    assert(N.bonus(s,"field",field.k,true)==12)
    close(E.rate(s,b),rate)
    close(E.rate(s,field),E.rate(s,{type="field",done=false}))
    assert(E.remove(s,field.k) and N.bonus(s,"bakery",b.k,true)==0)
    field=place(s,"field",1,-1,true)
    s=G.restore(G.pack(s))
    close(E.rate(s,b),rate)
    for _=1,120 do
        E.tick(s)
        if field.done then break end
    end
    assert(field.done)
    close(E.rate(s,b),rate*1.06)
    s=G.restore(G.pack(s))
    close(E.rate(s,b),rate*1.06)
    assert(E.remove(s,field.k))
    close(E.rate(s,b),rate)
    local span=W.span(s,W.center,true)
    assert(W.within(span.near,span.far,3))
    assert(E.place(s,"bridge",span.center,true))
    assert(E.place(s,"cutter",span.near,true))
    assert(E.place(s,"forester",span.far,true))
    assert(N.bonus(s,"cutter",span.near,true)==0)
end

-- The same miller, starting on site, still spends four grain for six
-- flour. The bonus shortens only the work part of the trip.
local function milling(n)
    local s=G.new()
    local mill=place(s,"mill",1,0)
    if n>=1 then place(s,"bakery",2,-1) end
    if n>=2 then place(s,"field",1,-2) end
    for _,b in ipairs(s.buildings) do b.want=b==mill and 1 or 0 end
    local p=s.people[1]
    p.k=mill.k;p.job=mill.k;p.skill="Food";p.practice=0
    s.weather=2;s.stock.grain=4
    E.assign(s)
    assert(p.job==mill.k)
    local work
    for tick=1,48 do
        E.tick(s)
        if tick==8 then s=G.restore(G.pack(s)) end
        if not work and mill.cycle==1 then
            work=tick
            assert(s.stock.grain==0 and s.stock.flour==0 and p.load.flour==6)
        end
        if mill.delivered==1 then
            assert(s.stock.flour==6)
            return work,tick-work
        end
    end
    error("Missing flour delivery")
end
local alone,walk=milling(0)
local pair,walk2=milling(1)
local trio,walk3=milling(2)
assert(alone==17 and pair==16 and trio==15)
assert(walk>0 and walk==walk2 and walk==walk3)
print("Milling ticks",alone,pair,trio,"delivery ticks",walk)

-- With three sowing days left, the same field can now finish on time.
-- The partners affect the work, never fertility or days of crop growth.
do
    local s=G.new()
    local b=place(s,"field",1,0)
    s.day=33;b.sown=.55;b.staff=1
    local quality=W.survey(s,b.k,b.type)
    assert(G.crops.risk(s,b))
    place(s,"mill",1,-1)
    assert(G.crops.risk(s,b))
    place(s,"bakery",2,-1)
    assert(not G.crops.risk(s,b))
    close(W.survey(s,b.k,b.type),quality)
    s.temp=15;s.weather=2;b.sown=1
    E.fields(s)
    close(b.growth,1/G.crops.days[b.crop])
end

do
    local s=G.new()
    local p=s.people[1]
    assert(p.home==key(-2,0))
    local heat=C.heat(s,p,-12)
    assert(heat>0 and N.bonus(s,"cabin",p.home)==0)
    local site=place(s,"cabin",-1,0,true)
    assert(N.bonus(s,"cabin",p.home,true)==5)
    close(C.heat(s,p,-12),heat)
    assert(E.remove(s,site.k))
    place(s,"cabin",-1,0)
    close(C.heat(s,p,-12),heat*.95)
    place(s,"house",-1,1)
    close(C.heat(s,p,-12),heat*.9)
    place(s,"rowhouse",-1,-1)
    close(C.heat(s,p,-12),heat*.9)
    s.day=72;s.stock.firewood=200
    C.house(s)
    s=G.restore(G.pack(s))
    local forecast=C.forecast(s,1)
    G.life.advance(s)
    close(s.fuel,forecast)
    close(s.stock.firewood,200-forecast)
end
print("Range, riverbanks, construction, saves and capped home heating passed")

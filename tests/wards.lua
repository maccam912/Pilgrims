-- Small controlled neighbourhoods for measuring the effect of each service.
-- Only the setup uses starter placements and stock. Service cycles use E.tick.
local G=require("sim.game")
local V=require("sim.wards")
local C,D,W,E,S=G.core,G.data,G.world,G.work,G.story
local key=W.key
local function base(id)
    local s=G.new(7346)
    for _,k in ipairs(D.stock_order) do s.stock[k]=0 end
    for _,k in ipairs({"tools","plank","glass","brick","gear","clock","cart","herbs","cloth","steel","stone","firewood","barrel"}) do s.stock[k]=170 end
    s.stock.coin=5200
    local ok,_,b=E.place(s,id,key(-2,2),true)
    assert(ok)
    for _,q in ipairs(s.buildings) do q.want=0 end
    b.want=1;b.priority=true
    return s,b
end
local function work(s,ticks)
    E.assign(s)
    for i=1,ticks do E.tick(s) end
end
-- An order can protect every unit even after the production target is met.
-- Only offer to change that order if it can pay for a whole cycle.
for _,row in ipairs({{"port","boat",1},{"lamp","lantern",1},{"station","cart",1},
        {"college","folio",1},{"clinic","herbs",1},{"tavern","ale",2},{"bath","firewood",2}}) do
    local kind,id,n=unpack(row)
    local town,b=base(kind)
    town.temp=12
    town.stock[id]=64
    local rule=G.orders.read(town,id)
    rule.keep=64
    assert(G.orders.set(town,id,rule))
    work(town,60)
    local label,missing,reserved,need=E.block(town,b)
    assert(label==D.item[id].name.." reserved" and not missing and reserved==id and need==n,kind)
    assert(b.cycle==0 and b.staff==0 and town.stock[id]==64)
    town.stock[id]=n-1
    local _,source,held=E.block(town,b)
    assert(source==id and not held)
    town.stock[id]=64
    b.wait="Needs "..D.item[id].name:lower()
    town=G.restore(G.pack(town))
    assert(b.wait==label and not town.reassign)
    rule.keep=64-n
    assert(G.orders.set(town,id,rule))
    work(town,96)
    assert(b.cycle==1 and town.stock[id]==64-n,kind)
    local f=E.services[kind]
    if f then
        -- A pause cancels renewal, never the benefits of a paid term.
        assert(b.until_day==town.day+f.days and E.staff(town,b,-1))
        town.day=town.day+1
        work(town,24)
        b.wait="Paused"
        town=G.restore(G.pack(town))
        assert(b.wait=="Active for "..C.units(f.days-1,"day") and b.staff==0)
        assert(W.active(town,nil,kind))
        local fish={type="fish",done=true,k=W.center}
        local rate=E.rate(town,fish)
        S.offers(town)
        local purse=town.purse
        town.day=b.until_day
        work(town,96)
        assert(b.wait=="Paused" and not W.active(town,nil,kind) and b.cycle==1 and town.stock[id]==64-n)
        if kind=="port" then
            S.offers(town)
            assert(purse-town.purse==420 and math.abs(rate/E.rate(town,fish)-1.3)<1e-6)
        end
    end
end
print("Service reserves, paid terms, fishing bonuses and caravan purses passed")
for _,kind in ipairs({"bath","hearthcourt"}) do
    local town,b=base(kind)
    local cost=kind=="bath" and 2 or 6
    town.temp=8;town.policy.reserve=30
    town.stock.firewood=30+cost-1
    work(town,60)
    assert(b.cycle==0 and b.wait=="Home fuel reserved" and town.stock.firewood==29+cost)
    if kind=="hearthcourt" then
        local missing,detail,home=V.shortfall(town,V.program(b,true),C)
        assert(missing=="Firewood · 1 short" and detail:find("30 for homes") and home)
    end
    town.temp=9
    assert(not E.block(town,b))
    town.temp=-8
    town.stock.firewood=30+cost
    town.rules={firewood={keep=31}}
    assert(E.block(town,b))
    town.rules.firewood.keep=25
    work(town,60)
    assert(b.cycle==1 and town.stock.firewood==30)
end
do
    -- A reserve can prevent opening even with all the goods in store.
    local town,hall=base("hearthcourt")
    local rule=G.orders.read(town,"plank")
    rule.keep=169
    assert(G.orders.set(town,"plank",rule))
    work(town,60)
    local missing,detail,_,held=V.shortfall(town,V.program(hall,true),C)
    assert(held=="plank" and select(3,E.block(town,hall))=="plank")
    assert(missing=="Planks · 1 short" and detail:find("1 free") and detail:find("169"))
    assert(V.status(town,hall,C)=="Planks reserved" and hall.cycle==0 and hall.staff==0)
    town.stock.plank=1
    assert(not select(4,V.shortfall(town,V.program(hall,true),C)))
    assert(V.status(town,hall,C)=="Planks · 2 short")
    town.stock.plank=170
    rule.keep=0
    assert(G.orders.set(town,"plank",rule))
    assert(V.status(town,hall,C)=="Needs a steward")
    E.assign(town)
    assert(hall.staff==1 and V.status(town,hall,C)=="Opening")
    work(town,60)
    assert(hall.cycle==1 and hall.staff==0 and V.status(town,hall,C):find("Shared fires"))

    -- Turning off renewal and switching the next program leave the
    -- current paid service in place, even through a reallocation.
    local last=hall.until_day
    assert(E.staff(town,hall,-1) and E.cycle(town,hall))
    work(town,20)
    assert(hall.active_program==1 and hall.recipe==2 and hall.until_day==last)
    assert(V.status(town,hall,C):find("Renewal off"))
    assert(V.power(town,town.people[1].home,"hearthcourt",1)==.23)
    town.day=last
    work(town,60)
    assert(hall.cycle==1 and not V.active(town,hall) and V.status(town,hall,C)=="Service paused")
    assert(E.staff(town,hall,1))
    work(town,60)
    assert(hall.cycle==2 and V.status(town,hall,C):find("Visiting nurses"))
end
local s,b=base("hearthcourt")
local t=key(2,1)
assert(not W.allowed(s,"grange",t))
local p=s.people[1]
local need=C.heat(s,p,-13)
assert(W.survey(s,b.k,b.type)==1)
work(s,96)
assert(b.cycle==1 and V.active(s,b))
assert(s.stock.plank==168 and s.stock.firewood==164)
local served=C.heat(s,p,-13)
assert(math.abs(1-served/need-.23)<.00001)
assert(not V.upgrade(s,b,C,W,true))
E.cycle(s,b)
assert(V.power(s,p.home,"hearthcourt",1)>.2)
s.day=s.day+24; work(s,96)
assert(V.power(s,p.home,"hearthcourt",2)==.48)
for i=1,7 do
    s.day=s.day+24;work(s,96)
end
local renewal=b.until_day
local reserve=G.orders.read(s,"plank")
reserve.keep=170
assert(G.orders.set(s,"plank",reserve))
assert(V.upgrade(s,b,C,W,true))
assert(V.level(b)==2 and V.radius(b)==8 and b.cycle==9)
assert(V.bonus(b,V.program(b))==59 and b.until_day==renewal and V.active(s,b))
assert(not V.upgrade(s,b,C,W,true))
-- Two identical strips of farmland. Irrigation serves only one of them.
local g,guild=base("grange")
local field=key(1,2)
local outside=key(-12,0)
for _,k in ipairs({field,outside,key(-1,2),key(0,2)}) do E.place(g,"field",k,true) end
local inside0=W.survey(g,field,"field")
local outside0=W.survey(g,outside,"field")
work(g,96)
local factor=W.survey(g,field,"field")/inside0
assert(math.abs(factor-1.21)<1e-6 and W.survey(g,outside,"field")==outside0)
local function wear(protected)
    local state,v=base("artificers")
    for i,id in ipairs({"quarry","kiln","smith"}) do
        local _,_,q=E.place(state,id,key(i-2,2),true)
        q.want=0
    end
    E.cycle(state,v);work(state,72)
    assert(v.active_program==2)
    v.want=0
    if not protected then v.until_day=state.day end
    local smith=state.map.bytype.smith[1];smith.want=1
    state.stock.ore=44;state.stock.log=41;state.stock.tools=5
    state.wear=0;work(state,90)
    return state.wear
end
local plain,special=wear(false),wear(true)
assert(plain>0 and plain==2*special,plain.." "..special)
print(("Level-one district services · heat %.0f%% less · irrigated yield %.0f%% higher · tool wear %.0f%% less"):format(100*(1-served/need),100*(factor-1),100*(1-special/plain)))

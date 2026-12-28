-- Live recipe and guild choice coverage on all four seasonal calendars.
local G=require("sim.game")
local E,Q,W,C,D,O=G.work,G.supply,G.world,G.core,G.data,G.workorders
local s=G.new(7346)
local function build(id,x,y)
    local ok,why,b=E.place(s,id,W.key(x,y),true)
    assert(ok,why);return b
end
local count,routes=0,0
do
    local v=G.new()
    local initial=C.foodcap(v)
    assert(E.place(v,"barn",W.key(2,1),true))
    for _,capacity in ipairs({450,650}) do
        assert(C.foodcap(v)==initial+capacity)
        assert(C.building_description(v,"barn"):find(tostring(capacity)))
        v.tech.icehouse=true
    end
end
for i=1,4 do
    s.day=(i-1)*24
    for _,id in ipairs(D.stock_order) do
        if id~="coin" then
            count=count+1
            assert(Q.sources[id],id)
            for j,route in ipairs(Q.sources[id]) do
                routes=routes+1
                local f=Q.details(s,id,j)
                assert(f.route==route and (route.harvest or f.output>0))
                assert(#f.inputs<=4)
                for _,m in ipairs(f.inputs) do assert(m.need>0 and Q.sources[m.id]) end
            end
            local p=O.plan(s,id,93)
            local used={}
            for j,row in ipairs(p.rows) do
                assert(not used[row.id] and row.need>0)
                used[row.id]=true
                if row.recipe then
                    for key in pairs(row.recipe.need) do assert(not used[key],"Cycle at "..id) end
                end
            end
            assert(p.rows[1].id==id and p.rows[1].short==93)
        end
    end
end
assert(count==48*4)
print(count/4,"goods",routes/4,"methods per season")
-- A field farther down the list can already be committed to flax.
do
    local v=G.new()
    local k=W.key(2,0)
    assert(E.place(v,"field",W.key(1,0),true))
    assert(E.place(v,"field",k,true))
    for _,b in ipairs(v.map.bytype.field) do b.sown=1;b.growth=.5 end
    assert(Q.status(v,"flax",E)=="Change recipe")
    assert(Q.use(v,k,"flax",1))
    v=G.restore(G.pack(v))
    local info=Q.details(v,"flax")
    assert(info.sites[1].k==k and info.matching==0 and info.scheduled==1)
    assert(Q.status(v,"flax",E)=="Next spring")
    assert(Q.use(v,k,"grain",1))
    assert(Q.status(v,"flax",E)=="Change recipe")
end
local fold=build("fold",2,0)
assert(Q.consumers(s,"grain")[1].site==fold)
assert(Q.details(s,"wool").inputs[1].id=="grain")
s.day=0
assert(#Q.consumers(s,"grain")==0)
assert(#Q.details(s,"wool").inputs==0)
local field=build("field",2,1)
E.assign(s)
assert(Q.use(s,field.k,"grain",1));assert(field.crop=="grain")
field.sown=.6
assert(Q.use(s,field.k,"flax",1));assert(field.next_crop=="flax" and field.crop=="grain")
local smith=build("smith",2,2)
local smoke=build("smoke",2,3)
local forge=build("steelworks",2,4)
s.stock.meat=5;s.stock.fish=2;s.stock.coal=2
assert(Q.select(s,"tools").number==3)
assert(Q.details(s,"tools").recipe.need.coal and Q.details(s,"smoked").recipe.need.meat)
s.rules={meat={keep=5},coal={keep=2}}
assert(Q.details(s,"tools").recipe.need.log and Q.details(s,"smoked").recipe.need.fish)
assert(Q.use(s,forge.k,"tools",4) and forge.recipe==2)
assert(not Q.use(s,smith.k,"tools",4))
assert(Q.select(s,"tools",nil,forge.k).index==4)
s=G.new(7346)
local orchard=build("orchard",1,0)
local garden=build("wintergarden",2,0)
orchard.priority=true
assert(Q.use(s,garden.k,"apple",2))
assert(Q.details(s,"apple").example==garden and Q.details(s,"apple",nil,orchard.k).example==orchard)
garden.want=0
assert(Q.status(s,"apple",E)=="Tend in summer")
s.day=48;garden.want=1
assert(Q.details(s,"apple").example==orchard)
local growing=build("field",1,2)
local ripe=build("field",2,2)
growing.sown=1;growing.growth=.7;growing.priority=true
ripe.sown=1;ripe.growth=1
assert(O.plan(s,"roots",5).posts[1]==ripe)
assert(Q.use(s,growing.k,"flax",1) and growing.next_crop=="flax" and growing.crop=="roots")
-- A planting shift produces no logs. Follow the first sapling through a
-- save, its last day of growth and the crew's first cut.
do
    local P=require("tests.play")
    s=G.new(7346)
    local k=W.key(2,0)
    local trees=W.tree_options(s,k)
    assert(#trees>0)
    for _,t in ipairs(trees) do assert(E.mark(s,t,true)) end
    assert(E.place(s,"forester",k))
    local b=s.map.build[k]
    local function idle(label)
        local status,ready=Q.status(s,"log",E)
        assert(status==label and not ready,status)
        return select(2,Q.forester(s,b,E.block(s,b)))
    end
    P.run(s,2)
    assert(b.done and b.staff==1 and idle("Planting"))
    P.run(s,6)
    assert(b.cycle>1 and not b.produced.log)
    local due=math.huge
    W.near(s,k,D.building.forester.radius,function(t)
        if t.grows then due=math.min(due,t.grows) end
    end)
    assert(due<math.huge and idle("Tree in "..C.units(due-s.day,"day")):find("planting"))
    s=G.restore(G.pack(s));b=s.map.build[k]
    assert(E.staff(s,b,-1));idle("Paused")
    assert(E.staff(s,b,1))
    s.limits.log=0;E.assign(s);idle("Stock target met")
    s.limits.log=nil;idle("Needs workers")
    E.assign(s)
    P.run(s,due-s.day-1)
    assert(idle("Tree in 1 day"):find("matures in 1 day") and not b.produced.log)
    P.run(s,1)
    assert(select(2,Q.status(s,"log",E)))
    P.run(s,3)
    assert(b.produced.log>=6)
end
-- Distinguish blocked land and marked trees from a deliberate switch
-- to planting only. Clearing a mark restores the live source at once.
do
    s=G.new(7346)
    local b=build("forester",2,0)
    local trees,ground=Q.tree_options(s,b)
    for _,k in ipairs(trees) do assert(E.mark(s,k,true)) end
    E.assign(s)
    assert(Q.status(s,"log",E)=="Planting")
    assert(select(2,Q.forester(s,b)):find("Unmark"))
    assert(E.mark(s,trees[1],false) and select(2,Q.status(s,"log",E)))
    assert(E.cycle(s,b) and Q.status(s,"log",E)=="Plant only")
    assert(E.cycle(s,b) and select(2,Q.status(s,"log",E)))
    assert(E.mark(s,trees[1],true) and Q.status(s,"log",E)=="Trees marked")
    for _,k in ipairs(trees) do assert(E.mark(s,k,false));W.change(s,k,0) end
    assert(Q.status(s,"log",E)=="No trees to cut")
    assert(E.cycle(s,b))
    for _,k in ipairs(trees) do s.tracks[k]=W.faint_marks end
    for _,k in ipairs(ground) do s.tracks[k]=W.faint_marks end
    E.assign(s)
    assert(Q.status(s,"log",E)=="No planting space")
    s.tracks[ground[1]]=nil
    W.change(s,ground[1],s.day+7)
    assert(Q.status(s,"log",E)=="Tree in 7 days")
    assert(E.cycle(s,b) and Q.status(s,"log",E)=="No planting space")
end
-- Saplings across the river cannot be cut, even inside the work radius.
do
    s=G.new(7346)
    local span=W.span(s,W.key(0,-1),true)
    local b=build("forester",W.xy(span.near))
    local trees,ground=Q.tree_options(s,b)
    for _,k in ipairs(trees) do assert(E.mark(s,k,true)) end
    assert(W.within(span.near,span.far,D.building.forester.radius))
    W.change(s,span.far,s.day+1)
    W.change(s,ground[1],s.day+8)
    E.assign(s)
    assert(Q.status(s,"log",E)=="Tree in 8 days")
end
-- Trees already marked for builders cannot feed a forester's guild order.
s=G.new(7346)
local close=build("forester",2,0)
local woods=build("forester",-10,0)
close.priority=true
assert(Q.details(s,"log").example==close)
local trees=Q.tree_options(s,close)
assert(#trees>0)
for _,k in ipairs(trees) do assert(E.mark(s,k,true)) end
assert(O.plan(s,"log",6).posts[1]==woods)
-- On a cold day brickworks using charcoal beat a recipe that would
-- burn the last of the village's household fuel.
local charcoal=build("brickworks",1,0)
local wood=build("brickworks",2,1)
wood.priority=true;assert(E.cycle(s,wood))
s.temp=4;s.stock.firewood=30;s.stock.coal=2;s.stock.clay=5
assert(Q.details(s,"brick").example==charcoal)
s.temp=11
assert(Q.details(s,"brick").example==wood)
-- One available worker. In a cold snap the guild must staff the boiling
-- pan even with a starred sun pan and an earlier regular job at the hut.
s=G.new(7346)
for i=2,#s.people do s.people[i].away=true end
local sun=build("saltpan",1,0)
local boil=build("saltpan",2,0)
sun.priority=true;sun.want=2
assert(E.cycle(s,boil))
s.tech.guilds=true;s.temp=6;s.weather=2;s.stock.firewood=33
assert(O.start(s,"salt",5));E.assign(s)
assert(s.map.workorder.hold.firewood==3 and boil.staff==1 and sun.staff==0)
for _=1,60 do E.tick(s);if not s.workorder then break end end
assert(s.lastorder and s.lastorder.result=="filled" and s.stock.salt==5 and s.stock.firewood==30)
s.temp=20;s.weather=1
assert(Q.details(s,"salt").example==boil)
s.weather=2
assert(Q.details(s,"salt").example==sun)
-- The wool crew keeps working when meat cannot fit. Neither the food
-- limit nor a manual meat target should read as an active source of meat.
s=G.new(7346)
local sheep=build("fold",1,0)
s.stock.roots=C.foodcap(s);E.assign(s)
assert(sheep.staff==1 and Q.status(s,"meat",E)=="Food storage full")
assert(Q.first(s,sheep)=="meat" and E.product(s,sheep)=="wool")
assert(select(2,Q.status(s,"wool",E)))
for _=1,60 do E.tick(s);if s.stock.wool>0 then break end end
assert(s.stock.wool==2 and s.stock.meat==0 and not sheep.produced.meat)
s.stock.roots=0;s.limits.meat=0
assert(Q.status(s,"meat",E)=="Stock target met" and not E.block(s,sheep))
assert(E.product(s,sheep)=="wool")
s.limits.meat=nil
assert(select(2,Q.status(s,"meat",E)) and E.product(s,sheep)=="meat")
-- The first session and treatment used the last supplies. The village
-- still has the benefits until staff are needed for the next batch.
do
    s=G.new(7346)
    local college=build("college",1,0)
    local clinic=build("clinic",0,1)
    s.stock.folio=1;s.stock.herbs=1
    require("tests.play").run(s,3)
    assert(s.stock.folio==0 and s.stock.herbs==0)
    assert(E.block(s,college)=="In session" and E.block(s,clinic)=="Patients resting")
    require("tests.play").run(s,6)
    assert(select(2,E.block(s,college))=="folio" and select(2,E.block(s,clinic))=="herbs")
end
print("Seasonal alternatives, salt delivery by a single worker and joint output limits passed")
s=G.new(1)
for k in pairs(s.stock) do s.stock[k]=0 end
-- Two boats use 24 planks and six steel. Five saw loads use 15 logs.
-- Two furnace loads draw eight charcoal, demanding two more kiln loads.
local a=O.plan(s,"boat",2)
assert(a.book.log.need==21 and a.book.log.short==21 and #a.rows==10)
s.stock.log=17;s.rules={log={keep=6}}
s.map.cargo.log=3
local trace=O.plan(s,"boat",2)
assert(trace.book.log.short==7)
s=G.new(18)
local bakery=build("bakery",1,0)
local mill=build("mill",2,0)
local brewer=build("brewery",2,1)
s.stock.coin=300;s.stock.grain=8;s.stock.flour=0;s.stock.firewood=45
s.stock.bread=0
s.temp=4
assert(not O.start(s,"bread",13))
s.tech.guilds=true
for _,invalid in ipairs({-4,0,2.5,1000}) do assert(not O.start(s,"bread",invalid)) end
assert(not O.start(s,"coin",10))
local fee=O.price("bread",26)
assert(O.start(s,"bread",26));assert(s.stock.coin==300-fee and not O.start(s,"bread",1))
s.stock.grain=4
E.assign(s)
assert(E.block(s,brewer)=="Grain for guild")
assert(mill.staff==1 and bakery.staff==0)
brewer.priority=true
assert(not E.block(s,brewer))
brewer.priority=false
s.limits.flour=0
E.assign(s)
assert(C.target(s,"flour")==0 and E.block(s,mill)=="Stock target met")
s.limits.flour=nil
s.rules={grain={keep=4}}
E.assign(s)
assert(mill.wait=="Grain reserved" and C.spare(s,"grain")==0)
s.stock.grain=8;s.rules=nil
s.limits.ale=0
s.stock.firewood=30;s.stock.flour=4
E.assign(s)
assert(bakery.wait=="Home fuel reserved")
local flour=s.map.workorder.targets.flour
assert(flour and flour>0)
s.stock.flour=flour+5
assert(not O.plan(s,"bread",26).targets.flour)
s=G.restore(G.pack(s))
assert(s.map.workorder.targets.flour==flour and s.map.workorder.hold.grain==4)
s.stock.flour=0;s.stock.firewood=45
s=G.restore(G.pack(s))
assert(s.workorder.amount==26 and s.map.workorder.hold.grain==4)
C.adjust(s,"bread",1)
assert(s.workorder.done==0 and not s.totals.bread)
local tick=0
repeat
    E.tick(s);tick=tick+1
    if tick%12==0 then E.assign(s) end
until not s.workorder or tick>460
assert(s.lastorder and s.lastorder.result=="filled" and s.lastorder.done==26)
assert(s.totals.bread==26 and s.stock.bread==27 and s.totals.flour==12)
assert(not s.map.workorder and not s.workorder and not O.cancel(s))
assert(O.start(s,"bread",1));local coin=s.stock.coin
assert(O.cancel(s) and s.stock.coin==coin and s.lastorder.result=="cancelled" and not s.map.workorder)
assert(O.start(s,"bread",800));E.assign(s)
assert(C.target(s,"bread")==C.limit(s,"bread"))
s.day=s.workorder.finish;E.assign(s)
assert(not s.workorder and not s.map.workorder and s.lastorder.result=="expired")
assert(C.target(s,"bread")==180)
print("Two batches of bread from grain in",tick,"ticks. Assignment, floors, stars, automatic targets, imports, reload, expiry and cancellation passed.")
-- Older towns can have an exhausted mine or quarry. A second site,
-- builders gathering rock, and their last load in transit all still count.
for _,case in ipairs({{"ore","mine",3,-4,2,-3,5},{"stone","quarry",-1,4,-1,3,6}}) do
    local id,kind,x,y,bx,by,amount=unpack(case)
    s=G.new(7346)
    s.tech.guilds=true;s.stock.coin=200
    local old=build(kind,2,1)
    old.priority=true
    local rock=W.key(x,y)
    for _,t in ipairs(s.map.tiles) do
        if t.k~=rock and (t.kind==id or id=="stone" and t.kind=="ridge") then W.change(s,t.k,0) end
    end
    local live=build(kind,bx,by)
    assert(O.plan(s,id,4).posts[1]==live and O.valid(s,id,4))
    E.assign(s)
    assert(old.quality==0 and live.quality>0)
    assert(E.remove(s,live.k))
    assert(E.mark(s,rock,true))
    assert(O.valid(s,id,amount))
    for i=1,80 do
        E.tick(s)
        if s.map.cargo[id] then break end
    end
    assert(s.map.cargo[id]==amount and W.deposit(s,kind)=="exhausted")
    local silver=s.stock.coin
    assert(not O.valid(s,id,amount+1) and not O.start(s,id,amount+1))
    assert(not s.workorder and s.stock.coin==silver)
    assert(O.start(s,id,amount))
    s=G.restore(G.pack(s))
    for i=1,30 do E.tick(s);if not s.workorder then break end end
    assert(s.lastorder.result=="filled" and s.totals[id]==amount)
    assert(s.stock.coin==silver-O.price(id,amount))
    -- An older save may already have paid for an impossible order.
    -- Keep its progress and allow normal cancellation.
    s.workorder={id=id,amount=10,done=3,began=s.day,finish=s.day+O.term,price=O.price(id,10)}
    s=G.restore(G.pack(s))
    assert(G.story.trade(s,id,2,true))
    silver=s.stock.coin
    assert(s.workorder.done==3 and O.cancel(s) and s.stock.coin==silver)
    assert(not O.start(s,id,1) and s.stock.coin==silver and s.totals[id]==amount)
    if id=="ore" then
        -- Buying the requested good never counts. Imported ore can still
        -- feed a local smith and the smith's tools do count.
        build("smith",2,0)
        s.stock.ore=0
        assert(O.start(s,"tools",2))
        assert(G.story.trade(s,"ore",2,true) and s.workorder.done==0)
        for i=1,80 do E.tick(s);if not s.workorder then break end end
        assert(not s.workorder and s.lastorder.id=="tools" and s.lastorder.result=="filled")
    end
end
print("Guild deliveries from working sites, gathered rock, loads on the road and imported ingredients passed")
if arg[1] then
    s=require("tests.import")(arg[1])
    local P=require("tests.play")
    assert(s.province==4)
    local r=Q.details(s,"ink")
    assert(r.inputs[2].id=="honey" and r.inputs[2].missing==1 and r.inputs[2].keep==21)
    assert(Q.status(s,"ink",E)=="Honey reserved" and Q.status(s,"honey",E)=="Bees are resting")
    assert(s.totals.chart==198)
    assert(Q.use(s,s.map.bytype.surveyor[1].k,"chart",2))
    local plan=O.plan(s,"chart",46)
    assert(plan.book.honey.short==8 and plan.book.lens.short==0)
    local day=s.day
    assert(O.start(s,"chart",46))
    E.assign(s)
    if arg[2] then require("tests.export")(s,arg[2]) end
    for _=1,96 do
        P.run(s,1)
        if not s.workorder then break end
    end
    assert(s.totals.chart>=244 and s.lastorder.result=="filled" and C.reserve(s,"honey")==21)
    print("Nine Reeds",s.totals.chart,s.day-day,"days",s.lastorder.result,C.reserve(s,"honey"),"honey reserved")
end

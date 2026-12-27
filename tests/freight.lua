-- Two cargoes are waiting for a paused town. The new stock should start
-- one workshop and stop another, even before the player resumes the clock.
local G=require("sim.game")
local R,W,E=G.realm,G.world,G.work
local s=G.new(7346)
local other=G.new(6872,1,2,2)
local k=W.key(1,0)
assert(E.place(other,"cutter",k,true))
other.stock.log=0
other.limits.berries=other.stock.berries+5
other.tech.guilds=true
assert(G.workorders.start(other,"firewood",10))
E.assign(other)
assert(other.map.build[k].wait=="Needs logs" and other.map.bytype.gather[1].staff==1)
assert(other.map.workorder.book.log.short==2)
s.archives[2]=G.localstate(other)
s.realm.founded=2
assert(E.place(s,"station",k,true))
s.stock.coin=100
local money=s.stock.coin
for _,load in ipairs({{"log",20},{"berries",5}}) do
    local id,n=unpack(load)
    local ok,why,fee=R.freight(s,2,id,n)
    assert(ok,why)
    local stock=s.stock[id]
    assert(R.send(s,2,id,n))
    money=money-fee
    assert(s.stock[id]==stock-n and s.stock.coin==money)
end
assert(not R.send(s,2,"coin",1) and #s.realm.freight==2)
local due=s.realm.freight[1].due
assert(s.realm.freight[2].due==due)
require("tests.play").run(s,due)
assert(#s.realm.freight==2 and s.archives[2].stock.log==0)
local f=os.tmpname()
require("tests.export")(s,f)
s=require("tests.import")(f)
os.remove(f)
for visit=1,2 do
    assert(R.visit(s,2))
    assert(s.day==0 and s.tick==0 and s.realm.day==due)
    assert(s.stock.log==20 and s.stock.berries==s.limits.berries)
    assert(s.entries["+import"].log==20 and s.entries["+import"].berries==5)
    assert(not s.totals.log and not s.totals.berries and s.workorder.done==0)
    assert(#s.realm.freight==0 and R.collect(s)==0)
    local cutter,gather=s.map.build[k],s.map.bytype.gather[1]
    assert(not cutter.wait and cutter.staff==1 and cutter.cycle==0)
    assert(gather.wait=="Stock target met" and gather.staff==0)
    assert(s.map.workorder.book.log.short==0)
    assert(select(2,G.supply.status(s,"firewood",E)))
    if visit==1 then assert(R.visit(s,1)) end
end
print("Both shipments counted once, crews and guild plan updated before unpausing")

-- Goods that arrive on the first day of a season are already on hand
-- when the steward evaluates standing orders.
local C,P=G.core,require("tests.play")
local function shipment()
    local v=G.new(7346)
    v.realm.founded=2
    v.archives[2]=G.localstate(G.new(6872,1,2,2))
    v.stock.coin=500
    assert(R.send(v,2,"stone",10))
    return v,v.realm.freight[1].due,v.archives[2]
end
do
    local v,days,town=shipment()
    town.day=24-days;town.stock.stone=0;town.stock.coin=200
    town.chapterwork.stage=1
    assert(G.orders.set(town,"stone",{keep=0,mode=2,line=10,volume=4,requests=false}))
    assert(R.visit(v,2));P.run(v,days)
    assert(v.day==24 and v.stock.stone==10 and v.trades.total==0)
    assert(v.entries["+import"].stone==10 and #v.realm.freight==0)
end

-- The final day of a lost town must not leave prosperous days to count
-- again after reopening it. Cargo waits until the relief party gets there.
for _,healthy in ipairs({74,77,78}) do
    local v,due,town=shipment()
    P.run(v,due-1)
    town.day=95;town.chapterwork.healthy=healthy
    town.purse=98;town.bought={stone=1};town.stock.stone=0
    town.chapterwork.stage=1
    assert(G.orders.set(town,"stone",{keep=0,mode=2,line=49,volume=4,requests=false}))
    for _,p in ipairs(town.people) do p.lifespan=town.day-p.born+1 end
    assert(R.visit(v,2));P.run(v,1)
    assert(v.over and v.day==96 and v.realm.day==due and #v.realm.freight==1)
    assert(v.winters==1 and v.history[1].day==96 and v.history[1].people==0)
    assert(v.purse==98 and v.bought.stone==1 and not v.trades)
    assert(v.chapterwork.years==(healthy>=75 and 1 or 0) and v.chapterwork.healthy==0)
    if healthy~=78 then
        -- An older journal missing its final winter and year close.
        v.winters=0;v.history={}
        v.chapterwork.healthy=healthy;v.chapterwork.yearbook=nil;v.chapterwork.years=0
        if healthy==74 then v=G.restore(G.pack(v)) end
    end
    assert(R.visit(v,1))
    for i=1,24 do C.add_person(v,22) end
    for key,n in pairs(R.fare(v,2,1)) do v.stock[key]=math.max(n,v.stock[key]) end
    assert(R.found(v,2,1))
    assert(v.chapterwork.healthy==0 and #v.realm.freight==0 and v.chapterwork.received.stone==10)
    local last=G.prosperity.report(v,1)
    assert(last.good==healthy and last.elapsed==96 and last.marks[96]>=32)
    assert(G.prosperity.report(v).good==0 and v.chapterwork.years==(healthy>=75 and 1 or 0))
    assert(v.stock.stone==49 and v.trades.total==0 and v.purse==110 and not v.bought.stone)
    assert(v.winters==1 and #v.history==1 and v.history[1].day==96 and v.history[1].people==0)
    assert(v.entries["+found"].stone==39 and v.entries["+import"].stone==10)
    assert(G.story.trade(v,"stone",1,true))
    assert(R.visit(v,1) and R.visit(v,2))
    assert(#v.chapterwork.yearbook==1 and v.chapterwork.years==(healthy>=75 and 1 or 0))
    assert(v.bought.stone==1 and v.stock.stone==50 and #v.history==1)
end
do
    -- The last adult can leave after the morning health check.
    local v=G.new(7346)
    v.people={v.people[1],v.people[11],v.people[12]}
    v.mood=0;v.despair=11
    C.house(v);E.assign(v)
    P.run(v,1)
    assert(#v.people==2 and v.over and not G.step(v))
end
print("Seasonal restock, year-end loss, rescue and held cargo passed")

-- Pending partners are distinct senders of complete commercial wagons.
-- Gifts, split loads and cargo going the other way never qualify.
do
    local v=G.new(7346)
    for _,key in ipairs(G.data.stock_order) do
        local n=R.trade_load(key)
        if key=="coin" then
            assert(not n and not R.commercial{key=key,n=500})
        else
            assert(n>=1 and n<=R.capacity(v,key))
            assert(n*G.data.item[key].price>=80 and (n-1)*G.data.item[key].price<80)
            assert(R.commercial{key=key,n=n} and not R.commercial{key=key,n=n-1})
        end
    end
    for _,id in ipairs({2,3,4,5,13}) do v.archives[id]=G.localstate(G.new(6872,1,2,id)) end
    v.archives[2].over="Lost"
    v.chapterwork.routes[3]=2
    local function load(from,to,n,day,key)
        table.insert(v.realm.freight,{from=from,to=to,key=key or "stone",n=n,due=day})
    end
    load(4,1,20,9);load(4,1,21,7);load(4,1,99,1,"coin")
    load(5,1,10,4);load(5,1,11,5);load(5,3,20,3)
    local list,n=R.partners(v)
    assert(n==1 and #list==5 and list[1].id==5 and not list[1].due)
    assert(list[2].id==4 and list[2].due==7 and list[3].loads==2)
    assert(not list[4].open and not list[5].open)
    v.realm.day=9
    assert(R.collect(v)==5 and v.chapterwork.routes[4]==2 and not v.chapterwork.routes[5])
    assert(select(2,R.partners(v))==2)
    v.stock.cloth=60
    assert(R.suggest(v)=="cloth")
    v.rules={cloth={keep=53},stone={keep=v.stock.stone},log={keep=50}}
    v.stock.tools=400;v.stock.firewood=350;v.stock.bread=400
    assert(not R.suggest(v))
end
print("Trade thresholds, distinct senders, pass closures and suggested loads passed")

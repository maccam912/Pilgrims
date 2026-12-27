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

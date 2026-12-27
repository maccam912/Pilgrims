local G=require("sim.game")
local O,D,C,E,S,R=G.orders,G.data,G.core,G.work,G.story,G.realm
local s=G.new(7346)
local function order(k,keep,mode,line,volume,offers)
    local r=O.read(s,k)
    r.keep=keep;r.mode=mode or 1;r.line=line or 0;r.volume=volume or 2;r.requests=offers
    return O.set(s,k,r)
end
assert(not order("log",0,2,69))
assert(order("log",70))
local ok,_,b=E.place(s,"sawyer",G.world.key(1,2),true)
assert(ok and E.block(s,b)==nil)
s.stock.log=70
assert(E.block(s,b)=="Logs reserved")
assert(C.can(s,{log=7}) and not C.can(s,{log=7},true))
assert(order("fish",38))
for _,k in ipairs(D.food) do s.stock[k]=0 end
s.stock.fish=41;s.stock.bread=20
assert(C.eat(s,20)==20 and s.stock.fish==38 and s.stock.bread==3)
assert(C.eat(s,50)==41 and s.stock.fish==0)
s.chapterwork.stage=1
assert(not order("tools",25,3,10))
assert(not order("coin",25,2,10))
assert(order("coin",55))
assert(order("log",60,3,62,2))
assert(order("stone",0,2,50,2))
s.stock.log=90;s.stock.stone=0;s.stock.coin=55
s.offers={};s.purse=18
local cost=S.market(s,"stone")
local _,pay=S.market(s,"log")
O.season(s,S)
local sold=math.min(20,math.floor(18/pay))
assert(s.stock.log==90-sold and s.purse==18-sold*pay)
assert(s.stock.coin>=55 and s.stock.stone==math.floor(sold*pay/cost))
assert(#s.trades.list==2 and s.trades.total==s.stock.coin-55)
local missed=O.receipt(s).missed
assert(#missed==2 and missed[1].id=="log" and missed[1].n==sold and missed[1].need==20)
assert(missed[1].why=="Merchant short on silver" and missed[2].why=="Treasury reserve")
assert(missed[2].n==s.stock.stone and missed[2].need==20)
assert(not s.totals.stone)
local r=O.read(s,"log")
r.mode=1;assert(O.read(s,"log").mode==3)
s.day=72
s.stock.coin=1000
s.stock.firewood=math.floor(C.forecast(s,18))+6
s.stock.bread=math.floor(C.consumption(s)*14)+4
s.stock.tools=4
assert(order("firewood",0,3,0,4,true))
assert(order("bread",0,3,0,4,true))
assert(order("tools",0,3,0,4,true))
assert(order("log",40,1,0,1,true))
s.offers={{id="tools",n=2,pay=40,ideas=1},{id="bread",n=6,pay=50,ideas=1},{id="log",n=16,pay=49,ideas=1}}
s.purse=330
local fuel=C.forecast(s,18)
O.season(s,S)
assert(s.stock.tools==3 and s.stock.firewood>=fuel and C.days(s)>=14)
assert(s.requests==1 and s.offers[3].done and s.trades.list[1].offer)
local state=G.restore(G.pack(s))
assert(state.rules.firewood.keep==0 and #state.trades.list==#s.trades.list)
assert(order("firewood",0))
assert(not O.read(s,"firewood").requests)
print("Orders verified with a small purse, a treasury reserve, workshop limits, requests, winter needs and emergency meals")

-- The quote previews edits without changing a sale or its receipt.
local v=G.new(7346)
v.chapterwork.stage=2
v.stock.log=70;v.purse=1000
local edit={keep=60,mode=3,line=60,volume=4}
local n,unit,need,why=O.quote(v,S,"log",edit,true)
assert(n==10 and need==10 and unit>0 and not why and not v.rules)
v.purse=unit*3
n,unit,need,why=O.quote(v,S,"log",edit,true)
assert(n==3 and need==10 and why=="Merchant short on silver")
assert(O.set(v,"log",edit))
assert(O.set(v,"clock",{mode=2,line=10,keep=0,volume=2}))
O.season(v,S)
assert(v.stock.log==67 and v.purse==0 and v.trades.total==3*unit)
local tmp=os.tmpname()
require("tests.export")(v,tmp)
v=require("tests.import")(tmp)
os.remove(tmp)
local receipt=O.receipt(v)
assert(receipt.missed[1].n==3 and receipt.missed[2].why=="Not carried by this caravan")
edit.mode=1;edit.keep=0
assert(O.set(v,"log",edit) and O.set(v,"clock",edit))
assert(not v.rules and O.receipt(v)==receipt)
v.day=24;assert(not O.receipt(v))
O.season(v,S);assert(not v.trades)
print("Partial and unavailable orders, previews, reloading and expiring receipts passed")

-- With only enough silver for one trade, tools and coats take turns.
-- Reserves, request settings and the opposite trade must not affect this.
local function rotation(mode,extra)
    local town=G.new(7346)
    town.chapterwork.stage=1
    town.offers={}
    for _,id in ipairs({"tools","coat"}) do
        town.stock[id]=mode==3 and 100 or 0
        assert(O.set(town,id,{keep=0,mode=mode,line=50,volume=4}))
    end
    if extra then
        assert(O.set(town,"log",{keep=1,mode=1,line=0,volume=2}))
        assert(O.set(town,"fish",{keep=0,mode=1,line=0,volume=2,requests=true}))
        local opposite=mode==2 and 3 or 2
        assert(O.set(town,"stone",{keep=0,mode=opposite,line=town.stock.stone,volume=2}))
        assert(#O.active(town)==5)
    end
    for season=1,6 do
        town.day=season*D.season_length
        town.bought={}
        local tools,toolsPay=S.market(town,"tools")
        local coat,coatPay=S.market(town,"coat")
        town.stock.coin=math.max(tools,coat)
        town.purse=math.max(toolsPay,coatPay)
        O.season(town,S)
        local t=O.receipt(town)
        assert(#t.list==1 and t.list[1].id==(season%2==1 and "coat" or "tools"))
        assert(#t.missed==2 and t.missed[2].n==0)
        assert(t.missed[2].why==(mode==2 and "Town short on silver" or "Merchant short on silver"))
        if season==3 then town=G.restore(G.pack(town)) end
    end
end
for mode=2,3 do rotation(mode,false);rotation(mode,true) end
print("Buy and sell priority rotates separately across seasons and reloads")

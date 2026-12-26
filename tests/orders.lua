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

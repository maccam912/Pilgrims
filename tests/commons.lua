-- Controlled service budgets and a real delivery route through a small town.
local G=require("sim.game")
local C,Q,D,S,E,W=G.core,G.commons,G.data,G.story,G.work,G.world
local s=G.new(7113)
local function close(x,y) assert(math.abs(x-y)<.0001,x.." vs "..y) end
assert(not Q.set(s,1,2,2))
s.chapterwork.stage=1;s.chapterwork.years=4
Q.init(s)
assert(Q.available(s,1) and not Q.available(s,2))
assert(Q.set(s,1,2,1) and not Q.set(s,2,2,1))
s.stock.coin=10000;s.stock.plank=30;s.stock.stone=140
s.day=24
local bill,crew=Q.quote(s,1,2)
assert(bill.stone==3 and crew==1)
Q.season(s);E.assign(s)
assert(10000-s.stock.coin==bill.coin and s.stock.stone==137 and s.commons[1].running.staff==1)
assert(not s.benefits.pace and Q.pct(s,1)==0)
local worker
for _,p in ipairs(s.people) do if p.duty==1 then worker=p;break end end
assert(worker)
for i=1,80 do E.tick(s) end
assert(Q.pct(s,1)>0 and Q.pct(s,1)<1)
local credit=Q.pct(s,1)
s=G.restore(G.pack(s))
close(credit,Q.pct(s,1))
assert(Q.set(s,1,1,2))
for i=1,206 do E.tick(s) end
assert(Q.pct(s,1)==1)
local coin=s.stock.coin
s.day=48;Q.season(s)
assert(not s.commons[1].running and s.benefits.pace==1 and s.stock.coin==coin)
assert(s.commons[1].served==1)
s.chapterwork.stage=5;s.chapterwork.years=80
for i=1,4 do assert(Q.set(s,i,3,1)) end
local p=s.people[1]
local food,heat=C.needs(s,p),C.heat(s,p,-10)
s.day=72;Q.season(s)
assert(not s.benefits.pace and Q.morale(s)==-44)
local bill2=s.commons.bill
assert(bill2>0 and s.stock.coin==coin-bill2 and s.stock.plank==30)
for i=1,4 do
    assert(Q.pct(s,i)==1)
    assert(Q.set(s,i,2,2))
end
s.day=96;Q.season(s)
assert(s.commons[4].reason and not s.commons[4].running and s.commons[1].running)
close(C.needs(s,p)/food,.88)
close(C.heat(s,p,-10)/heat,.78)
assert(Q.morale(s)==4)
assert(G.orders.set(s,"coin",{mode=1,plan=1,volume=1,keep=10000,line=0}))
local balance=s.stock.coin
s.day=120;Q.season(s)
assert(s.stock.coin==balance and s.commons.bill==0 and s.commons[1].reason)
assert(not s.benefits.pace)
local h=G.new(7113)
h.chapterwork.stage=5;h.chapterwork.years=70;Q.init(h)
h.stock.coin=1000;h.stock.plank=100
Q.set(h,1,2,1);Q.season(h)
for _,a in ipairs(h.people) do a.away=true end
E.assign(h)
assert(h.commons[1].running.staff==0)
for i=1,288 do E.tick(h) end
assert(Q.pct(h,1)==0)
print("Seasonal services checked. Local routes, retained work, paid supplies, hired crews, short staffing, morale, fuel, meals and treasury reserves")

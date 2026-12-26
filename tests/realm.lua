-- An actual charter and founding party, then compare both sides of a transfer.
-- Run without args for a full near-road check. Optional first arg exports a
-- development screenshot fixture for tools/preview.sh.
local G=require("sim.game")
local P,A,K=require("tests.play"),require("tests.steward"),require("tests.crafts")
local D,R,W,C=G.data,G.realm,G.world,G.core
local s=G.new(7346,1,2)
assert(not R.found(s,2,1))
assert(not R.open(s,5))
local actor=A.player({max=115,cadence=3,extra=K.manage})
P.run(s,12*96,actor)
assert(s.chartered and s.chapterwork.years>0)
assert(not R.open(s,5))
local function archives()
    assert(not s.archives[s.province])
    local total=1
    for id,v in pairs(s.archives) do
        assert(not v.map and not v.realm and not v.archives)
        assert(id==v.province and v~=s)
        total=total+1
    end
    assert(total==s.realm.founded)
end
for id=2,4 do
    local pack=id-1
    local n=#s.people
    local day=s.day
    local cost,load=R.fare(s,id,pack)
    for _,key in ipairs(D.stock_order) do
        if cost[key] and s.stock[key]<cost[key] then
            assert(G.story.trade(s,key,math.ceil(cost[key]-s.stock[key]),true))
        end
    end
    local before={}
    for key in pairs(cost) do before[key]=s.stock[key] end
    local ok,note,party=R.can_found(s,id,pack)
    assert(ok,note)
    local leader=party[1]
    local age=C.age(s,leader)
    assert(R.found(s,id,pack))
    archives()
    assert(s.name==R.lands[id].name)
    local old=R.town(s,1)
    assert(#s.people==10 and #old.people==n-10 and s.day==0)
    for _,p in ipairs(party) do assert(not C.getperson(old,p.id)) end
    local p=s.people[1]
    assert(C.age(s,p)==age and p.name==leader.name and p.practice==leader.practice)
    assert(C.beds(s)==12 and #s.journal>0 and W.count(s,R.lands[id].gift)>0)
    for key,amt in pairs(cost) do
        assert(old.stock[key]==before[key]-amt,key.." departure")
        assert(s.stock[key]==(load[key] or 0),key.." arrival")
    end
    assert(R.visit(s,1));archives()
    assert(s.day==day)
    assert(not R.found(s,id,pack))
    local qty=33
    local can,_,price,days=R.freight(s,id,"tools",qty)
    assert(can and price>0 and days>0)
    local cash,tools=s.stock.coin,s.stock.tools
    assert(not R.send(s,id,"tools",-qty))
    assert(not R.send(s,id,"tools",qty+.01))
    assert(not R.send(s,id,"tools",0))
    assert(not R.send(s,id,"coin",cash))
    assert(s.stock.coin==cash and s.stock.tools==tools)
    assert(R.send(s,id,"tools",qty))
    assert(s.stock.coin==cash-price and s.stock.tools==tools-qty)
    assert(#s.realm.freight==1)
    P.run(s,days-1,actor)
    assert(R.town(s,id).day==0)
    assert(R.visit(s,id))
    assert(s.stock.tools==load.tools and s.day==0)
    assert(R.visit(s,1))
    P.run(s,1,actor)
    s=G.restore(G.pack(s))
    assert(R.visit(s,id))
    assert(s.stock.tools==load.tools+qty and not s.totals.tools and #s.realm.freight==0)
    assert(s.chapterwork.loads==1 and s.chapterwork.received.tools==qty)
    assert(R.collect(s)==0 and s.stock.tools==load.tools+qty)
    local dormant=R.town(s,1)
    local day0,stock0,pop0=dormant.day,dormant.stock.firewood,#dormant.people
    local agent=A.player({max=56,cadence=3,extra=K.manage})
    P.run(s,4*96,agent)
    assert(not s.over,s.name.." fell")
    assert(dormant.day==day0 and dormant.stock.firewood==stock0 and #dormant.people==pop0)
    print(s.name,"age",s.winters,"people",#s.people,"deaths",s.deaths,"mood",math.floor(s.mood),"stores",math.floor(C.food(s)))
    assert(R.visit(s,1));archives()
end
assert(not R.visit(s,1))
local summary=R.summary(s)
assert(summary.delivered==3 and summary.towns==4)
print("Network",summary.pop,"people",summary.winters,"local winters",summary.delivered,"shipments")
if arg[1] then require("tests.export")(s,arg[1]) end

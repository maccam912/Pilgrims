local G=require("sim.game")
local C,D,E,R,W=G.core,G.data,G.work,G.realm,G.world
local function advance(s,ticks)
    for i=1,ticks do assert(G.step(s)) end
end
local function reload(s)
    local f=os.tmpname()
    require("tests.export")(s,f)
    local restored=require("tests.import")(f)
    os.remove(f)
    return restored
end
for id,t in pairs(D.tech) do
    assert(t.days>0 and t.days%1==0,id)
    if t.need then assert(t.days>D.tech[t.need].days,id) end
end

-- Begin between dawns. A change of date must not cut the first day short.
local s=G.new(7346)
advance(s,5)
assert(not C.learn(s,"milling") and not s.research)
s.ideas=30
s.stock.plank=10
assert(not C.learn(s,"feasts") and s.ideas==30)
assert(C.learn(s,"milling"))
local total=D.tech.milling.days*D.ticks
local function check(elapsed)
    assert(s.research.id=="milling" and C.techs(s)==0 and not E.available(s,"mill"))
    local fraction,left=C.research_progress(s)
    assert(math.abs(fraction-elapsed/total)<1e-6 and left==total-elapsed)
    assert(s.ideas==30-D.tech.milling.cost)
end
check(0)
assert(not C.study(s,"herding") and not C.learn(s,"herding") and not C.learn(s,"milling"))
advance(s,total/2)
s=reload(s)
check(total/2)
s.event={}
assert(not G.step(s))
s.event=nil
check(total/2)

-- The other town can study independently while the first town is archived.
s.archives[2]=G.localstate(G.new(123,R.lands[2].region,2,2))
s.realm.founded=2
assert(R.visit(s,2) and not s.research)
s.tech.trails=true
s.ideas=D.tech.roads.cost
assert(C.learn(s,"roads"))
advance(s,D.tech.roads.days*D.ticks-1)
local from,to=W.key(-2,-1),W.key(1,-1)
for k=from,to-1 do
    for _=1,32 do W.tread(s,k,k+1) end
end
local _,before=W.path(s,from,to)
assert(not s.tech.roads and s.tech.trails)
advance(s,1)
local _,after=W.path(s,from,to)
assert(after<before and s.tech.roads and not s.research)
assert(R.visit(s,1))
check(total/2)
advance(s,total/2-1)
check(total-1)
advance(s,1)
assert(s.tech.milling and not s.research and C.techs(s)==1)
assert(E.available(s,"mill") and C.study(s,"feasts"))
assert(not C.learn(s,"milling") and s.ideas==30-D.tech.milling.cost)

-- A funded discovery keeps its grant through a save and pays it only once.
s=G.new()
local t=D.tech.earth
s.tech.smelting=true
s=reload(s)
assert(s.tech.smelting and not s.research)
s.winters=t.winters
s.stock.coin=t.grant*2
s.ideas=t.cost*2
assert(not C.learn(s,"earth") and s.stock.coin==t.grant*2 and s.ideas==t.cost*2)
s.totals.firewood=t.stock.firewood
assert(C.learn(s,"earth") and not C.learn(s,"earth"))
assert(s.stock.coin==t.grant and s.ideas==t.cost)
s=reload(s)
advance(s,t.days*D.ticks)
assert(s.tech.earth and s.tech.smelting and not s.research)
assert(s.entries["-research"].coin==t.grant and s.ideas==t.cost)
print("Discovery times, unlocks, progress, grants, saves and separate town clocks passed")

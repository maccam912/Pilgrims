-- A frequently full pantry should pause a batch of honey without losing the
-- accumulated work. Use the same workers and delivery process as the game.
local G=require("sim.game")
local W,C,E,P=G.world,G.core,G.work,require("tests.play")
local s=G.new()
local _,_,b=E.place(s,"hives",W.key(2,0),true)
s.temp=21
b.priority=true
E.assign(s)
-- Walking to the bee yard takes part of the first day. Pause the crew
-- during the batch, independently of walking speed and local bonuses.
for i=1,36 do
    E.tick(s)
    if E.progress(s,b)>.2 then break end
end
local part=b.batch
assert(part and E.progress(s,b)>.2 and E.progress(s,b)<1)
local n=C.foodcap(s)-C.food(s)
C.adjust(s,"roots",n)
E.assign(s)
assert(b.staff==0 and b.wait=="Food storage full")
for i=1,36 do E.tick(s) end
s=G.restore(G.pack(s))
assert(b.batch==part)
C.adjust(s,"roots",-n-50)
for i=1,60 do
    E.assign(s);E.tick(s)
    if s.stock.honey>0 then break end
end
assert(s.stock.honey==4 and b.cycle==1 and b.batch<part)
local _,_,f=E.place(s,"smith",W.key(2,1),true)
local _,_,h=E.place(s,"smoke",W.key(0,1),true)
s.stock.coal=6;s.stock.fish=4;s.stock.meat=5
assert(E.recipe(s,f).need.coal and E.recipe(s,h).need.meat)
s.rules={coal={keep=5},meat={keep=4}}
assert(E.recipe(s,f).need.log and E.recipe(s,h).need.fish)
local p=s.people[2]
p.job=f.k;p.progress=.25
E.assign(s)
local old=f.batch
assert(old>0 and p.progress==0)
E.assign(s)
assert(old==f.batch)
print("Batch carryover through a full pantry, old save conversion, reserves and real delivery passed")
if arg[1] then
    local R,J=G.realm,G.projects
    s=require("tests.import")(arg[1])
    if s.province~=4 then assert(R.visit(s,4)) end
    assert(s.chapterwork.stage==4)
    local start=s.day
    assert(G.orders.set(s,"honey",{mode=1,keep=0,line=0,volume=1}))
    local office=s.map.bytype.surveyor[1]
    if office.recipe==1 then E.cycle(s,office) end
    for _,id in ipairs({"inkshop","surveyor","hives"}) do
        for _,site in ipairs(s.map.bytype[id]) do site.priority=true;E.staff(s,site,1) end
    end
    for _=1,96 do
        P.run(s,1)
        if J.ready(s) then break end
    end
    assert(J.complete(s,5))
    print("Soundings complete in",s.day-start,"days. Charts made",s.totals.chart)
    if arg[2] then require("tests.export")(s,arg[2]) end
end

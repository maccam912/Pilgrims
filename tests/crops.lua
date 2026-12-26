local G=require("sim.game")
local E,F,W,C=G.work,G.crops,G.world,G.core
local s=G.new()
local function build(x,y,kind)
    local ok,why,b=E.place(s,kind or "field",W.key(x,y),true)
    assert(ok,why)
    return b
end
local f1,f2,f3,f4,apple=build(1,0),build(1,-2),build(2,0),build(2,1),build(2,2,"orchard")
local plan={"grain","roots","flax"}
assert(not F.set(s,f1,plan));assert(not F.stagger(s,plan))
s.tech.rotation=true
assert(not F.set(s,apple,plan));assert(not F.set(s,f1,{"foo","grain","roots"}))
assert(F.stagger(s,plan))
assert(f1.crop=="grain" and f2.crop=="roots" and f3.crop=="flax" and f4.crop=="grain")
assert(F.bonus(s,f1)==25)
for i=1,3 do assert(F.prepare(s,f1)[i]==plan[i]) end
f1.quality=1;assert(F.estimate(s,f1)==81)
f1.sown=.34;assert(F.choose(s,f1,"flax"));assert(f1.crop=="grain" and f1.next_crop=="flax")
assert(F.stagger(s,plan))
assert(f1.crop=="grain" and f1.next_crop=="roots")
assert(not F.open(s,f1))
for _,f in ipairs({f1,f2,f3,f4}) do f.sown=1;f.growth=.999 end
s.day=42;s.temp=20;s.weather=2
E.fields(s)
local entry
for _,v in ipairs(s.journal) do if v.crop=="grain" and v.event=="ready" then entry=v;break end end
assert(entry and #entry.fields==2 and entry.fields[2].k==f4.k)
s.limits.grain=0;s.stock.roots=950
E.assign(s)
assert(f1.wait=="Stock target met" and f2.wait=="Food storage full" and f3.staff>0)
assert(f1.staff==0 and f2.staff==0)
s.limits.grain=nil;s.stock.roots=4
E.assign(s)
assert(f1.staff>0 and f2.staff>0)
s.day=71;f1.yield=81;f1.harvest=.42
assert(F.picked(f1)==32 and F.losses(s)>=4)
f3.harvest=1;f3.yield=35
for i=1,2 do F.note(s,i==1 and f1 or f4,"picked") end
assert(s.journal[1].total==32 and #s.journal[1].fields==2)
apple.care=7;apple.sown=0
s.day=72;E.fields(s)
assert(s.journal[1].crop=="apple" and s.journal[1].event=="frost")
assert(#s.journal[3].fields==2)
assert(F.losses(s)==0 and E.block(s,f4)=="Winter rest")
s=G.restore(G.pack(s))
s.day=96;E.fields(s)
assert(f1.past_crop=="grain" and f1.past==32 and f1.crop=="roots" and f1.next_crop=="flax")
assert(F.bonus(s,f1)==35 and F.picked(f1)==0)
f1.sown=1;F.spring(f1)
assert(F.bonus(s,f1)==40 and f1.crop=="flax")
for i=1,90 do
    f1.sown=1;F.spring(f1)
    assert(F.bonus(s,f1)==40)
end
assert(F.set(s,f1,{"roots","roots","roots"}) and not f1.rotation)
f1.sown=1;F.spring(f1)
assert(F.bonus(s,f1)==25)
print("Three-year rotations · bonus 25/35/40 · saved schedules · grouped journal · frost · full pantry and target release passed")
if arg[1] then
    s=require("tests.import")(arg[1])
    assert(s.day%96==0);assert(s.tech.rotation)
    local p=require("tests.play")
    assert(F.stagger(s,plan))
    p.run(s,39)
    local n,ready=0,0
    for _,r in ipairs(s.journal)do
        if r.event=="ready" then n=n+1;ready=ready+#r.fields end
    end
    print("Year",C.year(s),"fields",W.count(s,"field"),"ready",ready,"entries",n)
    if arg[2] then require("tests.export")(s,arg[2]) end
end

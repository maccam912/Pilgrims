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
-- Three days left on Summer 10. One farmer cannot finish this field, but
-- opening the other post in time saves the crop.
do
    local P=require("tests.play")
    local function late_field()
        local town=G.new(13562)
        town.day=96+33
        local ok,_,b=E.place(town,"field",P.site(town,"field"),true)
        assert(ok)
        b.sown=.35
        E.assign(town)
        return town,b
    end
    local town,b=late_field()
    town.day=96+28
    assert(not F.risk(town,b) and F.losses(town)==0)
    town.day=96+33
    assert(F.sowing_days(town,b)==3 and b.staff==1 and F.risk(town,b))
    assert(F.losses(town)==1 and not F.open(town,b))
    local warned=false
    for _,w in ipairs(G.warnings(town)) do if w.action=="farms" then warned=true end end
    assert(warned)
    P.run(town,2)
    assert(F.sowing_days(town,b)==1 and F.estimate(town,b)>0)
    P.run(town,1)
    assert(b.sown>0 and b.sown<1 and E.field_status(town,b)=="Missed sowing season")
    town=G.restore(G.pack(town))
    assert(F.sowing_days(town,b)==0 and F.estimate(town,b)==0 and not F.started(b))
    assert(F.choose(town,b,"grain") and b.crop=="roots" and b.next_crop=="grain")
    town.day=96+71
    assert(not F.risk(town,b) and F.losses(town)==0)
    town.day=96+72
    local notice=town.notice
    E.fields(town)
    assert(town.notice==notice)
    town.day=192;E.fields(town)
    assert(b.crop=="grain" and F.open(town,b) and F.estimate(town,b)>0)
    assert(E.staff(town,b,-1));E.assign(town)
    town.day=192+35
    assert(not F.risk(town,b)) -- An intentionally empty field can sit out a year.

    town,b=late_field()
    assert(E.staff(town,b,1));E.assign(town)
    assert(b.staff==2 and not F.risk(town,b))
    P.run(town,3)
    assert(b.sown==1 and F.started(b) and not F.sowing_days(town,b))
    town.day=96+71
    assert(F.risk(town,b) and F.losses(town)==1)
    town.day=96+72;E.fields(town)
    assert(town.journal[1].event=="frost" and town.journal[1].fields[1].k==b.k)
end
-- Estimate an orchard at the start of picking, with and without more care.
-- Once autumn arrives only actual care counts. The first load locks the yield.
do
    local town=G.new()
    town.day=96
    local _,_,b=E.place(town,"orchard",W.key(1,0),true)
    b.quality=1
    assert(F.estimate(town,b)==23 and F.estimate(town,b,true)==83)
    town.day=96+35;b.care=4.5
    assert(F.estimate(town,b)==53 and F.estimate(town,b,true)==83)
    town.day=96+48
    assert(F.estimate(town,b)==53 and F.estimate(town,b,true)==53)
    b.yield=F.estimate(town,b)
    town.day=96+58
    assert(F.estimate(town,b)==53)
end
print("Sowing deadline, missed crops, last-minute staffing and orchard estimates passed")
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

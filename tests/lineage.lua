-- Start with the default settling party. Find a riverside home, work the
-- trade and pay the materials through normal play. Try both paths from the
-- same save, including a natural death followed by several later generations.
io.stdout:setvbuf("line")
local G,P=require("sim.game"),require("tests.play")
local C,K,H=G.core,G.keepsakes,G.homes
local export,import=require("tests.export"),require("tests.import")
local dir=arg[1]
local function record(s,name)
    if dir then export(s,dir.."/"..name..".json") end
end
local function steward()
    return require("tests.steward").player({max=90,cadence=3,extra=require("tests.crafts").manage})
end
local s=G.new(7346)
local actor=steward()
local p=C.getperson(s,1)
local child=C.getperson(s,11)
assert(child.parent==H.id(s,p))
assert(K.begin(s,"Wild",1,p.id))
local moved=false
for i=1,192 do
    P.run(s,1,actor)
    if not moved then
        for _,row in ipairs(H.addresses(s,p)) do
            if K.condition(s,{home=row.home.k},"Wild") then
                assert(H.move(s,p,row.home.k))
                print("Moved",s.day,p.name,child.name,p.home)
                assert(p.home==child.home)
                moved=true
                break
            end
        end
    end
    if s.promise.ready then
        if s.stock.berries<4 then G.story.trade(s,"berries",4,true) end
        if C.can(s,K.story(s,"Wild",1).cost) then
            record(s,"letter")
            assert(K.seal(s))
            G.work.assign(s)
            record(s,"chest")
            assert(K.choose(s,"Wild",child.id))
            break
        end
    end
end
if s.promise then print(s.stock.berries,s.stock.log,K.progress(s)) end
assert(moved and not s.promise and not s.over)
local r=K.get(s,"Wild")
print("Sealed",s.day,r.holder,r.heir,s.map.heircounts.Wild)
assert(not K.pass(s,"Wild"))
local f=os.tmpname()
export(s,f)
P.run(s,K.term-1,actor)
assert(not K.pass(s,"Wild"))
P.run(s,1,actor)
assert(K.ready(s,"Wild"))
record(s,"handover")
assert(K.pass(s,"Wild"))
assert(r.count==2 and r.holder==child.id and r.pages[2].link=="Child" and r.pages[2].reason=="Given in person")
print("Given",s.day,r.pages[2].name,r.pages[2].age)
s=import(f)
os.remove(f)
r=K.get(s,"Wild")
actor=steward()
for i=1,60 do
    P.run(s,96,actor)
    assert(not s.over)
    if r.count>=2 then break end
end
assert(r.count==2 and r.holder==child.id and r.pages[2].link=="Child" and r.pages[2].reason=="Inherited")
print("Inherited",r.pages[2].day,r.pages[2].name,r.pages[2].age)
record(s,"inherited")

-- Put the mountain bakeries back to work when every pantry is at target.
-- This is a player script for the late West Crag chapter, without academy help.
local G,P=require("sim.game"),require("tests.play")
local C,D,E,H,J,O,R,S=G.core,G.data,G.work,G.crossing,G.projects,G.orders,G.realm,G.story
local s=require("tests.import")(assert(arg[1]))
if s.province~=11 then assert(R.visit(s,11)) end
assert(s.chapterwork.stage==5)
local start=s.day
local function cycle(s,event)
    if event then return 0 end
    if s.day%6~=0 then return end
    if s.day%24==0 then
        local p=J.conditions(s)
        print("West Crag",s.day-start,"days",s.totals.bread,"loaves",p[#p].n,"masters",math.floor(C.days(s)),"food days")
    end
    if #s.realm.freight>40 then
        for id=1,13 do
            if id~=11 then assert(R.visit(s,id)) end
        end
        assert(R.visit(s,11))
    end
    for _,kind in ipairs({"bread","flour","smoked","ale","salt","pickles","salted"}) do
        local amount=math.min(225,math.floor(s.stock[kind]-70))
        if amount>=20 and C.days(s)>27 then
            R.send(s,1+s.realm.sequence%10,kind,amount)
        end
    end
    for _,b in ipairs(s.buildings) do
        if G.data.roles[b.type]=="Food" then
            b.priority=true;E.staff(s,b,2)
        end
    end
    if J.ready(s,6) then assert(J.complete(s,6)) end
end
for i=1,240 do
    P.run(s,6,cycle)
    if s.chapterwork.stage==6 then break end
end
assert(s.chapterwork.stage==6,"No new seat")
local duration=s.day-start
assert(R.visit(s,1))
print("Last baker's chapter took",duration,"days.","Seats",H.invited(s,4),"Journey available",H.ready(s,4))
if arg[2] then require("tests.export")(s,arg[2]) end

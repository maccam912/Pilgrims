local G=require("sim.game")
local S,C,W,E=G.story,G.core,G.world,G.work
local P=require("tests.play")
local s=G.new()
local function check(index,action)
    s.chapter=index
    local rows,focus=S.charter.report(s)
    assert(#rows>=1 and #rows<=4)
    assert((focus and focus.action or nil)==action, index.." expected "..tostring(action)..", got "..tostring(focus and focus.action))
    assert(S.chapter(s).pass(s)==(focus==nil),index)
    return rows
end
local function setup(id)
    return assert(E.place(s,id,assert(P.site(s,id)),true))
end
assert(check(1,"browse:cabin")[1].need==12)
local home=assert(P.place(s,"cabin"))
local action="look:"..home.k
assert(check(1,action)[1].n==8)
assert(G.warnings(s)[1].action==action)
local other=C.add_person(s,28)
assert(check(1,"browse:cabin")[1].need==13)
assert(G.warnings(s)[1].action=="browse:cabin")
assert(table.remove(s.people)==other)
assert(E.remove(s,home.k))
check(1,"browse:cabin")
local hut=assert(P.place(s,"hunt"))
check(2,"look:"..hut.k)
local cabin=assert(P.place(s,"cabin"))
s.chapter=1
P.run(s,9)
assert(cabin.done and hut.done and s.chapter==3)
local cut=assert(P.place(s,"cutter"))
check(3,"look:"..cut.k)
P.run(s,10)
assert(cut.done and s.chapter>=4)
s.stock.firewood=79
s.stock.bread=90
check(4,"outlook:2")
s.stock.firewood=80
check(4)
for _,id in ipairs(G.data.food) do s.stock[id]=0 end
check(4,"outlook:1")
check(5,"browse:forester")
setup("forester");check(5)
s.stock.tools=88
check(6,"supply:tools")
s.totals.tools=2;check(6,"supply:coat")
s.totals.coat=3;check(6)
check(7,"calendar")
s.winters=1;check(7)
s.totals.apple=39
check(8,"supply:apple")
s.totals.apple=40;check(8)
check(9,"browse:market")
setup("market");check(9,"browse:cabin")
check(10,"browse:bridge")
local first=assert(W.span(s,S.charter.first_span(s)))
assert(W.allowed(s,"bridge",first.center))
assert(E.place(s,"sawyer",first.near,true))
local nextSpan=assert(W.span(s,S.charter.first_span(s)))
assert(first.near~=nextSpan.near and not s.map.build[nextSpan.near] and not s.map.build[nextSpan.far])
s.blueprint={id="bridge",k=first.center}
assert(S.charter.first_span(s)==first.center)
s.blueprint=nil
setup("bridge");check(10,"far_bank")
local suggested=assert(S.charter.far_site(s))
assert(s.map.tiles[suggested].far and W.allowed(s,"shed",suggested))
local far=assert(P.site(s,"shed",true))
assert(E.place(s,"shed",far,true))
check(10)
s.totals.cloth=23;check(11,"supply:cloth")
s.totals.cloth=24;check(11)
check(12,"browse:camp");setup("camp");check(12,"trails")
s.relics=1;check(12)
while #s.people<30 do C.add_person(s,24) end
check(9)
s.mood=75.9;check(13,"mood")
s.mood=76;check(13)
check(14,"browse:trade");setup("trade");check(14,"requests")
s.requests=8;check(14)
check(15,"knowledge")
for id in pairs(G.data.tech) do if C.techs(s)<15 then s.tech[id]=true end end
s.tech.beacons=nil;s.tech.trails=true
check(16,"trails")
s.relics=3;check(16,"examine:beacons")
s.tech.beacons=true;check(16,"browse:beacon")
check(15)
s.victory=true;check(16)
check(17,"calendar")
s.winters=8;check(17,"browse:cabin")
while #s.people<55 do C.add_person(s,24) end
check(17,"browse:cabin")
while C.beds(s)<55 do setup("cabin") end
check(17)
S.advance(s)
assert(s.chartered and not S.charter.report(s))
print("17 charter chapters, target boundaries, alternatives, planned sites and completed charter passed")
-- One free bed is not enough to reach these population goals. Only direct
-- the player to a planned home when the plans cover the whole shortfall.
for _,goal in ipairs({{9,15,16,18},{13,27,28,30},{17,51,52,55}}) do
    local town=G.new()
    town.chapter=goal[1]
    town.winters=8
    assert(E.place(town,"market",P.site(town,"market"),true))
    while #town.people<goal[2] do C.add_person(town,26) end
    local function homes(n)
        while C.beds(town)<n do assert(E.place(town,"cabin",P.site(town,"cabin"),true)) end
    end
    local function advice(action)
        local _,focus=S.charter.report(town)
        assert(focus.action==action and focus.need==goal[4] and focus.beds==C.beds(town))
    end
    homes(goal[3]-4)
    local plan=assert(P.place(town,"cabin"))
    advice("browse:cabin")
    homes(goal[3])
    advice("look:"..plan.k)
    assert(E.remove(town,plan.k))
    advice("browse:cabin")
    homes(goal[4])
    advice("policy")
end
print("Population goals plan enough housing for 18, 30 and 55 residents")

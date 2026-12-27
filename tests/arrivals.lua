-- Compare Auto with the same guests welcomed by hand on a cold autumn day.
local G,P=require("sim.game"),require("tests.play")
local C,E,D,S=G.core,G.work,G.data,G.story
local function gate(policy,food,fuel,extra,mood,warm)
    local s=G.new(835293,2,2)
    for _,id in ipairs({"cabin","house"}) do
        local ok,why,b=E.place(s,id,P.site(s,id),true)
        assert(ok,why)
        C.house(s,b)
    end
    for i=1,extra or 0 do C.add_person(s,22) end
    C.house(s)
    s.day=61
    s.policy.arrivals=policy
    s.mood=mood or s.mood
    s.warm=warm or s.warm
    for _,id in ipairs(D.food) do s.stock[id]=0 end
    s.stock.roots=food or 500
    s.stock.firewood=fuel or 500
    S.day(s)
    return s
end

local none=gate(false)
local one=gate(true,1,0)
local both=gate(true,1,0)
assert(not none.event and one.event and both.event)
assert(S.choose(one,2) and #one.people==13)
assert(S.choose(both,1) and #both.people==14)
local function same(s,reference)
    assert(not s.event and #s.people==#reference.people)
    assert(s.rng==reference.rng and s.next_person==reference.next_person and s.high==reference.high)
    for i,p in ipairs(s.people) do
        local q=reference.people[i]
        assert(p.home==q.home and p.name==q.name and p.trait==q.trait)
        assert(s.map.build[p.home].residents==reference.map.build[q.home].residents)
    end
end
local food0,food1,food2=C.consumption(none)*21,C.consumption(one)*21,C.consumption(both)*21
local heat0,heat1,heat2=C.forecast(none,16),C.forecast(one,16),C.forecast(both,16)
assert(heat0>0 and heat1>heat0 and heat2>heat1)
same(gate("safe"),both)
same(gate("safe",(food1+food2)/2),one)
same(gate("safe",nil,(heat1+heat2)/2),one)
same(gate("safe",(food0+food1)/2),none)
same(gate("safe",nil,(heat0+heat1)/2),none)
same(gate("safe",nil,nil,nil,56),none)
same(gate("safe",nil,nil,nil,57,.98),none)
-- An empty bed can admit one guest. Ask still lets the council make the
-- decision even if food and firewood are scarce.
local extra=C.beds(none)-#none.people-1
local ask=gate(true,1,0,extra)
assert(not S.choose(ask,1) and ask.event and S.choose(ask,2))
same(gate("safe",nil,nil,extra),ask)
same(gate("safe",nil,nil,extra+1),gate(false,nil,nil,extra+1))
print("Auto reserves after arrivals, single guests, declined groups, full homes and manual choices passed")

-- Compare Auto with the same guests welcomed by hand on a cold autumn day.
local G,P=require("sim.game"),require("tests.play")
local C,E,D,S=G.core,G.work,G.data,G.story
local function village(policy,food,fuel,extra,mood,warm)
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
    return s
end
local function gate(...)
    local s=village(...)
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
local partial=gate("safe",(food1+food2)/2)
same(partial,one)
assert(#partial.journal==#one.journal and partial.map.news[1].text=="Visitors welcomed")
same(gate("safe",nil,(heat1+heat2)/2),one)
local function declined(s,reason)
    same(s,none)
    local message="Auto declined visitors · "..reason
    assert(#s.journal==#none.journal+1 and #s.map.news==#none.map.news+1)
    assert(s.map.news[1].text==message)
    for _,row in ipairs(s.journal) do
        if row.text==message and row.day==s.day then return end
    end
    error("Missing journal record for "..message)
end
declined(gate("safe",1),"Need 21 days of food")
declined(gate("safe",(food0+food1)/2),"Need 21 days of food")
declined(gate("safe",nil,(heat0+heat1)/2),"Need 16 days of firewood")
declined(gate("safe",nil,nil,nil,56),"Need 57 morale")
declined(gate("safe",nil,nil,nil,57,.98),"Homes too cold")
-- The gate preview quotes more than 21 days at today's rate, yet enough
-- fresh fish spoils to leave even the single visitor short on day 21.
local fish=village("safe",0)
fish.stock.fish=food1+1
assert(S.gate(fish,1).food>21)
S.day(fish)
declined(fish,"Food for day 21 would spoil")
assert(fish.stock.fish==food1+1 and fish.spoiled==0)
-- An empty bed can admit one guest. Ask still lets the council make the
-- decision even if food and firewood are scarce.
local extra=C.beds(none)-#none.people-1
local ask=gate(true,1,0,extra)
assert(not S.choose(ask,1) and ask.event and S.choose(ask,2))
same(gate("safe",nil,nil,extra),ask)
local full=gate("safe",nil,nil,extra+1)
same(full,gate(false,nil,nil,extra+1))
assert(#full.journal==#none.journal)
for _,days in ipairs({{27,28},{28,61},{61,124},{124,157}}) do
    local s=village(true)
    s.day=days[1]
    s.day=S.next_visit(s)
    assert(s.day==days[2])
    S.day(s)
    assert(s.event and s.event.choices[1].guests)
end
print("Auto reserves after arrivals, single guests, declined groups, full homes and manual choices passed")
-- The Salt road party returns two days after the visitors arrive. Its grain
-- cannot feed anyone directly. Honey isolates the cost of the scouts' meals.
do
    local function returning(policy,id,n)
        local s=village(policy,0)
        assert(E.place(s,"camp",P.site(s,"camp"),true))
        s.day=44;s.stock.bread=20;s.stock.coat=2
        assert(S.travel(s,2))
        s.day=61;s.stock[id]=n
        S.day(s)
        assert(s.trip.due==63 and s.stock[id]==n and s.spoiled==0)
        return s
    end
    local full=returning(true,"honey",1)
    assert(S.choose(full,1))
    local need=2*C.consumption(full)+19*C.consumption(full,64)
    local single=returning(true,"honey",need-1)
    assert(S.gate(single,2).food>21 and S.choose(single,2))
    same(returning("safe","honey",need-1),single)
    -- Honey keeps. The returning scouts' meals alone can also leave day 21 short.
    local one_need=2*C.consumption(single)+19*C.consumption(single,64)
    local denied=returning("safe","honey",one_need-1)
    assert(S.gate(denied,1).food>21 and #denied.people==12)
    assert(denied.map.news[1].text=="Auto declined visitors · Food runs short on day 21")
    local exact=returning("safe","honey",need)
    same(exact,full)
    -- With no new deliveries, the last ration runs out on the 21st dawn.
    assert(E.staff(exact,exact.map.bytype.gather[1],-1))
    P.run(exact,21,function() return 0 end)
    assert(not exact.trip and exact.fed>.999999 and C.food(exact)<1e-6)
    -- The same quantity of fresh fish spoils too soon for both visitors.
    local manual=returning(true,"fish",need)
    assert(S.choose(manual,1) and G.outlook.report(manual,"food").short==21)
    same(returning("safe","fish",need),single)
end
print("Auto covers returning scouts and spoilage through the 21st dawn")
-- All five previews must match those people after admission. Repeatedly
-- changing the selection cannot create people or advance the random stream.
for i=1,5 do
    local s=gate(false)
    s.policy.arrivals=true;s.day=9*96+61
    S.day(s)
    local count=s.event.choices[1].guests
    local rng,number,high,nextid=s.rng,#s.people,s.high,s.next_person
    assert(count==5)
    local group=S.gate(s,count)
    local q=S.gate(s,1,i)
    local guest=group.people[i]
    assert(guest.name==q.people[1].name and guest.face==q.people[1].face)
    assert(rng==s.rng and number==#s.people and high==s.high and nextid==s.next_person)
    s.event.pick=i
    s=G.restore(G.pack(s))
    assert(S.choose(s,2))
    assert(#s.people==number+1 and s.high==number+1 and s.next_person==nextid+1)
    local p=s.people[#s.people]
    for _,k in ipairs({"name","face","skill","trait","born","practice","outfit"}) do
        assert(p[k]==guest[k],k)
    end
    assert(p.id==nextid and p.home==q.people[1].home and p.home>0)
    assert(q.food==C.days(s) and q.fuel==C.forecast(s,16) and q.beds==C.beds(s)-#s.people)
    assert(s.journal[2].person==p.id)
end
-- A decision knows about the local bridge, without renaming the next
-- valley's copy. The event contribution to morale can only reach 26.
for _,span in ipairs({true,false}) do
    local s=G.new()
    if span then assert(E.place(s,"bridge",S.charter.first_span(s),true)) end
    s.day=12;S.day(s);s.cheer=25.4
    assert(s.event.choices[3].label==(span and "Show the bridge" or "Show the ford"))
    local note,impact=S.effects(s,s.event.choices[1])
    assert(note=="19 fish" and impact==0)
    assert(S.choose(s,1) and s.journal[1].text:find("19 fish",1,true))
end
print("All guest selections, forecasts, identities, capped morale and local crossing labels passed")

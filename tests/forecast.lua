-- Follow the First spring guide through the first thaw. Keep homes fixed.
local G,P=require("sim.game"),require("tests.play")
local C,E,O=G.core,G.work,G.outlook
local function opening(s,event)
    if event then return 3 end
    if s.day==0 then
        for _,id in ipairs({"cabin","fish","hunt","cutter","forester"}) do assert(P.place(s,id),id) end
    end
    local pier=s.map.bytype.fish and s.map.bytype.fish[1]
    if pier and pier.want==1 then assert(E.staff(s,pier,1)) end
    -- Keep the same households for all 48 readings even on maps where
    -- winter deliveries fall short. Fill the last fishing post if needed.
    if s.day>=48 and pier and pier.want==2 and C.days(s)<1 then assert(E.staff(s,pier,1)) end
end
local maps=tonumber(arg[1]) or 4
for i=1,maps do
    local s=G.new(13471*i+91,(i-1)%4+1,2)
    P.run(s,48,opening)
    assert(s.day==48 and s.chapter>=3)
    local forecast={}
    for _,days in ipairs({1,12,16,18,24,48}) do forecast[days]=C.forecast(s,days) end
    local chart=O.report(s,"firewood")
    assert(math.ceil(forecast[24])==chart.demand,"Food & heat disagrees with Store forecast")
    local need=0
    for days=1,48 do
        P.run(s,1,opening)
        assert(not s.over)
        need=need+s.fuel
        if forecast[days] then
            assert(math.abs(need-forecast[days])<1e-7,s.name.." forecast for "..days.." days")
        end
    end
end
print(maps,"first winters matched both heat forecasts and all six planning horizons")

local function pantry(region,day)
    local s=G.new(13562,region,2)
    s.day=day;s.temp,s.sky,s.weather=C.weather(s)
    s.policy.arrivals=false;s.policy.family=false;s.policy.quiet=true
    s.stock.firewood=1000
    for _,k in ipairs(G.data.food) do s.stock[k]=0 end
    s.map.bytype.gather[1].want=0
    assert(E.place(s,"cabin",G.world.key(2,0),true))
    C.house(s);E.assign(s)
    return s
end
for _,wear in ipairs({0,1,2,10,50}) do
    for _,spares in ipairs({0,3,12}) do
        local s=pantry(2,72)
        s.stock.honey=260;s.stock.coat=spares
        for _,p in ipairs(s.people) do p.coat=wear end
        local series={}
        local prediction=C.forecast(s,24,series)
        local chart=O.report(s,"firewood")
        assert(chart.demand==math.ceil(prediction) and #series==24)
        assert(s.stock.coat==spares)
        for _,p in ipairs(s.people) do assert(p.coat==wear) end
        local spent=0
        for day=1,24 do
            P.run(s,1)
            spent=spent+s.fuel
            assert(math.abs(spent-series[day])<1e-7)
            assert(math.abs(s.stock.firewood-chart.series[chart.days+1+day])<1e-7)
        end
    end
end
print("Coat wear and rationed replacements matched all 360 dawns")
-- Relatives at camp don't consume a replacement during the journey.
do
    local s=pantry(2,72)
    s.stock.honey=200;s.stock.coat=1;s.stock.smoked=14
    for _,p in ipairs(s.people) do p.coat=80 end
    assert(E.place(s,"camp",G.world.key(1,0),true))
    assert(G.story.travel(s,1))
    for _,p in ipairs(s.people) do if p.away then p.coat=1 end end
    local coats,heat=O.report(s,"coat"),O.report(s,"firewood")
    assert(coats.demand==2 and coats.zero==14)
    for day=1,24 do
        P.run(s,1)
        assert(s.stock.coat==coats.series[coats.days+1+day])
        assert(math.abs(s.stock.firewood-heat.series[heat.days+1+day])<1e-7)
    end
end
-- Leave stores untouched by deliveries or cooking, then compare the entire
-- projected line to the next 24 dawns, including the first partial meal.
local function check(s)
    local food,spoiled,seed=C.food(s),s.spoiled,s.rng
    local chart=O.report(s,"food")
    assert(C.food(s)==food and spoiled==s.spoiled and seed==s.rng)
    local shortage
    for day=1,24 do
        P.run(s,1)
        assert(not s.over and math.abs(chart.series[chart.days+1+day]-C.food(s))<1e-6,
            s.name.." on day "..day)
        if s.fed<.999999 and not shortage then shortage=day end
    end
    assert(shortage==chart.short and (chart.gap>0)==(shortage~=nil))
    return chart
end
for region=1,4 do
    for _,start in ipairs({24,72}) do
        for _,items in ipairs({{"fish","meat"},{"fish","berries","meat","apple","roots"},{"honey","smoked"},{"honey"}}) do
            local s=pantry(region,start)
            local n=math.ceil(C.consumption(s)*24)+2
            for _,id in ipairs(items) do s.stock[id]=n/#items end
            assert(C.variety(s)==#items)
            local chart=check(s)
            if #items==2 and items[1]=="fish" and start==24 then assert(chart.short<=22) end
            if items[1]=="honey" then assert(chart.gap==0) end
        end
    end
end
for _,ending in ipairs({false,true}) do
    local s=pantry(3,24)
    local a=G.almanac
    assert(a.forecast(s,"tide"))
    local q=s.almanac.front
    if ending then q.start=10;q.finish=s.day+9 else q.start=s.day+9 end
    s.almanac.kept.pantry=true
    a.refresh(s)
    s.rules={fish={keep=80}}
    s.stock.fish=100;s.stock.honey=110
    s.people[#s.people].born=s.day-12*96+6
    assert(E.place(s,"barn",G.world.key(2,1),true))
    s.tech.icehouse=ending
    check(s)
end
print("Food forecasts matched 816 dawns across fresh, mixed and durable stores, reserves and weather changes")

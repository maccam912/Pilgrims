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

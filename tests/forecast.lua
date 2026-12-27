-- Follow the First spring guide through the first thaw. Forecasts assume
-- today's homes and clothes, so keep those fixed throughout the test.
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

local G=require("sim.game")
local C,H=G.core,G.crossing
local Audio=require("main.audio")
local M={}
local function point(a)
    a.stopId=H.suggest(a.s)
    a.pace=1
end
local function result(a,ok,why)
    if not ok then a:toast(why,true);return false end
    a:dirty()
    return true
end
function M.press(a,key,action,val,n)
    local s=a.s
    if action=="seat" then a.placeId=n
    elseif key=="high" then
        if a.page=="relay_result" then a:back() end
        if a.page~="roads" then a:open("roads") end
        a.tab=4;a.index=1;a.placeId=s.province
    elseif action=="journey" then
        a.circuit=n;a:open("journey")
    elseif key=="relay_help" then a:open("relay_help")
    elseif key=="homecoming" then a:open("homecoming");a.topic=s.realm.returned
    elseif key=="leave_relay" then a:clear();a.speed=0
    elseif key=="launch" then
        local number=a.circuit
        local ok,why=H.ready(s,number)
        if not ok then a:toast(why,true);return true end
        local t=H.trips[number]
        a:ask("Light the lantern?","Take "..C.items(t.cost,", ").." from "..s.name..". The expedition keeps its own clock. Supplies are spent even if the party turns back.","Depart","lantern",function()
            a:back()
            if result(a,H.start(s,number)) then
                point(a);a:changed();a:open("relay",true);a:save(false)
            end
        end)
        a.confirm.positive=true
    elseif key=="resume_relay" then
        if not a.page then a:open("roads");a.tab=4;a.placeId=s.province end
        point(a);a:open("relay",a.page=="journey")
    elseif action=="stop" then a.stopId=n
    elseif action=="pace" then a.pace=n
    elseif action=="gift" then
        if result(a,H.accept(s,n)) then point(a);a.openTime=0 end
    elseif key=="advance_relay" then
        local ok,what,homecoming=H.travel(s,a.stopId,a.pace)
        if result(a,ok,what) then
            if what=="home" then
                Audio.effect(a,"chime")
                a:open(homecoming and "homecoming" or "relay_result",true)
                a.topic=homecoming
                a:save(false)
            else point(a);a.openTime=0 end
        end
    elseif key=="rest_relay" then a:result(H.rest(s))
    elseif key=="retire_relay" then
        a:ask("Leave the circuit?","The party will make its way home. You can start again with new supplies, or keep this journey by closing the map instead.","Turn back","cart",function()
            a:back()
            if a:result(H.retire(s)) then a:back() end
        end)
    else return false end
    return true
end
return M

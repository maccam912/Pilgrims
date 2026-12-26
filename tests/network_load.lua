-- Stress fixture only. Each valley is first played in isolation with the
-- standard production player, then joined for a many-town device save test.
local P,A,K=require("tests.play"),require("tests.steward"),require("tests.crafts")
local G=require("sim.game")
local years=tonumber(arg[2]) or 14
local main
local total,buildings=0,0
for id,place in ipairs(G.realm.lands) do
    local s=G.new(7346*id,place.region or 1,2,id)
    P.run(s,96*years,A.player({max=122,cadence=3,extra=K.manage}),0+96*years)
    print(s.name, s.winters,"people",#s.people,"buildings",#s.buildings,"deaths",s.deaths,s.over)
    total=total+#s.people;buildings=buildings+#s.buildings
    if id==1 then main=s else
        main.archives[id]=G.localstate(s)
        main.realm.day=main.realm.day+s.day
        main.realm.founded=main.realm.founded+1
    end
end
print(total.." people and "..buildings.." buildings")
require("tests.export")(main,arg[1] or ".tools/network-max.json")

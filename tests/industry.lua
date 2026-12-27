local G,P,A,K=require("sim.game"),require("tests.play"),require("tests.steward"),require("tests.crafts")
local w=G.world
local s=G.new(tonumber(arg[1]),tonumber(arg[2]),tonumber(arg[3]))
local actor,a=A.player({max=tonumber(arg[5]) or 115,cadence=tonumber(arg[6]),extra=K.manage})
local elapsed=os.clock()
P.run(s,(tonumber(arg[4]) or 34)*96,actor,tonumber(arg[7]) or 96)
P.report(s)
for i=4,6 do
    for _,id in ipairs(G.data.branches[i].ids) do
        local learned=s.tech[id] and a.first and a.first[id]
        print(id,learned and string.format("%.2f",learned/96) or select(2,G.core.study(s,id)))
    end
end
print("Winters",s.winters,"Losses",s.deaths,"Births",s.births,"Events",a.events,"Sec",os.clock()-elapsed)
print("Buildings",#s.buildings,"Orders",#s.orders,"Requests",s.requests,"Relics",s.relics,"Techs",G.core.techs(s),"Ideas",s.ideas)
for _,id in ipairs(G.data.stock_order) do if G.data.item[id].craft then print(id,"made",s.totals[id] or 0,"stock",math.floor(s.stock[id])) end end
for i=7,11 do
    for _,id in ipairs(G.data.build_groups[i].ids) do
        local b=(s.map.bytype[id] or {})[1]
        if not b or b.wait~="Stock target met" then print(id,b and b.cycle or "-",b and (b.wait or b.staff) or select(2,G.work.available(s,id))) end
    end
end
if arg[8] then require("tests.export")(s,arg[8]) end

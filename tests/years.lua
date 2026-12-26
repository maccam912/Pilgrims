local G=require("sim.game")
local P=require("tests.play")
local A=require("tests.steward")
local s=G.new(tonumber(arg[1]),tonumber(arg[2]),tonumber(arg[3]))
local actor,a=A.player({max=tonumber(arg[5]),cadence=tonumber(arg[6])})
local elapsed=os.clock()
P.run(s,(tonumber(arg[4]) or 12)*96,actor,tonumber(arg[7]) or 96)
P.report(s)
local C=G.core
print("Stock",C.items(s.stock))
for i,c in ipairs(G.story.chapters) do
    print(i,c.name,a.stamps[i+1] or "--")
end
print("Winters",s.winters,"Losses",s.deaths,"Births",s.births,"Events",a.events,"Sec",os.clock()-elapsed)
print("Buildings",#s.buildings,"Orders",#s.orders,"Requests",s.requests,"Relics",s.relics,"Techs",C.techs(s),"Ideas",s.ideas)
for i=1,5 do print(s.journal[i].text) end

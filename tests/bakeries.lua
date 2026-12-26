-- Compare responses to West Crag's bread goal in one campaign.
local G=require("sim.game")
local P=require("tests.play")
local T=G.training
local source=assert(arg[1],"Supply a network including West Crag")
local file=arg[2] or os.tmpname()
local function decline(_,choice) if choice then return 0 end end
local s=require("tests.import")(source)
if s.province~=11 then assert(G.realm.visit(s,11)) end
P.run(s,2*96,decline)
local left=16000-s.totals.bread
local made,days=G.accounts.pace(s,"bread",left)
assert(left>0 and left<=999 and made,"Choose a town approaching the bread goal")
print(s.name,s.totals.bread,left,made,days)
require("tests.export")(s,file)
for _,choice in ipairs({"steady","order","granaries","full staff","granaries full staff"}) do
    s=require("tests.import")(file)
    if choice:find("granaries") then for i=1,2 do assert(P.place(s,"barn")) end end
    if choice:find("full") then
        for _,b in ipairs(s.map.bytype.bakery) do G.work.staff(s,b,1) end
    end
    if choice~="steady" then assert(G.workorders.start(s,"bread",left)) end
    local start=s.day
    for i=1,96 do
        P.run(s,1,decline)
        if s.totals.bread>=16000 then break end
    end
    print(choice,s.day-start,s.totals.bread,math.floor(s.stock.bread),math.floor(G.core.food(s)),G.core.foodcap(s))
    if choice=="order" and s.totals.bread>=16000 then
        local need=10-T.count(s,"Food")
        for _,r in ipairs(T.roster(s,"Food",1)) do
            if need<=0 then break end
            if G.core.age(s,r.p)<45 and T.enrol(s,r.p,"Food") then need=need-1 end
        end
        for i=1,96 do
            if T.count(s,"Food")>=10 then break end
            P.run(s,1,decline)
        end
        print("After lessons",s.day-start,T.count(s,"Food"),G.projects.ready(s))
    end
end
if not arg[2] then os.remove(file) end

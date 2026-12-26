local G=require("sim.game")
local P=require("tests.play")
local C,E,S,W=G.core,G.work,G.story,G.world
local function tiny(s,event)
    if event then return 3 end
    if s.day==0 then
        P.place(s,"cabin"); P.place(s,"cutter"); P.place(s,"fish")
    end
end
local function prepared(s,event)
    if event then return 3 end
    if s.day==0 then
        for _,id in ipairs({"cabin","fish","cutter","forester","hunt"}) do
            local b=P.place(s,id)
            if b and id=="fish" then E.staff(s,b,1) end
        end
        P.mark(s,"stone",3); P.mark(s,"tree",5); P.mark(s,"ore",3)
    elseif s.day==11 then
        if W.count(s,"hunt")==0 then P.place(s,"hunt") end
        P.place(s,"tailor"); P.place(s,"field")
    elseif s.day==22 then P.place(s,"smith")
    elseif s.day==45 then
        for _,b in ipairs(s.buildings) do if b.type=="cutter" then E.staff(s,b,1) end end
    elseif s.day%96==0 then P.mark(s,"ore",3) end
end
local function run(script,yrs,n,region,mode)
    local alive,food,fuel,minFood,minFuel,loss,survived,sumMood=0,0,0,0,0,0,0,0
    for i=1,n do
        local s=G.new(13471*i+91,region or ((i-1)%4)+1,mode or 2)
        local lf,lw=1e6,1e6
        for day=1,yrs*96 do
            if s.over then break end
            P.run(s,1,script)
            if s.day>=55 and s.day<=96 then lf=math.min(lf,C.food(s));lw=math.min(lw,s.stock.firewood) end
        end
        if not s.over then alive=alive+1 end
        if s.deaths==0 then survived=survived+1 end
        food=food+C.food(s)
        fuel=fuel+s.stock.firewood
        loss=loss+s.deaths
        sumMood=sumMood+s.mood
        minFood=minFood+math.min(242,lf);minFuel=minFuel+math.min(152,lw)
    end
    return string.format("alive %2d/%d  intact %2d  avg deaths %.1f  food %3d  fuel %3d  mood %d  first winter lows %3d/%3d",alive,n,survived,loss/n,food/n,fuel/n,sumMood/n,minFood/n,minFuel/n)
end
local n=tonumber(arg[1]) or 12
for _,pair in ipairs({{"Idle",nil,1},{"Minimal",tiny,1},{"Basic",P.basic,1},{"Basic 3y",P.basic,3},{"Prepared",prepared,1},{"Prepared 3y",prepared,3}}) do
    print(string.format("%-14s",pair[1])..run(pair[2],pair[3],n))
end
for i=1,4 do print("Region "..i.."      "..run(prepared,2,math.ceil(n/2),i)) end
for _,m in ipairs({1,3}) do print("Difficulty "..m.."  "..run(prepared,2,n,nil,m)) end

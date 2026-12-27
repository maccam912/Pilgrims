local G=require("sim.game")
local P=require("tests.play")
local C,E,D,W=G.core,G.work,G.data,G.world
local function build(s,id)
    assert(P.place(s,id),("Could not place %s on seed %d, region %d, mode %d, day %d"):format(id,s.seed,s.region,s.mode,s.day))
end
local function tiny(s,event)
    if event then return 3 end
    if s.day==0 then
        for _,id in ipairs({"cabin","cutter","fish"}) do build(s,id) end
    end
end
local function prepared(s,event)
    if event then return 3 end
    if s.day==0 then
        for _,id in ipairs({"cabin","fish","cutter","forester"}) do build(s,id) end
        P.place(s,"hunt") -- Exile may need the first timber deliveries.
        P.mark(s,"stone",3); P.mark(s,"tree",5); P.mark(s,"ore",3)
    elseif s.day==11 then
        if W.count(s,"hunt")==0 then build(s,"hunt") end
        build(s,"tailor"); build(s,"field")
    elseif s.day==22 then build(s,"smith")
    elseif s.day==45 then
        local cutters=s.map.bytype.cutter
        assert(cutters and E.staff(s,cutters[1],1),"second woodcutter")
    elseif s.day%D.year_length==0 then P.mark(s,"ore",3) end
    -- Only completed buildings accept workers. Check each dawn, since the
    -- pier finishes on different days depending on the walk to the river.
    local pier=s.map.bytype.fish and s.map.bytype.fish[1]
    if pier and pier.want==1 then assert(E.staff(s,pier,1),"second fisher") end
end
local function run(script,yrs,n,region,mode)
    local alive,intact,loss,food,fuel,sumMood=0,0,0,0,0,0
    local minFood,minFuel,winters=0,0,0
    for i=1,n do
        local s=G.new(13471*i+91,region or ((i-1)%4)+1,mode or 2)
        local founders=#s.people
        local lf,lw,fished
        for day=1,yrs*D.year_length do
            if s.over then break end
            P.run(s,1,script)
            if script==prepared and not fished and s.day<=D.year_length then
                local pier=s.map.bytype.fish and s.map.bytype.fish[1]
                fished=pier and pier.want==2 and pier.staff==2
            end
            if s.day<D.year_length and C.season(s)==4 then
                lf=math.min(lf or math.huge,C.food(s))
                lw=math.min(lw or math.huge,s.stock.firewood)
            end
        end
        if script==prepared then assert(fished,"Second fisher never assigned on seed "..s.seed) end
        if not s.over then
            alive=alive+1
            local all=true
            for id=1,founders do if not C.getperson(s,id) then all=false;break end end
            if all then intact=intact+1 end
        end
        food=food+C.food(s)
        fuel=fuel+s.stock.firewood
        loss=loss+s.deaths
        sumMood=sumMood+s.mood
        -- A village lost before winter contributes no winter observations.
        if lf then
            minFood=minFood+lf;minFuel=minFuel+lw;winters=winters+1
        end
    end
    local lows=winters>0 and string.format("%.1f/%.1f",minFood/winters,minFuel/winters) or "n/a"
    return string.format("alive %2d/%d  intact %2d  avg deaths %.1f  food %5.1f  fuel %5.1f  mood %.1f  first winter lows %s (n=%d)",
        alive,n,intact,loss/n,food/n,fuel/n,sumMood/n,lows,winters)
end
local n=tonumber(arg[1] or 12)
assert(n and n>=1 and n%1==0,"Expected a positive number of seeds")
for _,pair in ipairs({{"Idle",nil,1},{"Minimal",tiny,1},{"Basic",P.basic,1},{"Basic 3y",P.basic,3},{"Prepared",prepared,1},{"Prepared 3y",prepared,3}}) do
    print(string.format("%-14s",pair[1])..run(pair[2],pair[3],n))
end
for i=1,4 do print("Region "..i.."      "..run(prepared,2,math.ceil(n/2),i)) end
for _,m in ipairs({1,3}) do print("Difficulty "..m.."  "..run(prepared,2,n,nil,m)) end

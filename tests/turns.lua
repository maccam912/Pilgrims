-- Controlled branch tests for every named long season. The last optional
-- section instead uses actual workers and public controls in a played town.
local G=require("sim.game")
local A,D,S,C,E,W=G.almanac,G.data,G.story,G.core,G.work,G.world
local function next_era(s,day)
    s.day=day;s.winters=math.floor(day/96)
    A.dawn(s)
end
local function supplies(s)
    for k in pairs(s.stock) do s.stock[k]=1200 end
end
for mode=1,3 do
    -- Stay uncommitted through the end of all 32 seasons.
    local unprepared=G.new(269,3,mode)
    for _,v in ipairs(A.turns.list) do
        assert(A.forecast(unprepared,v.id));A.day(unprepared)
        assert(S.choose(unprepared,0))
        local current=unprepared.almanac.front
        next_era(unprepared,current.start)
        assert(current.plan==0 and unprepared.map.era[v.gain[1]]>1)
        current.steady=A.need(v)
        next_era(unprepared,current.finish)
        assert(not unprepared.almanac.history[1].win and unprepared.almanac.won==0)
    end
    for plan=1,2 do
        local s=G.new(71973,1,mode)
        local _,_,house=E.place(s,"house",W.key(2,1),true);C.house(s,house)
        local q=s.almanac
        for i,v in ipairs(A.turns.list) do
            supplies(s)
            assert(D.item[v.good] and D.building[v.gain[1]])
            assert(A.custom(v) and A.forecast(s,v.id));A.day(s)
            assert(s.event.name==v.title and #A.values(s)==3 and not G.step(s))
            assert(S.choose(s,0) and not s.event)
            local front=q.front
            local future=C.weather(s,front.start)
            local before=A.values(s)
            assert(A.choose(s,plan));assert(not A.choose(s,plan))
            local after=A.values(s)
            assert(math.abs(after[1][2]-before[1][2]*(plan==1 and .25 or 1))<1e-4)
            assert(math.abs(after[3][2]-before[3][2]*(plan==2 and 1.5 or 1))<1e-4)
            -- Insulation changes the experience indoors, not the outdoor weather.
            assert(C.weather(s,front.start)==future)
            next_era(s,front.start)
            assert(s.map.era[v.gain[1]]>1)
            local k=v.good
            if plan==2 then
                A.collect(s,{coin=5})
                assert(front.packed==0)
                local n=front.amount
                C.give(s,{[k]=n})
                A.collect(s,{})
                assert(front.packed==0,"Imports entered the order")
                local deliver={[k]=n}
                C.give(s,deliver,"production")
                s.rules={[k]={keep=s.stock[k]}}
                A.collect(s,deliver)
                assert(front.packed==0,"Reserve used")
                s.rules=nil
                C.give(s,deliver,"production")
                local stock=s.stock[k]
                A.collect(s,deliver)
                assert(front.packed==n and s.stock[k]==stock-n)
                A.collect(s,deliver)
                assert(s.stock[k]==stock-n)
            end
            front.steady=A.need(v)-1
            A.day(s)
            local purse=s.stock.coin
            next_era(s,front.finish)
            assert(q.won==i and q.known[v.custom] and q.history[1].win and q.front==nil,v.id)
            assert(s.stock.coin==purse+(plan==2 and front.pay or 0))
            assert(A.used(s)<=A.slots(s))
            assert(not A.choose(s,1))
        end
        assert(A.slots(s)==3 and A.used(s)==3)
        for i,t in ipairs(A.customs) do
            if q.kept[t[1]] then assert(A.keep(s,i)) end
        end
        assert(A.used(s)==0 and not s.map.era)
        for i=1,3 do assert(A.keep(s,i)) end
        assert(not A.keep(s,4))
        G.restore(G.pack(s))
        assert(s.map.era.heat==.88 and s.map.era.harvest==1.12 and s.map.era.rot==.62)
    end
end
local s=G.new()
local q=s.almanac
local function begin(id)
    assert(A.forecast(s,id));A.day(s)
    assert(S.choose(s,2))
    next_era(s,q.front.start)
end
supplies(s)
begin("shoal")
for _,k in ipairs(D.food) do s.stock[k]=0 end
s.stock.smoked=22
A.collect(s,{smoked=22})
assert(q.front.packed==0)
C.adjust(s,"roots",192)
A.collect(s,{smoked=3})
assert(q.front.packed==3 and s.stock.smoked==19)
q.front.steady=300
next_era(s,q.front.finish)
assert(q.won==0 and s.stock.smoked==22,"Failed orders return goods")
s.stock.coat=C.target(s,"coat")
local target=s.stock.coat
begin("rime")
assert(C.target(s,"coat")>target)
s.limits.coat=12;assert(C.target(s,"coat")==12)
next_era(s,q.front.finish);s.limits.coat=nil
assert(C.target(s,"coat")==target)
A.forecast(s,"rime")
s.stock.stone=0
assert(not A.choose(s,1) and q.front.plan==0)
next_era(s,q.front.start+24)
assert(not A.choose(s,2) and q.front.plan==0)
print("32 long seasons × 3 approaches × 3 difficulties, protections, changing temperatures, customs, stock, deadlines and refunds passed")
if arg[1] then
    local P=require("tests.play")
    for plan=0,2 do
        s=require("tests.import")(arg[1])
        local v=s.almanac.front
        local start=s.day
        local need=v.amount
        local a=G.training.count(s,"Craft")
        assert(S.choose(s,plan))
        s.policy.arrivals=false
        P.run(s,v.finish-s.day,function(s,event) if event then return 0 end end)
        local result=assert(s.almanac.history[1])
        print("Plan",plan,"survived",s.day-start,"days, good",result.steady,"packed",result.packed,"/",need,"won",s.almanac.won,"food",math.floor(C.food(s)),"fuel",math.floor(s.stock.firewood))
        if plan==2 then
            assert(result.win)
            if arg[2] then require("tests.export")(s,arg[2]) end
        end
    end
end

-- Let the gatherers feed a town alone until the first missed meal.
-- All relief comes from existing jobs, affordable stores and new work.
local G,P=require("sim.game"),require("tests.play")
local C,O,E,S=G.core,G.outlook,G.work,G.story
local function start(seed,region,mode,lag)
    local s=G.new(seed,region,mode)
    assert(P.place(s,"cabin"))
    for day=1,96 do
        P.run(s,1)
        if s.fed<.99 then
            P.run(s,lag)
            if s.event then S.choose(s,0) end
            return s
        end
    end
    error("No missed meals")
end
local n=tonumber(arg[1]) or 1
local saved,hungry,deaths,total=0,0,0,0
for _,mode in ipairs({2,3}) do
    for i=1,n do for region=1,4 do
        local s=start(13471*i+91,region,mode,mode==3 and 8 or 11)
        local money,food=s.stock.coin,C.food(s)
        local regular=O.meal(s)
        assert(s.stock.coin==money and C.food(s)==food and s.policy.ration==2)
        assert(select(2,O.advice(s,"food"))=="meal")
        s.policy.ration=1
        local r=O.meal(s)
        assert(r.need==regular.needs[1] and r.after==100)
        assert(r.id and r.cost<=money and r.count+r.stock>=r.need and r.count+r.stock<r.need+1)
        local count=r.count+r.extra
        assert(count<=r.count+3 and count*r.price<=money)
        assert(S.trade(s,r.id,count,true))
        assert(not O.meal(s).id and O.meal(s).now==100)
        total=total+count*r.price
        local hut=s.map.bytype.gather[1]
        for j=1,2 do
            assert(select(2,O.advice(s,"food",true))=="plus:"..hut.k)
            assert(E.staff(s,hut,1));E.assign(s)
        end
        assert(hut.staff==3 and select(2,O.advice(s,"food",true))=="browse:fish")
        local pier=assert(P.place(s,"fish"))
        assert(P.place(s,"cutter"))
        for j=1,24 do
            if s.event then S.choose(s,0) end
            if pier.done and pier.want==1 then assert(E.staff(s,pier,1)) end
            P.run(s,1)
            if s.fed<.99 then hungry=hungry+1 end
            if j==1 and C.summary(s).hungry>0 then
                assert(G.warnings(s)[1].text:find("still hungry"))
            end
        end
        if not s.over then saved=saved+1 end
        deaths=deaths+s.deaths
    end end
end
print(saved,"towns survived",deaths,"deaths",hungry,"short meals",total,"silver spent")
if n<=5 then assert(saved==n*8 and deaths==0 and hungry==0) end
-- Reserve floors, partial purchases and exhausted offers.
local v=start(27033,1,3,0)
assert(v.stock.coin==30)
local p=O.meal(v)
assert(p.id=="roots" and p.after==81 and p.lean==100)
v.rules={coin={keep=21}}
assert(O.meal(v).count==2 and O.meal(v).cost==8)
v.bought.roots=29
assert(O.meal(v).id=="fish")
v.rules.coin.keep=30
assert(not O.meal(v).id)

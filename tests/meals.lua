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
        local s=start(13471*i+91,region,mode,mode==3 and 6 or 10)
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
            -- Slower hauls can leave a gap before the first fish arrive.
            if j>1 and C.food(s)<r.need then
                if s.stock.coin<20 and s.stock.stone>=8 then assert(S.trade(s,"stone",8,false)) end
                local offer=O.meal(s)
                if offer.id then
                    assert(S.trade(s,offer.id,offer.count,true))
                    total=total+offer.count*offer.price
                end
            end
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

-- In this Exile winter the lodge can outproduce the pier. The patient
-- also needs medicine, and the whole village is several meals behind.
local s=G.new(75,1,3)
P.run(s,16,P.basic)
local hut=s.map.bytype.gather[1]
assert(E.staff(s,hut,1))
P.run(s,48,P.basic)
assert(E.staff(s,hut,-1))
P.run(s,8,P.basic)
-- Control the illness separately from the delivery schedule.
if s.stock.herbs>=1 then assert(S.trade(s,"herbs",math.floor(s.stock.herbs),false)) end
s.people[1].sick=7
local t=G.life.care(s)
assert(t.short==1 and t.hungry==12 and t.sick==1)
assert(S.trade(s,"herbs",S.herb_offer(s,t.short),true))
s.policy.ration=1
local offer=O.meal(s)
assert(S.trade(s,offer.id,offer.count,true))
for _,kind in ipairs({"hunt","fish"}) do
    local b=s.map.bytype[kind][1]
    assert(select(2,O.advice(s,"food",true))=="plus:"..b.k)
    assert(E.staff(s,b,1));E.assign(s)
end
for i=1,24 do
    if s.event then assert(S.choose(s,0)) end
    local topup=O.meal(s)
    -- A later delivery can exhaust the silver from selling herbs. Trade
    -- spare timber only when the next meal cannot be covered.
    if topup.after<100 then
        assert(S.trade(s,"log",10,false))
        topup=O.meal(s)
    end
    if topup.id then assert(S.trade(s,topup.id,topup.count,true)) end
    P.run(s,1)
    assert(s.fed==1 and s.deaths==0)
end
assert(#s.people>=12 and C.summary(s).hungry==0)
print("Winter illness and hunger recovered with both crews and no missed meals")

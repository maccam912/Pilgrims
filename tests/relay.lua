-- Finite balance checks on turn-based circuits. Create synthetic qualified
-- towns only for the relay tests. No simulation runs between departure and return.
local G=require("sim.game")
local R,H,D,C=G.realm,G.crossing,G.data,G.core
local s=G.new(7346)
local function fill()
    for k in pairs(s.stock) do s.stock[k]=100000 end
end
assert(not H.start(s,1))
s.chapterwork.stage=6;s.chapterwork.dates={}
for i=2,13 do
    s.archives[i]={province=i,name=R.lands[i].name,people={},winters=123,chartered=true,chapterwork={stage=6,years=120,loads=0}}
end
s.realm.founded=13
fill()

-- Complete the final leg through the same handler as the travel button.
-- A replay has its own result even when it does not beat the best time.
local Relay=require("main.relay")
local function finish(s,q,id,pace)
    local first=s.realm.returned
    local a={s=s,stopId=id,pace=pace,settings={sounds=false}}
    function a:open(page) self.page=page end
    function a:dirty() end
    function a:save() end
    Relay.press(a,"advance_relay")
    local m=R.summary(s)
    assert(a.page=="homecoming" and a.topic.days==q.days)
    assert(a.topic.people==m.pop and a.topic.age==m.winters and a.topic.name==R.name(s,id))
    assert(s.realm.lastcrossing==q and H.record(s,q.trip).days<=q.days)
    if first then assert(a.topic~=first and s.realm.returned==first) end
    Relay.press(a,"homecoming")
    assert(a.topic==s.realm.returned)
end

local function travel(tier,policy,report)
    local coin=s.stock.coin
    assert(H.start(s,tier))
    assert(s.stock.coin==coin-H.trips[tier].cost.coin and not H.start(s,tier))
    local q=s.realm.journey
    local now=s.realm.day
    for step=1,H.trips[tier].stops do
        assert(not H.travel(s,q.at,1))
        local id=H.suggest(s)
        if policy=="unordered" then
            if not H.home(q) then
                for i=1,13 do if not q.seen[i] then id=i;break end end
            end
        end
        local function pick()
            if policy=="dash" then return 2 end
            if policy=="trail" or policy=="unordered" then return 1 end
            local remaining=H.trips[tier].stops-step+1
            local top,mode
            for m=1,4 do
                local ok,reason,leg=H.leg(s,id,m)
                if ok then
                    local f=q.meals-leg.meals
                    local h=q.fuel-leg.fuel
                    local score=leg.days+leg.meals*math.min(2,remaining*6/(q.meals+1))+leg.fuel*math.min(2,remaining*6/(q.fuel+1))
                    if not top or score<top then top,mode=score,m end
                end
            end
            return mode or 1
        end
        local ok,reason,leg=H.leg(s,id,pick())
        if not ok and policy=="adapt" and H.rest(s) then ok,reason,leg=H.leg(s,id,pick()) end
        if not ok then H.retire(s);return false,reason end
        local here=q.at
        if tier==#H.trips and id==q.origin then finish(s,q,id,leg.method)
        else assert(H.travel(s,id,leg.method)) end
        if report then print(here,id,leg.method,leg.sky,leg.days,q.days,q.meals,q.fuel) end
        if q.pending then
            local a,b=H.hosts[id][2],H.hosts[id][3]
            local function score(g)
                if policy=="adapt" then
                    local shortage=math.max(0,24-math.min(q.meals,q.fuel))
                    local speedup=shortage==0 and 1.95 or .7
                    return math.min(q.meals+g.meals,q.fuel+g.fuel)+g.time*speedup+(g.meals+g.fuel)*.22
                end
                return g.meals+g.fuel
            end
            local choice=score(a)>score(b) and 1 or 2
            assert(not H.travel(s,1,3) and H.accept(s,choice) and not H.accept(s,choice))
        end
    end
    assert(not s.realm.journey and H.record(s,tier) and s.realm.day==now)
    return true,q.days
end
if arg[2] then
    s=require("tests.import")(arg[2])
    local actor=tonumber(arg[1]) or 4
    local ok,days=travel(actor,"adapt",true)
    assert(ok,days)
    local r=s.realm.lastcrossing
    for _,leg in ipairs(r.legs) do print("tap",leg.to,leg.method,leg.gift or 0) end
    print("Returned",days,"days",s.realm.day,"calendar",R.summary(s).pop,"residents")
    if arg[3] then require("tests.export")(s,arg[3]) end
    return
end
do
    -- The first resupply and a long ride leave fewer than 16 days. A
    -- second stop is still unused, but there is no time to take it.
    assert(H.start(s,1) and H.can_rest(s) and H.rest(s))
    assert(H.travel(s,13,1) and not H.can_rest(s) and H.accept(s,1))
    local q=s.realm.journey
    local days,meals,fuel=q.days,q.meals,q.fuel
    local can,why=H.can_rest(s)
    assert(not can and why=="No time to resupply" and not H.rest(s))
    assert(q.waits==1 and q.days==days and q.meals==meals and q.fuel==fuel)
    assert(H.retire(s) and H.start(s,1) and H.rest(s) and H.rest(s))
    can,why=H.can_rest(s)
    assert(not can and why=="No resupplies left" and not H.rest(s))
    assert(H.retire(s))
end
local N=tonumber(arg[1]) or 200
for tier=1,4 do
    for _,policy in ipairs({"unordered","dash","trail","adapt"}) do
        local wins,sum,best=0,0,999
        for i=1,N do
            fill()
            s.realm.seed=7346*i
            s.realm.journeys=0
            local won,n=travel(tier,policy,false)
            if won then wins=wins+1;sum=sum+n;best=math.min(best,n) end
        end
        print(("%d stops, %-10s %3d/%d · mean %.1f · best %s"):format(H.trips[tier].stops,policy,wins,N,sum/math.max(1,wins),best==999 and "-" or best))
    end
end
fill();s.realm.seed=7346;s.realm.journeys=0
print("Final trial",travel(4,"adapt",true))

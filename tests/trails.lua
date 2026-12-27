-- A gatherer can lose their job while still carrying the last basket.
-- Depart in that gap and check both the town and the returning scouts.
local G,P=require("sim.game"),require("tests.play")
local E,W,S,C=G.work,G.world,G.story,G.core
-- Optional campaign comparison. Run with a map count on either build.
-- Observe departures without changing the steward's decisions.
if tonumber(arg[1]) then
    local trips,couriers,units,days,complete=0,0,0,0,0
    for seed=1,tonumber(arg[1]) do
        local s=G.new(seed*7346,(seed-1)%4+1,2)
        local play=require("tests.steward").player({max=115,cadence=3,extra=require("tests.crafts").manage})
        P.run(s,12*96,function(t,choice)
            local before=t.trip
            local decision=play(t,choice)
            if t.trip and not before then
                trips=trips+1
                for _,id in ipairs({t.trip.first,t.trip.second}) do
                    local p=C.getperson(t,id)
                    if p.load and next(p.load) then
                        couriers=couriers+1
                        days=days+t.trip.due-t.day
                        for _,n in pairs(p.load) do units=units+n end
                    end
                end
            end
            return decision
        end)
        assert(not s.over,s.over)
        if s.relics==#S.routes then complete=complete+1 end
    end
    print("Expeditions",trips,"loaded scouts",couriers,"units",units,"scout days",days,"all relics",complete)
    return
end
local function reload(s)
    local f=os.tmpname()
    require("tests.export")(s,f)
    local t=require("tests.import")(f)
    os.remove(f)
    return t
end
local function place(s,id,x)
    local k=W.key(x,0)
    assert(W.allowed(s,id,k))
    local ok,why,b=E.place(s,id,k,true)
    assert(ok,why)
    return b
end
local function courier()
    local s=G.new()
    assert(E.staff(s,s.map.bytype.gather[1],-1))
    place(s,"camp",2)
    local b=place(s,"gather",-10)
    local p=s.people[10]
    assert(G.training.prefer(s,p,"Wild"))
    E.assign(s)
    for i=1,120 do
        assert(G.step(s))
        if p.load then break end
    end
    assert(p.load.berries==6)
    assert(E.staff(s,b,-1))
    E.assign(s)
    assert(not p.job and p.drop)
    return s,p
end
do
    local s,p=courier()
    local before=s.stock.smoked
    assert(S.travel(s,1))
    assert(not p.away,"Trail party took the last basket away")
    assert(s.trip.first==9 and s.trip.second==8)
    assert(not S.travel(s,1) and s.stock.smoked==before-S.routes[1].need.smoked)
    s=reload(s)
    P.run(s,3)
    assert(s.trip and s.totals.berries==6 and not C.getperson(s,p.id).drop)
    assert((s.map.cargo.berries or 0)==0)
    P.run(s,10)
    assert(not s.trip and s.relics==1 and s.totals.berries==6)
    print("The last six berries arrived while both scouts were away")
end
do
    local s=G.new()
    assert(not S.can_travel(s,1))
    place(s,"camp",2)
    local before=s.stock.tools
    local food=s.stock.smoked
    s.stock.smoked=13
    local ok,why=S.can_travel(s,1)
    assert(not ok and why=="Need 1 more smoked food")
    assert(not S.travel(s,1) and s.stock.tools==before and s.stock.smoked==13)
    s.stock.smoked=food
    for i=5,10 do s.people[i].sick=1 end
    ok,why=S.can_travel(s,1)
    assert(not ok and why=="Need five healthy adults in town")
    s.people[5].sick=0
    for i=1,4 do
        local p=s.people[i]
        p.drop=W.center;p.load={log=1}
    end
    ok,why=S.can_travel(s,1)
    assert(not ok and why:find("deliveries") and not S.travel(s,1))
    assert(not s.trip and s.stock.tools==before)
    -- Three people making deliveries still count toward the five at home.
    s.people[4].load=nil;s.people[4].drop=nil
    s.people[5].job=W.key(-3,1)
    local ready,_,first,second=S.can_travel(s,1)
    assert(ready and first.id==4 and second.id==5 and not s.trip and s.stock.tools==before)
    assert(S.travel(s,1) and s.trip.first==first.id and s.trip.second==second.id)
    print("Healthy population, available scouts and idle-first selection passed")
end
do
    -- The party takes provisions. Do not hide a low pantry behind yesterday's
    -- hunger or advise heating the house of someone still away.
    local s=G.new()
    place(s,"camp",2)
    local ok,_,p,q=S.can_travel(s,1)
    assert(ok)
    p.hunger=.4;p.cold=.5;p.health=86
    q.hunger=.3
    assert(S.travel(s,1))
    s=reload(s)
    for _,id in ipairs(G.data.food) do s.stock[id]=0 end
    s.stock.roots=C.consumption(s)*5
    local m,t=C.summary(s),G.life.care(s)
    assert(m.away==2 and m.hungry==0 and m.freezing==0 and m.chilled==0)
    assert(t.hungry==0 and t.cold==0 and #t.patients==0)
    local alert
    for _,a in ipairs(G.warnings(s)) do if a.icon=="food" then alert=a.text end end
    assert(alert and alert:find("days of food"))
    P.run(s,S.routes[1].days,function() return 0 end)
    p=C.getperson(s,p.id)
    assert(not p.away and p.hunger==.4 and p.cold==.5)
    assert(C.summary(s).hungry>=2 and G.life.care(s).cold>=1)
    print("Household alerts exclude scouts until they return")
end
do
    -- In older saves a scout might already be away with a load. The original
    -- party and its payment stand. The courier finishes once they return.
    local s,p=courier()
    local other=s.people[9]
    assert(C.pay(s,S.routes[1].need,"trails"))
    p.away=true;other.away=true
    s.trip={id=1,due=s.day+13,first=p.id,second=other.id}
    s=reload(s)
    P.run(s,12)
    assert(s.trip and s.map.cargo.berries==6 and not s.totals.berries)
    s=reload(s)
    P.run(s,4)
    assert(not s.trip and s.relics==1 and s.totals.berries==6)
    assert((s.map.cargo.berries or 0)==0 and s.entries["-trails"].smoked==14)
    print("Legacy expedition delivered its original load exactly once")
end

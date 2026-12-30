-- Fixtures isolate reach, rates, payments and succession. See lineage.lua and
-- promises.lua for time to make the same objects with ordinary play.
local G=require("sim.game")
local C,E,K,H,D,W=G.core,G.work,G.keepsakes,G.homes,G.data,G.world
local function nearby(a,b)
    assert(math.abs(a-b)<.000001,a.." ~= "..b)
end
local function reload(s)
    local f=os.tmpname()
    require("tests.export")(s,f)
    local restored=require("tests.import")(f)
    os.remove(f)
    return restored
end
local function remove(s,p)
    for i,q in ipairs(s.people) do
        if q==p then table.remove(s.people,i);break end
    end
    C.house(s);K.reconcile(s);E.assign(s)
end
local function make(s,skill,id,path)
    local d=K.books[skill]
    s.winters=math.max(s.winters,d.winters)
    local v=K.story(s,skill,path)
    assert(K.begin(s,skill,path,id))
    s.promise.ticks=d.days*D.ticks
    if path==1 then s.promise.days=v.need
    else C.adjust(s,v.good,v.need,"production") end
    for key,n in pairs(v.cost) do s.stock[key]=n end
    assert(K.seal(s))
    E.assign(s)
    return K.get(s,skill)
end
do
    local s=G.new(7346)
    assert(not s.keepsakes and not s.promise)
    assert(not K.begin(s,"Wild",1,11))
    assert(not K.begin(s,"Care",1,1))
    assert(not K.begin(s,"Wild",0,1))
    s.totals.smoked=625
    assert(K.begin(s,"Wild",2,1))
    assert(not K.begin(s,"Wild",1,2))
    assert(not K.choose(s,"Wild",2))
    assert(not K.seal(s))
    C.adjust(s,"smoked",100,"trade")
    C.adjust(s,"smoked",100,"freight")
    C.adjust(s,"smoked",13,"production")
    s.promise.ticks=58
    remove(s,s.people[1])
    assert(not s.promise.maker)
    s=reload(s)
    assert(K.choose(s,"Wild",2))
    local days,n,ok=K.progress(s)
    assert(days==58/12 and n==13 and not ok)
    C.adjust(s,"smoked",31,"production")
    assert(not K.seal(s))
    s.promise.ticks=120
    s.stock.hide=1
    local before=s.stock.log
    assert(not K.seal(s) and s.stock.log==before)
    K.day(s)
    assert(s.promise.ready)
    s.stock.hide=3
    assert(K.seal(s))
    assert(not K.seal(s) and s.stock.log==before-4 and s.stock.hide==1)
    assert(s.entries["-keepsake"].log==4 and s.entries["-keepsake"].hide==2)
    assert(not K.begin(s,"Wild",1,3))
    s.winters=6
    assert(not K.begin(s,"Soil",2,2))
    assert(K.begin(s,"Soil",2,3))
    assert(K.stop(s) and not s.promise and K.count(s)==1)
    print("Locks, local goods, replacement, payment and cancellation")
end
do
    local s=G.new(7346)
    local p=s.people[1]
    local q=s.people[11]
    assert(not K.condition(s,p,"Wild") and K.condition(s,p,"Care"))
    assert(E.place(s,"house",W.key(2,0),true))
    assert(E.place(s,"house",W.key(-14,1),true))
    C.house(s)
    local list=K.addresses(s,p,"Wild",1)
    assert(list[1].match==true and list[2].match==false)
    local dest=list[1].home.k
    assert(H.move(s,p,dest))
    assert(q.home==dest and K.condition(s,p,"Wild"))
    assert(K.coverage(s,"Wild",1,p.home)==list[1].reach)
    assert(K.condition(s,p,"Stone"))
    s.stock.coat=0
    assert(not K.condition(s,p,"Craft"))
    for _,who in ipairs(s.people) do who.coat=5 end
    assert(K.condition(s,p,"Craft"))
    s.variety=5
    assert(K.condition(s,p,"Soil") and not K.condition(s,p,"Food"))
    assert(E.place(s,"market",W.key(3,0),true))
    assert(K.condition(s,p,"Food") and K.condition(s,p,"Wood"))
    s.temp=9
    assert(not K.condition(s,p,"Wood"))
    local r=make(s,"Wild",1,1)
    assert(r.holder==1 and s.map.heircounts.Wild==list[1].reach)
    assert(W.neighbour(s,q,"Wild"))
    local home=p.home
    local n=K.coverage(s,"Wild",1,home)
    p.away=true;E.assign(s)
    assert(not W.neighbour(s,q,"Wild"))
    p.away=nil;E.assign(s)
    assert(s.map.heircounts.Wild==n)
    assert(H.move(s,p,list[2].home.k));E.assign(s)
    assert(W.neighbour(s,q,"Wild") and not W.neighbour(s,s.people[2],"Wild"))
    print("Household preview, relocation, seven home requirements and absence")
end
do
    local s=G.new(7346)
    local p=s.people[1]
    local b=s.map.bytype.gather[1]
    -- Hold the neighbourhood fixed while measuring the Wood keepsake.
    local alone=C.heat(s,p,-12)
    assert(E.place(s,"house",W.key(0,1),true));C.house(s)
    local heat=C.heat(s,p,-12)
    nearby(heat/alone,.95)
    local food=C.needs(s,p)
    local speed=E.rate(s,{type="cabin",done=false},p)
    local function pace()
        -- Both speeds leave fractional progress on the first step.
        p.k=W.key(0,-1);p.to=W.center;p.path=nil;p.pace=0
        W.walk(s,p,p.to)
        return p.pace
    end
    local walk=pace()
    local function shift()
        for _,who in ipairs(s.people) do who.job=nil end
        p.job=b.k;p.k=b.k;p.practice=20;p.drop=nil
        b.batch=0;b.staff=1;b.wait=nil
        s.wear=0;s.reassign=false
        E.tick(s)
        return p.practice-20,s.wear
    end
    local base,wear=shift()
    assert(base>0 and heat>0 and walk>0 and wear==1)
    -- The original worker and immediate neighbours hold each object.
    for i,skill in ipairs(K.order) do make(s,skill,i,1) end
    assert(K.count(s)==7)
    s.stock.tools=10
    for _,skill in ipairs(K.order) do assert(W.neighbour(s,p,skill),skill) end
    nearby(C.needs(s,p)/food,.87)
    nearby(C.heat(s,p,-12)/heat,.75)
    nearby(E.rate(s,{type="cabin",done=false},p)/speed,1.26)
    nearby(pace()/walk,1.18)
    local work,dur=shift()
    nearby(work/base,1.45)
    nearby(dur/wear,.75)
    local care=assert(s.map.heirhomes[p.home])
    local chance=G.life.illness(s,p)
    care.Care=nil
    nearby(chance/G.life.illness(s,p),.67)
    print("Walking, insulation, construction, food, learning, tool wear and illness")
end
do
    for _,province in ipairs({1,4}) do
        local s=G.new(7346,1,2,province)
        local b=s.map.bytype.gather[1]
        local rate=E.rate(s,b)
        make(s,"Wild",1,2)
        nearby(E.rate(s,b)/rate,province==1 and 1.16 or 1.21)
        local p=s.people[1]
        assert(E.place(s,"house",W.key(-12,0),true));C.house(s)
        assert(H.move(s,p,W.key(-12,0)));E.assign(s)
        nearby(E.rate(s,b),rate)
        assert(s.map.heircounts.Wild==0)
    end
    print("Trade bonus, different commissions and distance")
end
do
    local s=G.new(7346)
    local p=s.people[1]
    local q=s.people[11]
    local r=make(s,"Wild",1,1)
    assert(not K.pass(s,"Wild") and not K.choose(s,"Wild",1))
    assert(K.candidates(s,"Wild")[1].p==q)
    remove(s,p)
    assert(r.holder==nil and r.heir==q.id and not K.ready(s,"Wild"))
    assert(not K.choose(s,"Wild",2))
    s=reload(s)
    q=C.getperson(s,11)
    r=K.get(s,"Wild")
    s.day=q.born+1151
    K.day(s);assert(not r.holder)
    s.day=s.day+1
    K.day(s)
    assert(r.holder==11 and not r.heir and r.pages[2].link=="Child" and r.pages[2].age==12)
    remove(s,q)
    assert(not r.holder and not r.heir and C.getperson(s,5).kin==p.kin)
    assert(K.choose(s,"Wild",5))
    for i=1,30 do
        remove(s,C.getperson(s,r.holder))
        local fresh=C.add_person(s,25)
        s.day=s.day+96
        assert(K.choose(s,"Wild",fresh.id))
    end
    s.day=math.ceil(s.day/96)*96
    K.reconcile(s)
    s=reload(s)
    r=K.get(s,"Wild")
    assert(#r.pages==12 and r.pages[1].name==p.name and r.count==33)
    local n=0
    for _ in pairs(r.past) do n=n+1 end
    assert(n==1)
    print("Young successor, unrelated surname, appointment and bounded book")
end
do
    local s=G.new(7346)
    local r=make(s,"Wild",1,1)
    local p=s.people[11]
    p.born=K.term-64-12*D.year_length
    assert(K.choose(s,"Wild",p.id))
    s.day=C.comes_of_age(p)-1
    assert(select(2,K.ready(s,"Wild"))=="In 65 days")
    s.day=s.day+1
    assert(select(2,K.ready(s,"Wild"))=="In 64 days")
    -- The keeper dies during the heir's expedition. The two-year
    -- voluntary term no longer applies, but the scouts must be home.
    p.away=true;s.people[2].away=true
    s.trip={id=6,due=s.day+14,first=p.id,second=2}
    remove(s,s.people[1])
    local ok,note,route=K.ready(s,"Wild")
    assert(not ok and note=="Home in 14 days" and route=="trails")
    s.day=s.trip.due
    K.day(s);assert(not r.holder)
    G.story.day(s);E.assign(s)
    assert(not p.away and not r.heir and r.holder==p.id and r.count==2)
    assert(r.pages[2].day==s.day and r.pages[2].reason=="Inherited")
    assert(not K.withdraw(s,"Wild"))
    local saved=reload(s)
    assert(saved.journal[1].trail==6 and saved.journal[2].keepsake=="Wild")
    local copy=K.get(saved,"Wild")
    assert(copy.holder==r.holder and copy.count==2 and copy.pages[2].day==r.since)
    print("Combined age and term, scout succession on return and reload")
end
do
    local s=G.new(7346)
    local r=make(s,"Wild",1,2)
    assert(not K.choose(s,"Wild",6))
    assert(K.choose(s,"Wild",2))
    assert(K.choose(s,"Wild",11))
    assert(K.withdraw(s,"Wild") and not r.heir)
    assert(K.choose(s,"Wild",2))
    assert(K.place(s,2)=="Wild" and not K.place(s,11))
    s.winters=12
    assert(not K.begin(s,"Wood",1,2))
    s.day=192
    s.people[2].away=true
    assert(not K.pass(s,"Wild"))
    s.people[2].away=nil
    assert(K.pass(s,"Wild"))
    assert(r.pages[1].closed==192 and not r.pages[2].closed)
    remove(s,s.people[2])
    local kid=C.getperson(s,12)
    assert(r.heir==kid.id and not r.holder)
    s.day=kid.born+1152;K.day(s)
    assert(r.holder==kid.id and r.count==3)
    remove(s,kid)
    assert(not K.choose(s,"Wild",1))
    assert(K.choose(s,"Wild",7))
    local other=G.new(843,2,2,2)
    s.archives[2]=G.localstate(other)
    assert(G.realm.visit(s,2))
    assert(not s.keepsakes and not s.promise)
    assert(G.realm.visit(s,1))
    assert(K.get(s,"Wild").holder==7)
    print("Eligibility, assignments, travel, voluntary succession and town archives")
end

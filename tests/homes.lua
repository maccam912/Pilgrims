local G,P=require("sim.game"),require("tests.play")
local C,D,E,H,T,W=G.core,G.data,G.work,G.homes,G.training,G.world
local function build(s,id)
    local ok,note,b=E.place(s,id,P.site(s,id),true)
    assert(ok,note)
    C.house(s,b)
    return b
end
local function validate(s)
    local homes,placed,ids={},0,{}
    for _,p in ipairs(s.people) do
        assert(not ids[p.lineage]);ids[p.lineage]=true
        if p.home>0 then
            assert(s.map.build[p.home].done)
            homes[p.home]=(homes[p.home] or 0)+1
            placed=placed+1
        end
        assert(p.face>=1 and p.face<=24 and H.portrait(s,p))
    end
    assert(placed==math.min(C.beds(s),#s.people))
    for _,b in ipairs(s.buildings) do
        local d=D.building[b.type]
        if b.done and d.beds then assert(b.residents==(homes[b.k] or 0) and b.residents<=d.beds) end
    end
end
local s=G.new()
local p,q,c=s.people[1],s.people[2],s.people[11]
assert(c.parent==p.lineage and c.home>0 and c.home==p.home and q.home==s.people[12].home)
local first=p.home
assert(#H.relatives(s,p)==1 and H.relatives(s,c)[1].p==p)
assert(#H.addresses(s,c)==0)
local start=T.level(c,c.family_skill)
T.family(s);assert(T.level(c,c.family_skill)>start)
p.sick=3;T.family(s);assert(T.level(c,c.family_skill)==start+1.5)
p.sick=0
local home=build(s,"cabin")
assert(not H.move(s,p,W.center))
build(s,"cabin")
local second=build(s,"cabin")
assert(#H.group(s,c)==2 and H.move(s,c,second.k))
assert(c.home==second.k and p.home==c.home)
local some=build(s,"house")
assert(p.home==second.k and c.home==second.k)
validate(s)
local fixed={}
for _,a in ipairs(s.people) do fixed[a.id]=a.home end
local removed=table.remove(s.people,5)
C.house(s)
for _,a in ipairs(s.people) do assert(fixed[a.id]==a.home) end
assert(E.remove(s,second.k))
assert(p.home>0 and p.home==c.home and not p.pinned)
validate(s)
local g=C.add_person(s,0,c.kin)
c.born=-2053
H.child(s,g,c)
C.house(s)
assert(#H.relatives(s,g)==2 and H.relatives(s,g)[2].role=="Grandparent")
s.memorial[1]=H.remember(s,p,"old age")
table.remove(s.people,1)
C.house(s)
assert(H.relatives(s,c)[1].p.cause=="old age")
local t=G.new(456,3,2,2)
local migrant=table.remove(s.people,1)
t.people[#t.people+1]=migrant
migrant.id=t.next_person;t.next_person=t.next_person+1
s.archives[2]=G.localstate(t)
C.house(s)
local r=H.relatives(s,C.getperson(s,12))
assert(r[1].p==migrant and r[1].province==2)
validate(s)
print("Stable beds, family lessons, pinning, relocation, deaths, parents and cross-valley relatives passed")
-- The starting family can keep its cabin without a single spare bed. Either
-- record controls the whole household, even after saving and loading.
for _,id in ipairs({1,11}) do
    local town=G.new(7346)
    local parent,child=town.people[1],town.people[11]
    local home=parent.home
    assert(home==child.home and #H.addresses(town,child)==0)
    local before=town.map.build[home].residents
    assert(H.pin(town,town.people[id],true))
    assert(parent.pinned==home and child.pinned==home and town.map.build[home].residents==before)
    town=G.restore(G.pack(town))
    parent,child=town.people[1],town.people[11]
    local current,kept=H.shared_home(town,H.group(town,child))
    assert(current.k==home and kept)
    build(town,"house");build(town,"house")
    assert(parent.home==home and child.home==home)
    assert(H.pin(town,id==1 and child or parent,false))
    assert(not parent.pinned and not child.pinned)
    local nextHome=build(town,"house")
    assert(parent.home==nextHome.k and child.home==nextHome.k)
    validate(town)
end
do
    local town=G.new()
    local alone
    for _,q in ipairs(town.people) do
        if q.home==0 then
            assert(not H.pin(town,q,true) and not q.pinned)
        elseif #H.group(town,q)==1 then alone=q end
    end
    assert(alone and H.pin(town,alone,true) and alone.pinned==alone.home)
    assert(H.pin(town,alone,false) and not alone.pinned)
    validate(town)
end
print("Keeping an existing home from parent and child records, restoring and allowing upgrades passed")
-- A closer cabin must not hide a suitable stone house from a growing family.
for _,scenario in ipairs({"move","pinned","no room","reunite"}) do
    local town=G.new(7346)
    local function place(kind,x)
        local k=W.key(x,0)
        assert(W.allowed(town,kind,k))
        local ok,note,b=E.place(town,kind,k,true)
        assert(ok,note)
        C.house(town,b)
        return b
    end
    local first=place("house",-4)
    local cabin=place("cabin",-5)
    place("house",-11)
    local parent=town.people[7]
    assert(parent.home==first.k and first.residents==6 and cabin.residents==0)
    local spare=scenario~="no room" and place("house",-12)
    if scenario=="pinned" then assert(H.move(town,parent,first.k)) end
    if scenario=="reunite" then
        -- A child already living at the destination needs no extra bed.
        local sibling=C.add_person(town,4,parent.kin)
        H.child(town,sibling,parent)
        sibling.home=spare.k
        for i=1,3 do C.add_person(town,24).home=spare.k end
        C.house(town)
        assert(spare.residents==4 and #H.group(town,parent)==2)
    end
    local baby=C.add_person(town,0,parent.kin)
    H.child(town,baby,parent)
    C.house(town)
    if scenario=="move" or scenario=="reunite" then
        assert(parent.home==spare.k and baby.home==parent.home,scenario)
        T.family(town)
        assert(T.level(baby,baby.family_skill)==1.5)
    else
        assert(parent.home==first.k and baby.home==cabin.k,scenario)
        if scenario=="no room" then
            -- Reuniting this family takes precedence over six upgrades.
            for i=1,6 do C.add_person(town,24) end
            C.house(town)
        end
        local built=place("house",-13)
        if scenario=="pinned" then
            assert(parent.home==first.k and baby.home==cabin.k and parent.pinned==first.k)
            local shared,pinned=H.shared_home(town,H.group(town,baby))
            assert(not shared and pinned)
            assert(not H.pin(town,baby,true) and not baby.pinned and parent.pinned==first.k)
            assert(H.pin(town,baby,false) and not parent.pinned)
        else
            assert(parent.home==built.k and baby.home==parent.home)
        end
    end
    validate(town)
end
print("Newborns, family reunions, fixed homes and colder fallback beds passed")
-- On the first birth day every eligible parent lives in a full cabin.
-- An unpinned family moves together. A pinned parent keeps the old address.
for _,pin in ipairs({false,true}) do
    local town=G.new(7346)
    for i=1,8 do C.add_person(town,24) end
    for i=1,5 do build(town,"cabin") end
    local old={}
    for _,resident in ipairs(town.people) do
        old[resident.lineage]=resident.home
        assert(town.map.build[resident.home].residents==4)
        if pin then assert(H.pin(town,resident,true)) end
    end
    town.stock.bread=280
    P.run(town,5)
    assert(town.births==1)
    local child=town.people[#town.people]
    local parent=H.relatives(town,child)[1].p
    assert(child.home~=old[child.parent] and child.home>0)
    assert(parent.home==(pin and old[child.parent] or child.home))
    local record
    for _,row in ipairs(town.journal) do if row.person==child.id then record=row end end
    assert(record and record.k==child.home and record.text:find(child.name,1,true))
    assert(T.family_status(town,child)==(pin and "apart" or "ready"))
    if pin then
        local dest
        for _,choice in ipairs(H.addresses(town,child)) do
            if choice.home.k~=record.k then dest=choice.home.k;break end
        end
        assert(dest and H.move(town,child,dest) and child.home==dest)
        assert(T.family_status(town,child)=="ready")
    end
    town=G.restore(G.pack(town))
    assert(C.getperson(town,record.person).home==parent.home)
    validate(town)
end
print("Birth notices follow the newborn after settling together or apart")
-- Displace and settle irregular households in a saturated neighbourhood.
for seed=1,20 do
    local town=G.new(seed*125)
    for i=1,96 do
        if i%7==1 then build(town,D.homes[1+i%3]) end
        local adult=C.add_person(town,24)
        local child=C.add_person(town,0,adult.kin)
        H.child(town,child,adult)
        C.house(town)
        if i%5==2 then table.remove(town.people,i);C.house(town) end
        if i%13==4 then
            local b=town.buildings[#town.buildings]
            assert(E.remove(town,b.k))
        end
        validate(town)
    end
    G.restore(G.pack(town));validate(town)
end
print("1,920 family arrivals checked across 20 maps")

-- Compare marginal service previews with the same morale factors that
-- appear in the town ledger. Keep every fifth site to test overlaps.
do
    local function bonus(s,id)
        G.life.morale(s,true)
        local key=id=="well" and "Well water" or "Market access"
        for _,r in ipairs(s.map.morale) do if r[1]==key then return r[2] end end
    end
    local n,over,empty,gain=0,0,0,0
    local function check(s,id,k)
        local r=G.life.coverage(s,id,k)
        local before=bonus(s,id)
        assert(E.place(s,id,k,true))
        local after=bonus(s,id)
        local actual=G.life.coverage(s,id,k)
        assert(before+r.points==after and actual.added==r.added and actual.residents==r.residents)
        if r.added<r.residents then over=over+1 end
        if r.residents==0 then empty=empty+1 end
        if r.points>0 then gain=gain+1 end
        n=n+1
        if n%5~=0 then assert(E.remove(s,k));assert(bonus(s,id)==before) end
    end
    for i=1,8 do
        local s=G.new(1093*i,(i-1)%4+1,2)
        assert(E.place(s,"cabin",W.key(0,2),true));C.house(s)
        for _,id in ipairs({"market","well"}) do
            for x=-8,8,2 do for y=-5,6,3 do
                local k=W.key(x,y)
                if W.allowed(s,id,k) then check(s,id,k) end
            end end
        end
    end
    assert(over>0 and empty>0 and gain>0)
    print(n,"service previews",over,"overlaps",empty,"outside reach",gain,"morale gains")
end

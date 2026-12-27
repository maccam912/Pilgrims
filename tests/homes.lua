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
        else
            assert(parent.home==built.k and baby.home==parent.home)
        end
    end
    validate(town)
end
print("Newborns, family reunions, fixed homes and colder fallback beds passed")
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

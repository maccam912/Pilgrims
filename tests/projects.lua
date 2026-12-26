-- Gate and payment contracts. See progress.lua for a run with real economic inputs.
local G=require("sim.game")
local P,D,R,E,W,C=G.projects,G.data,G.realm,G.work,G.world,G.core
local atlas=assert(io.open('assets/world.atlas')):read('*a')
local names={}
local function icon(k)
    assert(atlas:find('/'..k..'.png',1,true) or atlas:find('/i_'..k..'.png',1,true) or atlas:find('/u_'..k..'.png',1,true),k)
end
local function before(s,id)
    if id==1 then return E.place(s,"trade",W.key(3,2),true) end
end
local total=0
for id,book in ipairs(P.stories) do
    local s=G.new(7994,1,2,id)
    local landmark=D.monuments[id]
    local def=D.building[landmark]
    assert(def.monument==id and def.unique and #book==6)
    icon(landmark);icon(landmark.."_snow")
    for i,t in ipairs(book) do
        total=total+1
        assert(not names[t.name],t.name)
        names[t.name]=true
        icon(t.icon)
        local rows=P.conditions(s,i)
        assert(#rows<=5 and #rows>=3)
        for j,row in ipairs(rows) do
            icon(row.icon)
            assert(row.info and #row.info>9 and row.need>0 and type(row.n)=="number")
            if row.kind=="build" then assert(not D.building[row.key].unique or row.need==1) end
        end
        local qty=0
        for k,n in pairs(t.goods) do assert(D.item[k] and n>0);qty=qty+1 end
        assert(qty==(id>1 and i==1 and 2 or 3))
        assert(not P.ready(s,i))
        assert(not P.complete(s,i))
    end
    for k in pairs(s.stock) do s.stock[k]=9999 end
    assert(not E.available(s,landmark))
    s.chapterwork.stage=3
    assert(E.available(s,landmark))
    assert(not E.available(s,D.monuments[id%13+1]))
    if def.terrain=="far" then
        local k=W.key(math.floor(W.river(s,0)+.5),0)
        E.place(s,"bridge",k,true)
    end
    local spot
    for _,q in ipairs(s.map.tiles) do
        if W.allowed(s,landmark,q.k) then spot=q.k;break end
    end
    assert(spot,"No site available for "..landmark)
    assert(E.place(s,landmark,spot))
    assert(not E.available(s,landmark))
    assert(not W.count(s,landmark) or W.count(s,landmark)==0)
    assert(E.remove(s,spot))
    local _,_,b=E.place(s,landmark,spot,true)
    assert(not E.remove(s,spot))
    assert(W.count(s,landmark)==1)
    local function ratio(work)
        local rate=G.regions.rate(s,{type=work})
        s.map.count[landmark]=nil
        local plain=G.regions.rate(s,{type=work})
        s.map.count[landmark]=1
        return rate/plain
    end
    if id==4 then
        assert(math.abs(ratio("fish")-1/.58)<.00001)
        assert(math.abs(ratio("boatyard")-1.3)<.00001)
    elseif id==7 then assert(ratio("garden")==1.35)
    elseif id==8 then assert(math.abs(ratio("optic")-1.5)<.00001)
    elseif id==9 then s.day=67;assert(ratio("fish")==2) end
    if id==3 or id==11 or id==13 then
        local amount=C.heat(s,s.people[1],-18)
        s.map.count[landmark]=nil
        local raw=C.heat(s,s.people[1],-18)
        assert(amount/raw<.75,id)
    end
end
assert(total==78)
local s=G.new(7346)
before(s,1)
s.chartered=true;s.relics=3;s.chapterwork.years=2
local t=P.stories[1][1]
for k,n in pairs(t.goods) do s.stock[k]=n end
s.stock.coin=P.grants[1]-1
assert(not P.complete(s,1) and s.stock.ale==16)
s.stock.coin=P.grants[1]
s.stock.bread=51.99
assert(not P.complete(s,1) and s.stock.plank==22)
s.stock.bread=52
assert(P.complete(s,1))
assert(not P.complete(s,1) and s.stock.bread==0 and s.stock.plank==0 and s.stock.coin==0)
assert(s.realm.fame==1 and s.chapterwork.stage==1 and s.chapterwork.dates[1]==s.day)
s.archives[2]=G.localstate(G.new(231,1,2,2))
s.stock.coin=1400;s.stock.log=454
local _,_,price,days,cap=R.freight(s,2,"log",99)
assert(cap==100)
s.chapterwork.stage=4
local _,_,cheap,dt=R.freight(s,2,"log",99)
assert(dt==days and cheap<price)
assert(R.send(s,2,"log",80) and R.send(s,2,"log",80))
assert(not R.send(s,2,"log",80))
s.realm.day=s.realm.day+days
assert(not R.freight(s,2,"log",200))
s.chapterwork.stage=5
assert(R.freight(s,2,"log",200))
G.story.offers(s);assert(s.purse==680)
local state=G.restore(G.pack(s))
assert(state.chapterwork.stage==5 and state.archives[2].chapterwork.stage==0)
print(total.." local chapters, 13 landmark permits and sites, grants, relay teams and treasury checked")

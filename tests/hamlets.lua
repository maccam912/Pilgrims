-- A compact fixture for interactions. tests/settle.lua sends a real workforce.
local G=require("sim.game")
local C,W,E,H,D=G.core,G.world,G.work,G.hamlets,G.data
local L=H.land
-- Report the same dawn and tile as the driver even after rounding
-- the saved journey fraction, including a last day under four tiles.
do
    local path={times={0}}
    local b={k=W.center}
    local s={map={roadsHome={[b.k]=path}}}
    path[1]=b.k
    for length=1,256 do
        path[length+1]=W.key(length%50,math.floor(length/50))
        path.cost=length;path.times[length+1]=length
        b.journey=0
        for travelled=0,length-1,4 do
            s.tick=0
            assert(H.days(s,b)==math.ceil((length-travelled)/4))
            local _,_,_,_,k,pos=H.track(s,b)
            assert(k==path[travelled+1] and math.abs(pos*length-travelled)<1e-7)
            s.tick=D.ticks-1
            local x,y,_,_,last=H.track(s,b,1)
            assert(last==path[math.min(length,travelled+4)+1] and W.key(x,y)==last)
            b.journey=tonumber(("%.12g"):format(b.journey+4/length))
        end
    end
end
local function new(kind,index)
    local s=G.new()
    local site=L.sites(s,W,kind)[1]
    local k=assert(L.site(s,site,W))
    assert(not E.available(s,"hamlet"))
    local b=select(3,E.place(s,"hamlet",k,true))
    assert(b.source==site and H.houses(s,b)==0 and not H.ready(s,b))
    local src=select(3,E.place(s,W.land.sites[kind].works,site,true))
    local order=H.offer(s,b,index)
    local id=order.needs[2].maker
    local k2=H.spot(s,b,id)
    local maker=select(3,E.place(s,id,k2,true))
    assert(H.maker(s,b,order.needs[2])==maker)
    for i,r in ipairs(D.building[id].recipes) do if r.out[order.needs[2].id] then maker.recipe=i end end
    for i,r in ipairs(D.building[src.type].recipes) do if r.out[order.needs[1].id] then src.recipe=i end end
    local home=select(3,E.place(s,"rowhouse",H.spot(s,b,"rowhouse"),true))
    C.house(s)
    for i=1,8 do
        if H.houses(s,b)>=4 then break end
        local pick=assert(H.invite(s,b,true))
        assert(pick.person.pinned==home.k)
    end
    assert(H.houses(s,b)>=4)
    s.tech.roads=true
    local spare=W.center-1
    W.index(s);E.assign(s)
    assert(H.ready(s,b) and s.map.roadsHome[k][1]==k)
    assert(H.sign(s,b,index));E.assign(s)
    assert(H.demand(s,site,order.needs[1].id)==order.needs[1].n)
    assert(spare and not H.demand(s,W.center,order.needs[1].id))
    return s,b,order,src,maker,spare
end
local function pack(s,b,q,src,maker)
    for i,spec in ipairs(q.needs) do
        local k=(i==1 and src or maker).k
        local start=s.stock[spec.id]
        assert(H.demand(s,k,spec.id)==spec.n)
        local n=spec.n+2
        local bundle={[spec.id]=n}
        C.give(s,bundle,"production")
        local wrong=H.collect(s,W.center,bundle)
        assert(wrong[spec.id]==n and not b.bundles[spec.id])
        local rest=H.collect(s,k,bundle)
        assert(rest[spec.id]==2 and b.bundles[spec.id]==spec.n)
        assert(s.stock[spec.id]==start+2)
    end
    assert(H.filled(b,q))
end
local function day(s)
    s.day=s.day+1
    H.day(s);E.assign(s)
end
local total=0
for _,kind in ipairs(W.land.types) do
    for index=1,2 do
        local s,b,q,src,maker,gap=new(kind,index)
        local value,cost=0,0
        for key,n in pairs(q.gift) do value=value+n*D.item[key].price end
        for _,t in ipairs(q.needs) do cost=cost+t.n*D.item[t.id].price end
        assert(value>cost and value<cost*1.54,q.title.." "..value.."/"..cost)
        local sign=s.stock.coin
        pack(s,b,q,src,maker)
        day(s);day(s)
        assert(b.journey and not H.sign(s,b,0) and not E.remove(s,b.k))
        local phase=b.journey
        -- Build around the hall mid-trip. Reprice the route, keep the
        -- cart moving, then finish delivery without opening a gap.
        local open=b.cartPath.cost
        for i=1,4 do assert(E.place(s,"cabin",W.center+W.directions[i],true)) end
        local crowded=b.cartPath.cost
        assert(crowded>open and b.journey==phase)
        assert(math.abs(crowded-select(2,W.path(s,b.k,W.center)))<1e-6)
        day(s)
        assert(math.abs(b.journey-phase-4/crowded)<1e-6 and s.stock.coin==sign)
        phase=b.journey
        s=G.restore(G.pack(s));b=s.map.build[b.k]
        assert(b.journey==phase and s.map.roadsHome[b.k].cost==crowded)
        for i=1,40 do day(s) end
        assert(not b.journey and b.sales[index]==1 and s.stock.coin==sign+q.gift.coin)
        assert(E.remove(s,gap) and s.map.roadsHome[b.k])
        assert(not H.demand(s,src.k,q.needs[1].id))
        assert(H.sign(s,b,3-index))
        assert(H.delay(s,b)>0)
        assert(H.sign(s,b,index))
        for j=2,12 do
            s.day=b.opens
            E.assign(s)
            pack(s,b,q,src,maker)
            for i=1,40 do day(s) end
            assert(H.count(b)==j)
            local a=H.extra(s,{cycle=1},q.bonus)
            local c=H.extra(s,{cycle=3},q.bonus)
            assert(a==(j>=12 and q.extra or 0) and c==(j>=3 and q.extra or 0))
            assert(H.figure(b)==(j>=12 and "hamlet3" or j>=3 and "hamlet2" or "hamlet"))
        end
        s.day=b.opens
        E.assign(s)
        pack(s,b,q,src,maker)
        local keep=s.stock[q.needs[1].id]
        assert(H.sign(s,b,0));E.assign(s)
        assert(s.stock[q.needs[1].id]==keep+q.needs[1].n)
        assert(not s.map.patrons[q.bonus] and not next(b.bundles))
        assert(E.remove(s,b.k))
        assert(not s.map.claimed[b.source] and W.allowed(s,"hamlet",b.k))
        total=total+1
    end
end
local s,b,q,src,maker=new("hotspring",2)
for _,id in ipairs(D.food) do s.stock[id]=0 end
E.assign(s)
assert(not H.demand(s,src.k,"roots") and not H.demand(s,maker.k,"bread"))
s.stock.roots=500;s.rules={roots={keep=498}}
s=G.restore(G.pack(s))
assert(not H.demand(s,src.k,"roots") and not H.demand(s,maker.k,"bread"))
E.assign(s)
assert(H.demand(s,src.k,"roots"))
local left=H.collect(s,src.k,{roots=5})
assert(left.roots==3 and s.stock.roots==498 and b.bundles.roots==2)
print(total.." patrons, 144 loads. Checked local output, enclosed halls, restarts, reserves, tiers and changes of patron.")

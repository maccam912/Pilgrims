-- Found Larchwake, follow a migrant who carries a load, then reload both
-- encodings mid-delivery. Their place of origin must not turn into a tile.
local G,P=require("sim.game"),require("tests.play")
local s=G.new(tonumber(arg[1]) or 7346,tonumber(arg[2]) or 1)
local function reload()
    local f=os.tmpname()
    require("tests.export")(s,f)
    s=require("tests.import")(f)
    os.remove(f)
end
local function step()
    if s.event then assert(G.story.choose(s,0)) end
    assert(G.step(s))
end
local function finish(p,site,prior)
    assert(p.loadsite==site and p.drop)
    for tick=1,144 do
        if not p.drop then break end
        step()
    end
    assert(not p.drop and not p.load and not p.loadsite and s.map.build[site].delivered>prior)
end
local player=require("tests.steward").player({max=115,cadence=3,extra=require("tests.crafts").manage})
P.run(s,12*96,player)
-- Depart during an ordinary shift. Couriers must finish their deliveries at
-- home, and a workshop keeps the work of anyone who joins the party.
local courier,batches
for tick=1,144 do
    batches={}
    for _,p in ipairs(G.realm.volunteers(s,1)) do
        assert(not p.load and not p.drop)
        local b=s.map.build[p.job]
        if b and b.batch and b.batch>0 then batches[b.k]=b.batch end
    end
    if next(batches) then
        for _,p in ipairs(s.people) do
            if p.drop and p.load and next(p.load) and s.map.build[p.loadsite] then courier=p;break end
        end
    end
    if courier then break end
    step()
end
assert(courier)
local siteKey=courier.loadsite
local prior=s.map.build[siteKey].delivered
local cost=G.realm.fare(s,2,1)
for _,key in ipairs(G.data.stock_order) do
    if cost[key] and s.stock[key]<cost[key] then
        assert(G.story.trade(s,key,math.ceil(cost[key]-s.stock[key]),true))
    end
end
local town=s.name
local cargo=s.map.cargo
assert(G.realm.found(s,2,1))
assert(not next(s.map.cargo))
reload()
assert(G.realm.visit(s,1))
local staying=assert(G.core.getperson(s,courier.id))
assert(staying.drop==courier.drop and staying.lineage==courier.lineage)
for id,n in pairs(cargo) do assert((s.map.cargo[id] or 0)==n) end
for k,batch in pairs(batches) do assert(math.abs(s.map.build[k].batch-batch)<1e-9) end
finish(staying,siteKey,prior)
if s.event then assert(G.story.choose(s,0)) end
print(staying.name,"finished the home delivery after the founders left")
assert(G.realm.visit(s,2) and s.tick_count==0)
local function run(old)
    for _=1,12*72 do
        step()
        for _,p in ipairs(s.people) do
            if p.arrival and p.drop and p.load and next(p.load) then
                local key=p.loadsite
                local site=s.map.build[key]
                local id=p.id
                assert(p.from==town and site)
                local amount=site.delivered
                if old then p.from=key;p.loadsite=nil end
                reload()
                local q=G.core.getperson(s,id)
                assert(q.from==town)
                finish(q,key,amount)
                assert(q.from==town)
                print(q.name,town,s.name,site.type,old and "old save" or "current save")
                return
            end
        end
    end
    error("Nobody hauled a load")
end
run(false)
run(true)

-- Found Larchwake, follow a migrant who carries a load, then reload both
-- encodings mid-delivery. Their place of origin must not turn into a tile.
local G,P=require("sim.game"),require("tests.play")
local s=G.new(7346)
local player=require("tests.steward").player({max=115,cadence=3,extra=require("tests.crafts").manage})
P.run(s,12*96,player)
local cost=G.realm.fare(s,2,1)
for _,key in ipairs(G.data.stock_order) do
    if cost[key] and s.stock[key]<cost[key] then
        assert(G.story.trade(s,key,math.ceil(cost[key]-s.stock[key]),true))
    end
end
local town=s.name
assert(G.realm.found(s,2,1))
local function run(old)
    for _=1,12*72 do
        if s.event then assert(G.story.choose(s,0)) end
        assert(G.step(s))
        for _,p in ipairs(s.people) do
            if p.arrival and p.drop and p.load and next(p.load) then
                local key=p.loadsite
                local site=s.map.build[key]
                local id=p.id
                assert(p.from==town and site)
                local amount=site.delivered
                if old then p.from=key;p.loadsite=nil end
                local f=os.tmpname()
                require("tests.export")(s,f)
                s=require("tests.import")(f)
                os.remove(f)
                local q=G.core.getperson(s,id)
                assert(q.from==town and q.loadsite==key)
                for j=1,144 do
                    if not q.drop then break end
                    if s.event then assert(G.story.choose(s,0)) end
                    assert(G.step(s))
                end
                assert(q.from==town and not q.drop and not q.loadsite and s.map.build[key].delivered>amount)
                print(q.name,town,s.name,site.type,old and "old save" or "current save")
                return
            end
        end
    end
    error("Nobody hauled a load")
end
run(false)
run(true)

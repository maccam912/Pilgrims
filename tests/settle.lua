-- Develop an existing town using only player actions. Supply a late-game
-- export with Heavy haulage and enough building stock for the chosen branch.
local G=require("sim.game")
local H,C,E,P,W,S=G.hamlets,G.core,G.work,G.paths,G.world,G.story
local L=H.land
local s=require("tests.import")(assert(arg[1],"Supply a campaign from tests/progress.lua"))
local kind=arg[2] or "claybank"
local patron=tonumber(arg[3]) or 1
local years=tonumber(arg[4]) or 16
local output=arg[5]
local site,spot
for _,k in ipairs(L.sites(s,W,kind)) do
    local at=L.site(s,k,W)
    if at and not s.map.build[k] then site,spot=k,at;break end
end
assert(site,"No free site")
local function build(id,k)
    local ok,why,b=E.place(s,id,k)
    if not ok then error(id.." "..why) end
    return b
end
local b=build("hamlet",spot)
local q,source=H.offer(s,b,patron)
local mine=build(source.works,site)
local needs=q.needs[2]
local workshop=build(needs.maker,H.spot(s,b,needs.maker))
local home=build("rowhouse",H.spot(s,b,"rowhouse"))
local path=assert(P.plan(s,W.center,spot))
assert(P.lay(s,path))
local first=s.day
print(s.name,H.name(s,b),q.title,#path.steps.." steps",path.clear.." clearances",path.stairs.." passes")
local function export(suffix,camera)
    if output then
        local k=camera or b.k
        local x,y=W.xy(k)
        s.previewCamera={x=(x-y)*72,y=(x+y)*36-38,z=1.36}
        require("tests.export")(s,output..suffix..".json")
        s.previewCamera=nil
    end
end
local function match(work,key)
    if work.done then
        local i=0
        while not E.recipe(s,work).out[key] do
            assert(E.cycle(s,work))
            i=i+1;assert(i<5)
        end
    end
end
local previous,settled,cart,paid,record
local waits={}
for i=1,years*96 do
    if b.done and not b.patron then
        export("-built")
        assert(H.sign(s,b,patron))
    end
    if home.done and not settled then
        while H.houses(s,b)<4 do assert(H.invite(s,b,true)) end
        settled=true
    end
    match(mine,q.needs[1].id)
    if arg[6]=="boil" and mine.done and mine.type=="saltpan" and mine.recipe==1 then assert(E.cycle(s,mine)) end
    match(workshop,needs.id)
    if s.reassign then E.assign(s) end
    if b.patron and not b.journey and H.delay(s,b)==0 then
        for j,site in ipairs({mine,workshop}) do
            local t=q.needs[j]
            if (b.bundles[t.id] or 0)<t.n then
                local key=t.id.."  "..(site.wait or (site.staff==0 and "No crews" or "Working"))
                waits[key]=(waits[key] or 0)+1
            end
        end
    end
    if b.journey and b.journey>.23 and not cart then
        local road=s.map.roadsHome[b.k]
        export("-cart",road[1+math.floor(b.journey*(#road-1))])
        cart=true
    end
    if (b.journey or 0)==0 and H.count(b)>0 and not paid then
        export("-paid")
        paid=true
    end
    local n=H.count(b)
    if n==12 and not record then export("-master");record=true end
    local label=(b.done and b.journey and "En route" or H.status(s,b)):gsub("%d+ day[s]?","days")
    if label~=previous or i%96==0 then
        print(string.format("%4d  %3d people  %2d settled  %2d trades  %14s  %s",i,#s.people,H.houses(s,b),n,C.items(b.bundles),label))
        previous=label
    end
    require("tests.play").run(s,1,function(_,choice) if choice then return 0 end end)
    assert(not s.over,s.over)
end
for k,n in pairs(waits) do print("Pending",k,n) end
print("Final",s.day-first.." days",H.count(b),mine.delivered,workshop.delivered,math.floor(s.stock.coin).." silver")
assert(paid and cart)
if years>=16 then assert(record) end

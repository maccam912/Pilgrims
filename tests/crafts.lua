local G=require("sim.game")
local D,C,W,E,S=G.data,G.core,G.world,G.work,G.story
local P=require("tests.play")
local K={}
local function in_town(s,id)
    for _,b in ipairs(s.buildings) do if b.type==id then return b end end
end
local function depot(s,k)
    if W.service(s,k,"shed",3) then return end
    for _,b in ipairs(s.buildings) do
        if D.building[b.type].store and W.within(k,b.k,3) then return end
    end
    if not E.available(s,"shed") then return end
    local best,rank=nil,-1e9
    W.near(s,k,3,function(t)
        if W.allowed(s,"shed",t.k) then
            local score=-W.distance(k,t.k)-W.distance(W.center,t.k)*.032-(t.kind and 1 or 0)
            if score>rank then rank=score;best=t.k end
        end
    end)
    if best then E.place(s,"shed",best) end
end
function K.manage(s,a)
    if s.day%6~=0 or s.winters<1 then return end
    a.first=a.first or {}
    for i=4,6 do
        for _,key in ipairs(D.branches[i].ids) do
            if not s.tech[key] and C.learn(s,key) then
                a.first[key]=s.day+D.tech[key].days
            end
        end
    end
    local sites=0
    local c={}
    for _,b in ipairs(s.buildings) do
        c[b.type]=(c[b.type] or 0)+1
        if not b.done then sites=sites+1 end
        if b.done and D.building[b.type].site then depot(s,b.k) end
    end
    local function build(id,max_count)
        if sites>=4 or (c[id] or 0)>=(max_count or 1) then return end
        local b=P.place(s,id)
        if b then
            c[id]=(c[id] or 0)+1;sites=sites+1
            if id=="papermill" then E.cycle(s,b) end
        end
    end
    for _,k in ipairs({"claypit","brickworks","pottery","saltpan","cooper","preserve","rowhouse","copperpit","steelworks",
                       "sailmaker","inkshop","papermill","cartwright","station","binder","surveyor","gearworks",
                       "crystalpit","glassworks","lanternwright","lamp","boatyard","port","garden","apothecary","college",
                       "optic","wintergarden","clockmaker","clocktower"}) do build(k) end
    if W.count(s,"mine")>0 and s.stock.ore<16 and #s.people>=32 then build("mine",2) end
    if W.count(s,"kiln")>0 and s.stock.coal<16 and #s.people>=32 then build("kiln",2) end
    if s.winters>3 and s.stock.flax<30 and (c.field or 0)<9 then
        local b=P.place(s,"field");if b then E.cycle(s,b);E.cycle(s,b) end
    end
    for _,b in ipairs(s.buildings) do
        if b.done then
            if b.type=="preserve" and b.recipe==1 and s.stock.pickles>25 then E.cycle(s,b) end
            if b.type=="preserve" and b.recipe==2 and s.stock.salted>30 and s.stock.pickles<20 then E.cycle(s,b) end
            if b.type=="saltpan" and (b.recipe==1 and C.season(s)==4 or b.recipe==2 and C.season(s)==2) then E.cycle(s,b) end
            if D.building[b.type].craft and b.want>0 and #s.people>40 then
                local last=b.type=="steelworks" or b.type=="glassworks" or b.type=="copperpit" or b.type=="claypit"
                local urgent=not b.wait and b.cycle<12 or last
                if not not urgent~=b.priority then b.priority=not not urgent;s.reassign=true end
            end
        end
    end
end
return K

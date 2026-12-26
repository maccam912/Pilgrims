-- A production-focused test player. No free stock, buildings, people or time.
-- Keep the policy explicit so changing the AI cannot silently improve the game.
local G=require("sim.game")
local P=require("tests.play")
local D,C,W,E,S=G.data,G.core,G.world,G.work,G.story
local ceil,floor,min,max=math.ceil,math.floor,math.min,math.max
local A={}
local function tally(s)
    local c={sites=0}
    for _,b in ipairs(s.buildings) do
        c[b.type]=(c[b.type] or 0)+1
        if not b.done then c.sites=c.sites+1 end
    end
    c.beds=0
    for _,id in ipairs(D.homes) do c.beds=c.beds+(c[id] or 0)*D.building[id].beds end
    return c
end
local function listed(s,kind)
    for _,o in ipairs(s.orders) do if o.kind==kind then return true end end
end
local function requests(s)
    for i,r in ipairs(s.offers) do
        local floor_stock=({log=22,ore=6,tools=12,plank=15,firewood=110,stone=24,coal=19,coat=7,grain=16})[r.id] or 2
        local food=D.item[r.id].rot
        if not r.done and C.spare(s,r.id)>=r.n+floor_stock and (not food or C.days(s)>20) then S.fulfill(s,i) end
    end
end
local function deficit(s,id,limit,count)
    if s.stock[id]>=limit or #s.orders>9 then return end
    local kind=id=="log" and "tree" or id
    if not listed(s,kind) then P.mark(s,kind,count) end
end
local research={"stonework","milling","trails","smelting","herding","spinning","horticulture","stoves","roads",
    "guilds","medicine","midwives","icehouse","feasts","rotation","looms","tempering","beacons"}
local function commands(s,cap)
    local n=#s.people
    local c=tally(s)
    local temp=s.stock
    local room=c.beds-n
    local m=C.summary(s)
    local days=C.days(s)
    if days<6 and temp.coin>=10 then
        for _,id in ipairs({"fish","roots","bread","meat"}) do
            local cost,_,left=S.market(s,id)
            local amt=min(floor(temp.coin/cost),left)
            if amt>=1 and C.days(s)<9 then S.trade(s,id,amt,true) end
        end
    end
    if s.day%6==0 then
        requests(s)
        for _,key in ipairs(research) do if not s.tech[key] then C.learn(s,key) end end
        deficit(s,"stone",s.victory and 40 or 108,5)
        deficit(s,"log",s.day<96 and 46 or 65,6)
        if s.region==4 and not s.map.far then
            if temp.ore<4 and temp.coin>50 then S.trade(s,"ore",4,true) end
        else deficit(s,"ore",9,3) end
    end
    local function want(id,num,recipe,edge)
        if (c[id] or 0)>=(num or 1) or c.sites>=(s.day==0 and 6 or 4) then return end
        local b=P.place(s,id,edge)
        if b then
            c[id]=(c[id] or 0)+1;c.sites=c.sites+1
            if recipe then for i=2,recipe do E.cycle(s,b) end end
        end
    end
    if room<0 then want("cabin",2) end
    want("fish");want("cutter");want("forester");want("hunt")
    want("quarry")
    want("smith")
    want("tailor")
    want("sawyer")
    if n<cap and room<min(6,cap-n) and c.sawyer and s.day>=9 then
        if temp.stone>25 and temp.plank>=7 and s.tech.stonework then want("house",(c.house or 0)+1)
        else want("cabin",(c.cabin or 0)+1) end
    end
    if c.sawyer then
        want("barn",max(1,ceil((n-8)/21)))
        want("market")
        want("field")
        want("smoke")
        if s.region==4 then want("bridge") end
        want("mine")
        want("trade")
        want("bridge")
        if W.count(s,"bridge")>0 then want("shed",2,nil,true) end
        want("camp")
    end
    want("fish",ceil(n/21));want("hunt",ceil(n/24))
    want("field",max(1,ceil(n/14)),(c.field or 0)%2+1)
    if n>=17 then
        want("fold");want("weave");want("mill");want("bakery")
        want("school");want("healer");want("kiln")
    end
    if n>=24 then
        want("forester",ceil(n/32))
        want("well",ceil(n/27))
        want("hives");want("brewery",1,2);want("tavern");want("chapel")
        want("orchard");want("clinic");want("bath")
        want("fish",ceil(n/15));want("hunt",ceil(n/19))
    end
    if n>=31 then
        want("cutter",ceil(n/25));want("beacon")
        want("watch");want("market",ceil(n/38))
    end
    if W.count(s,"camp")>0 and not s.trip and days>11 and m.adults>12 then
        for _,i in ipairs({1,3,2,5,6,4}) do
            if not s.boons[S.routes[i].boon] and S.travel(s,i) then break end
        end
    end
    local winter=C.season(s)==4
    local quotas={fish=3,hunt=2,forester=2,cutter=2,quarry=temp.stone<40 and 2 or 1,field=2}
    for _,b in ipairs(s.buildings) do
        local id=b.type
        if b.done and D.building[id].jobs>0 then
            local q=quotas[id] or 1
            if id=="school" and C.techs(s)==#research then q=0 end
            if q~=b.want then E.staff(s,b,q-b.want) end
            local star=(id=="hunt" or id=="fish") and days<21
                or id=="cutter" and temp.firewood<n*4 or id=="forester" and temp.log<12
                or id=="smith" and temp.tools<6 or id=="sawyer" and temp.plank<8 and days>10
                or id=="field" and s.day%96>40 and s.day%96<72 and days>10
            if not not star~=b.priority then b.priority=not not star; s.reassign=true end
        end
    end
end
function A.player(options)
    local opts=options or {}
    local cap=opts.max or 76
    local cadence=opts.cadence or 3
    local actions={review=0,events=0,stamps={},good=0}
    local function actor(s,event)
        if event then
            actions.events=actions.events+1
            local e=s.event
            if e.almanac then
                local mode=os.getenv("PILGRIMS_WEATHER")
                if mode=="protect" then return G.almanac.can(s,1) and 1 or 0 end
                if mode=="accept" then return 2 end
                if mode=="adaptive" then
                    local v=G.almanac.turns.byid[s.almanac.front.id]
                    if (s.totals[v.good] or 0)>2*v.amount and C.days(s)>28 then return 2 end
                    if G.almanac.can(s,1) and s.stock.tools>7 and s.stock.log>35 then return 1 end
                    return 2
                end
                return 0
            end
            if e.choices[1].guests then
                for i=1,2 do
                    local r=e.choices[i]
                    if #s.people+r.guests<=cap and C.days(s)>8 and S.permitted(s,r) then return i end
                end
                return 3
            end
            local best,key=-1e9,0
            for i,r in ipairs(e.choices) do
                if S.permitted(s,r) then
                    local value=r.ideas*4+r.cheer
                    for k,v in pairs(r.reward) do value=value+D.item[k].price*v end
                    for k,v in pairs(r.cost) do value=value-D.item[k].price*v end
                    if value>best then key=i;best=value end
                end
            end
            return key
        end
        if s.day%cadence==0 then
            actions.review=actions.review+1
            commands(s,cap)
            if opts.extra then opts.extra(s,actions) end
        end
        actions.stamps[s.chapter]=actions.stamps[s.chapter] or s.day
        if s.fed>.999 and s.warm>.999 then actions.good=actions.good+1 end
    end
    return actor,actions
end
return A

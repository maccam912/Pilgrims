-- New contracts are voluntary. Only output from the named site and its own
-- neighbours can fill a cart, and only the cart's arrival pays for that load.
local D=require("sim.data")
local W=require("sim.world")
local C=require("sim.core")
local Homes=require("sim.households")
local L=require("sim.outlands")
local patrons=require("sim.patrons")
local H={land=L,patrons=patrons,households=4,renewal=D.year_length,minimum=12}
local min,max,floor,ceil=math.min,math.max,math.floor,math.ceil
local function kind(s,b) return s.map.tiles[b.source].site end
function H.name(s,b) return L.name(s,b.source,W) end
function H.offer(s,b,i)
    local id=kind(s,b)
    return patrons[id][i or b.patron or 1],W.land.sites[id]
end
function H.maker(s,b,need)
    if not need.maker then return s.map.build[b.source] end
    local first
    for _,site in ipairs(s.buildings) do
        if s.map.outlying[site.k]==b and site.type==need.maker then
            local r=D.building[site.type].recipes[site.recipe]
            if site.done and r.out[need.id] then return site end
            first=first or site
        end
    end
    return first
end
function H.spot(s,b,id)
    if D.building[id].site then return b.source end
    local best,score
    local far=s.map.tiles[b.k].far
    W.near(s,b.k,L.radius,function(t,d)
        if t.far==far and W.allowed(s,id,t.k) then
            local rank=d+(t.kind and 4 or 0)+(s.roads[t.k] and 16 or 0)+(t.bank and 3 or 0)
            if not score or score>rank then best,score=t.k,rank end
        end
    end)
    return best
end
function H.start(b,site)
    b.source=site
    b.sales={0,0}
    b.bundles={}
end
function H.count(b,i)
    return b.sales[i or b.patron or 1]
end
function H.level(n)
    return n>=12 and 2 or n>=3 and 1 or 0
end
function H.figure(b)
    local n=H.level(b.sales[1]+b.sales[2])
    return n==2 and "hamlet3" or n==1 and "hamlet2" or "hamlet"
end
function H.houses(s,b,list)
    local residents,rooms=0,0
    for _,id in ipairs(D.homes) do
        for _,h in ipairs(s.map.bytype[id] or {}) do
            if s.map.outlying[h.k]==b then
                rooms=rooms+D.building[id].beds
                residents=residents+(h.residents or 0)
                if list then list[#list+1]=h end
            end
        end
    end
    return residents,rooms
end
-- Use the ordinary home-moving code to keep a parent and dependants
-- together. Never move anyone whose address the player has pinned.
function H.invite(s,b,apply)
    local houses={}
    local settled,capacity=H.houses(s,b,houses)
    if settled==capacity then return nil,"Build more homes" end
    local best,rank
    for _,p in ipairs(s.people) do
        if C.adult(s,p) and not s.map.outlying[p.home] and not p.away and not p.pinned then
            local group=Homes.group(s,p)
            local willing=true
            for _,q in ipairs(group) do if q.pinned or q.away then willing=false end end
            if willing then
                local score=(p.job and s.map.outlying[p.job]==b and 100 or 0)+(p.home==0 and 50 or 0)+#group*2
                if not rank or score>rank then
                    for _,h in ipairs(houses) do
                        if D.building[h.type].beds-(h.residents or 0)>=#group then
                            best={person=p,home=h.k,size=#group};rank=score;break
                        end
                    end
                end
            end
        end
    end
    if not best then return nil,"No household fits" end
    if apply then
        local ok,why=Homes.move(s,best.person,best.home)
        if not ok then return nil,why end
        C.log(s,best.person.name.." settled in "..H.name(s,b)..".","house",best.home)
        s.reassign=true
    end
    return best,best.person.name.."  ·  "..C.units(best.size,"settler")
end
function H.ready(s,b)
    if not b.done then return false,"Building hall" end
    if not s.map.roadsHome[b.k] then return false,"Route to town blocked" end
    if b.journey then return true end
    local n=H.houses(s,b)
    if n<H.households then return false,"Needs "..C.units(H.households-n,"resident") end
    local works=s.map.build[b.source]
    if not works or not works.done then
        local _,site=H.offer(s,b)
        return false,"Build "..D.building[site.works].name:lower()
    end
    return true
end
function H.filled(b,order)
    for _,t in ipairs(order.needs) do if (b.bundles[t.id] or 0)<t.n then return false end end
    return true
end
function H.delay(s,b) return max(0,(b.opens or 0)-s.day) end
-- Four open tiles per day. The route has cumulative travel costs at each
-- corner, so a diagonal, a climb and a busy lane each take the right time.
local tolerance=1e-7
local function corner(path,cost)
    local i=1
    while i<#path and path.times[i+1]<=cost+tolerance do i=i+1 end
    return i
end
function H.days(s,b)
    local path=s.map.roadsHome[b.k]
    if path then return ceil((1-(b.journey or 0))*path.cost/4-tolerance) end
end
function H.track(s,b,part)
    local path=s.map.roadsHome[b.k]
    if not b.journey or not path then return end
    local cost=min(path.cost,b.journey*path.cost+4*(s.tick+(part or 0))/D.ticks)
    local at=corner(path,cost)
    if math.abs(cost-path.times[at])<=tolerance then cost=path.times[at] end
    local i=min(at,#path-1)
    local x,y=W.xy(path[i])
    local xx,yy=W.xy(path[i+1])
    local dx,dy=xx-x,yy-y
    local f=max(0,(cost-path.times[i])/(path.times[i+1]-path.times[i]))
    return x+dx*f,y+dy*f,dx,dy,path[at],cost/path.cost
end
function H.status(s,b)
    local ok,reason=H.ready(s,b)
    if not ok then return reason,false end
    if b.journey then return C.units(H.days(s,b),"day").." to town",true end
    if not b.patron then return "Choose a patron",false end
    if H.delay(s,b)>0 then return "Next order in "..C.units(H.delay(s,b),"day"),true end
    if H.filled(b,H.offer(s,b)) then return "Ready to leave",true end
    return "Packing the cart",true
end
function H.release(s,b)
    C.give(s,b.bundles,"refund")
    b.bundles={}
    b.patron=nil
    s.reassign=true
end
function H.sign(s,b,n)
    if not b or b.type~="hamlet" or not b.done then return false,"Finish the hall first" end
    if b.journey then return false,"A cart is already on the road" end
    if n~=0 and n~=1 and n~=2 then return false,"Choose a patron" end
    if n==b.patron then return false,"Already serving this patron" end
    H.release(s,b)
    if n==0 then return true,"Order stopped. Goods returned." end
    b.patron=n
    local q=H.offer(s,b)
    C.log(s,H.name(s,b).." now trades with "..q.title:gsub("^The ","the ")..".","hamlet",b.k)
    return true,"Taking orders from "..q.title
end
-- Each job remains part of normal work assignment. A signed patron creates
-- extra demand only at the exact pair of suppliers, never across the town.
function H.refresh(s,resume)
    local m=s.map
    if #m.hamlets==0 then s.patronFood=nil;return end
    m.patrons={};m.ordersDue={}
    -- A delivery can cross the food threshold in the middle of a shift.
    -- Orders open at assignment, and collection still checks live stocks.
    if not resume or s.patronFood==nil then s.patronFood=C.days(s)>=H.minimum end
    local safe=s.patronFood
    for _,b in ipairs(m.hamlets) do
        if b.patron and H.ready(s,b) then
            local q=H.offer(s,b)
            local level=H.level(H.count(b))
            local tier=m.patrons[q.bonus]
            if level>0 and (not tier or tier.level<level) and H.houses(s,b)>=H.households then
                m.patrons[q.bonus]={level=level,offer=q,interval=level==1 and 4 or 2,from=b}
            end
            if not b.journey and H.delay(s,b)==0 then
                for _,need in ipairs(q.needs) do
                    local id=need.id
                    if (b.bundles[id] or 0)<need.n and (safe or not D.item[id].rot) then
                        if not need.maker then
                            m.ordersDue[b.source]={b=b,need=need}
                        else
                            for _,site in ipairs(m.bytype[need.maker] or {}) do
                                if m.outlying[site.k]==b then m.ordersDue[site.k]={b=b,need=need} end
                            end
                        end
                    end
                end
            end
        end
    end
end
function H.demand(s,k,id)
    local d=s.map.ordersDue and s.map.ordersDue[k]
    if d and d.need.id==id then
        local left=d.need.n-(d.b.bundles[id] or 0)
        if left>0 then return left,d.b end
    end
end
function H.extra(s,b,id)
    local t=s.map.patrons and s.map.patrons[id]
    if t and (b.cycle+1)%t.interval==0 then return t.offer.extra end
    return 0
end
function H.collect(s,from,load)
    local outstanding=s.map.ordersDue[from]
    if not outstanding then return load end
    local id=outstanding.need.id
    local left,b=H.demand(s,from,id)
    if not left or not load[id] then return load end
    local free=C.spare(s,id)
    if D.item[id].rot then free=min(free,C.food(s)-H.minimum*C.consumption(s)) end
    local n=floor(min(left,load[id],free))
    if n<=0 then return load end
    C.adjust(s,id,-n,"patron")
    b.bundles[id]=(b.bundles[id] or 0)+n
    local rest={}
    for key,amount in pairs(load) do
        if key==id then amount=amount-n end
        if amount>0 then rest[key]=amount end
    end
    s.reassign=true
    return rest
end
function H.day(s)
    for _,b in ipairs(s.map.hamlets) do
        if b.patron then
            local q=H.offer(s,b)
            if b.journey then
                -- A broken link holds the consignment. A detour preserves the
                -- fraction already travelled, even across a save or a visit.
                local path=L.route(s,W,b)
                if path then
                    local start=b.journey*path.cost
                    for i=corner(path,start)+1,corner(path,start+4) do
                        W.tread(s,path[i-1],path[i])
                    end
                    b.journey=(start+4)/path.cost
                    if b.journey>=1-tolerance then
                        b.sales[b.patron]=H.count(b)+1
                        b.journey=nil;b.cartPath=nil;b.bundles={}
                        C.give(s,q.gift,"patron")
                        C.fx(s,W.center,"cart",1)
                        s.reassign=true
                        local n=H.count(b)
                        local note=H.name(s,b).." delivered order "..n.." for "..q.title:gsub("^The ","the ").."."
                        if n==1 or n==3 or n==12 then
                            local message=n==1 and note or (q.lesson.."  ·  "..(n==3 and "Learned" or "Mastered"))
                            if n~=1 then note=note.." "..message end
                            C.announce(s,message,"hamlet")
                            C.log(s,note,"hamlet",b.k)
                        end
                    end
                end
            elseif H.delay(s,b)==0 then
                s.reassign=true
                L.route(s,W,b)
                if H.filled(b,q) and H.ready(s,b) then
                    b.cartPath=s.map.roadsHome[b.k]
                    b.journey=0
                    b.opens=s.day+H.renewal
                    C.fx(s,b.k,"cart",1)
                end
            end
        end
    end
end
return H

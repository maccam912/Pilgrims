-- Test-player strategy for growing beyond the initial industrial charter.
-- The same construction, grant, policy and staffing actions are available in the UI.
local G,A,K,P=require("sim.game"),require("tests.steward"),require("tests.crafts"),require("tests.play")
local V=require("sim.wards")
local C,D,E,W,R,S,J,O=G.core,G.data,G.work,G.world,G.realm,G.story,G.projects,G.orders
local min,max,ceil,floor=math.min,math.max,math.ceil,math.floor
local T={}
local function count(s,id)
    local n=0
    for _,b in ipairs(s.buildings) do if b.type==id then n=n+1 end end
    return n
end
local function choose(s,id,weight,radius)
    if not E.available(s,id) then return end
    local best,score=nil,-1e9
    local R=radius or 16
    for y=-R,R do for x=-R,R do
        local k=W.key(x,y)
        if W.allowed(s,id,k) then
            local v=weight(k,s.map.tiles[k])
            if v then
                v=v-.15*W.distance(W.center,k)-(s.roads[k] and .35 or 0)
                if v>score then best=k;score=v end
            end
        end
    end end
    if best then
        local ok,_,b=E.place(s,id,best)
        if ok then return b end
    end
end
local function district(s,id)
    return choose(s,id,function(k,t)
        if W.survey(s,k,id)<1 then return end
        local score=0
        local near=V.spec(id).near
        for _,b in ipairs(s.buildings) do
            if near[b.type] and W.within(b.k,k,7) then score=score+1 end
        end
        if id=="woodward" then W.near(s,k,7,function(q) if q.kind=="tree" then score=score+.28 end end) end
        return score
    end,14)
end
local function support(s,id,filter,radius)
    return choose(s,id,function(k,t)
        local n=0
        for _,b in ipairs(s.buildings) do
            if filter(b) and W.within(k,b.k,radius) and not W.service(s,b.k,id,radius) then n=n+1 end
        end
        return n>0 and 4*n or nil
    end,23)
end
local function expand(s,r)
    local kind,id,n=r.kind,r.key,r.need
    if kind=="build" or kind=="hall" then
        if count(s,id)>=(kind=="hall" and 1 or n) then return end
        if kind=="hall" then return district(s,id) end
        return P.place(s,id)
    elseif kind=="roads" then
        if P.paths=="natural" then return end
        if P.paths=="survey" then
            local book=require("sim.pathbook").report(s)
            local first=book.routes[1]
            if book.need and first then
                local ok,note=G.paths.lay(s,first.plan)
                assert(ok,note)
                print(s.name,"survey",first.name,book.laid,book.queued,book.goal,note)
            end
            return
        end
        W.near(s,W.center,25,function(t)
            if n>r.n and not s.roads[t.k] and (t.x%5==0 or t.y%5==0) and E.road(s,t.k,true) then n=n-1 end
        end)
    elseif kind=="outpost" then
        return choose(s,"shed",function(k)
            if W.distance(k,W.center)>=16 and not W.service(s,k,"shed",6) then return 8 end
        end,21)
    elseif kind=="far" then return P.place(s,"barn",true)
    elseif kind=="watered" then
        return support(s,"well",function(b) return b.type=="field" or b.type=="orchard" end,5) or P.place(s,"field")
    elseif kind=="lit" then
        return support(s,"lamp",function(b) return D.building[b.type].jobs>0 end,7)
    elseif kind=="watch" then return support(s,"watch",function() return true end,8)
    elseif kind=="pollinated" then
        return support(s,"hives",function(b) return b.type=="orchard" end,4) or P.place(s,"orchard")
    elseif kind=="trees" then
        if count(s,"woodward")<8 then
            return district(s,"woodward") or (count(s,"hunt")<18 and P.place(s,"hunt"))
        end
    elseif kind=="insulated" then return P.place(s,"rowhouse")
    elseif kind=="fisheries" then
        return choose(s,"fish",function(k) return W.survey(s,k,"fish")>=1 and 10 or nil end,37)
    elseif kind=="districts3" and #s.map.halls<n then
        for _,key in ipairs(V.keys) do
            if count(s,key)==0 and district(s,key) then return true end
        end
    elseif kind=="foodDays" and C.foodcap(s)<C.consumption(s)*n*1.2 then return P.place(s,"barn")
    elseif kind=="sites" and count(s,"copperpit")<3 then return P.place(s,"copperpit")
    elseif kind=="mastersCare" and count(s,"school")<4 then return P.place(s,"school")
    elseif kind=="mastersFood" and count(s,"mill")<4 then return P.place(s,"mill")
    elseif kind=="mastersCraft" and count(s,"pottery")<4 then return P.place(s,"pottery")
    end
end
local function stores(s,a)
    local n=s.chapterwork.stage
    if s.winters<4 or #s.people<48 then return end
    local t=J.chapter(s)
    local rules={smoked=76,bread=88,fish=26,apple=36,roots=35,honey=21,meat=30}
    if t then for k,amt in pairs(t.goods) do rules[k]=max(rules[k] or 0,amt) end end
    if s.province==9 or s.province==4 or s.province==13 then rules.fish=120 end
    if n==3 and W.count(s,D.monuments[s.province])==0 then
        for k,amt in pairs(D.building[D.monuments[s.province]].cost) do rules[k]=max(rules[k] or 0,amt) end
    end
    local desired={}
    for k,amt in pairs(rules) do desired[k]={mode=1,keep=amt,line=0,volume=1} end
    if n>0 then
        for k,amt in pairs({chart=72,tools=108,coat=102,clock=42}) do
            local keep=rules[k] or 0
            desired[k]={mode=3,keep=keep,line=max(keep,amt),volume=2}
        end
    end
    for _,k in ipairs(O.active(s)) do
        if not desired[k] then assert(O.set(s,k,{mode=1,keep=0,line=0,volume=1})) end
    end
    for k,r in pairs(desired) do assert(O.set(s,k,r)) end
end
local function errands(s,a)
    local n=s.chapterwork.stage
    if n>=6 then return end
    local list=J.conditions(s)
    local sites=0
    for _,b in ipairs(s.buildings) do if not b.done then sites=sites+1 end end
    local function build(r)
        if not r.ok and sites<3 and expand(s,r) then sites=sites+1 end
    end
    for _,r in ipairs(list) do
        build(r)
        local trade=r.kind:match("^masters(.+)")
        if trade and not r.ok and s.stock.coin>700 and s.ideas>36 then
            local candidates=G.training.roster(s,trade,1)
            for i=1,min(#candidates,r.need-r.n) do
                if not G.training.enrol(s,candidates[i].p,trade) then break end
            end
        end
    end
    if n>0 and n<5 and sites<2 then
        for _,r in ipairs(J.conditions(s,n+2)) do
            if r.kind=="hall" or r.kind=="build" then build(r) end
        end
    end
    for _,b in ipairs(s.map.halls) do
        if b.done and b.cycle>=9 then V.upgrade(s,b,C,W,true) end
    end
    local st=s.stock
    local pos=s.province
    if s.winters>=4 then
        if pos==7 and (s.totals.flax or 0)<100 and count(s,"field")<14 then
            local b=P.place(s,"field")
            if b then E.cycle(s,b);E.cycle(s,b) end
        end
        if (pos==5 or pos==10 or pos==12 or pos==13) and st.honey<77 and count(s,"hives")<6 then P.place(s,"hives") end
        if (pos==4 or pos==9 or pos==13 or pos==12) and count(s,"preserve")<2 then P.place(s,"preserve") end
        if pos==13 and count(s,"cutter")<6 then P.place(s,"cutter") end
    end
    if s.winters>8 and #s.people>65 then
        for _,id in ipairs({"mine","steelworks","kiln","sailmaker","smith","apothecary","herbs","glassworks","brickworks","binder"}) do
            local k=id=="herbs" and "healer" or id
            if count(s,k)<2 and P.place(s,k) then break end
        end
        if st.coal<68 and count(s,"kiln")<4 then P.place(s,"kiln") end
    end
end
local funding=os.getenv("PILGRIMS_OFFICES") or "mixed"
local function services(s)
    if funding=="off" or not s.commons or s.day%24~=0 then return end
    local Q=G.commons
    local budget=s.stock.coin-(s.chapterwork.stage==5 and s.chapterwork.years>113 and 15500 or 2100)
    local slack=C.summary(s).idle
    for i=1,#Q.offices do
        if Q.available(s,i) then
            local costs,n=Q.quote(s,i,2)
            local mode=1
            local quote=costs
            if budget>costs.coin then
                mode=2
                local rich=budget>7000 and (slack<n or budget>17500 or not Q.check(s,i,2))
                if (rich and funding~="local") or funding=="hire" then mode=3;quote=Q.quote(s,i,3) else slack=slack-n end
                budget=budget-quote.coin
            end
            assert(Q.set(s,i,mode,i==2 and s.mood<70 and 2 or 1))
        end
    end
end
function T.manage(s,a)
    K.manage(s,a)
    if s.day%6~=0 then return end
    if #s.people>30 then s.policy.builders=3 end
    if #s.people>105 then s.policy.arrivals=false elseif #s.people<90 then s.policy.arrivals=true end
    if s.day%24==0 and s.winters>0 then
        errands(s,a);stores(s,a);services(s)
    end
    local i=0
    for _,b in ipairs(s.buildings) do
        if b.type=="preserve" and b.done then
            i=i+1
            if i<=2 and b.recipe~=i and count(s,"preserve")>=2 then E.cycle(s,b) end
        end
        if b.type=="wintergarden" and s.province==3 and b.recipe==1 then E.cycle(s,b) end
    end
    if J.ready(s) then
        local next=s.chapterwork.stage+1
        assert(J.complete(s,next))
        if a.record then a.record(s,"chapter",next) end
    end
end
function T.player(id,fn)
    local actor,stats=A.player{max=id==5 and 146 or 132,cadence=6,extra=T.manage}
    stats.record=fn
    return actor,stats
end
function T.report(s)
    local p=s.chapterwork
    local labels={}
    for _,r in ipairs(J.conditions(s)) do
        if not r.ok then labels[#labels+1]=r.label.." "..r.n.."/"..r.need end
    end
    local t,n=J.chapter(s)
    if t then
        for k,num in pairs(t.goods) do if s.stock[k]<num then labels[#labels+1]=k.." "..floor(s.stock[k]).."/"..num end end
        if s.ideas<J.ideas[n] then labels[#labels+1]="ideas "..s.ideas end
        if s.stock.coin<J.grants[n] then labels[#labels+1]="silver "..floor(s.stock.coin) end
    end
    local str=string.format("%2d y%3d c%d, %3d prosperous years, %3d residents, %3d coming of age, %4d treatments, %3d works, %2d idle, %5d silver",
        s.province,s.winters,p.stage,p.years,#s.people,p.grown or 0,p.healed or 0,#s.buildings,C.summary(s).idle,s.stock.coin)
    local note=s.commons and (" · mood "..floor(s.mood).." · services "..s.commons.paid) or ""
    if s.almanac then note=note.." · seasons "..s.almanac.won.."/"..s.almanac.n end
    print(str..note,table.concat(labels," · "))
end
return T

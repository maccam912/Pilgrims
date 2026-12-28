-- A town's voluntary services run one season at a time. Local crews are drawn
-- only from spare workers. A short crew still earns proportional benefits.
local C=require("sim.core")
local D=require("sim.data")
local W=require("sim.world")
local Q={modes={"Closed","Local","Hire"}}
local min,max,ceil,floor=math.min,math.max,math.ceil,math.floor
Q.offices={
    {name="Works crew",role="Road hand",years=0,icon="station",materials={{"plank",2},{"stone",3},{"tools",1},{"plank",2}},
     choices={{id="pace",name="Post roads",icon="cart",text="Maintained routes let everyone travel up to 16% faster."},
              {id="raise",name="Site teams",icon="build",text="Share scaffolds and tackle. Finish construction up to 45% faster."}}},
    {name="Common table",role="Cook",years=11,icon="bakery",materials={{"bread",4},{"ale",2},{"smoked",4},{"roots",6}},
     choices={{id="meal",name="Shared meals",icon="bread",text="Cooking in batches cuts daily food needs by up to 12%."},
              {id="feast",name="Feast days",icon="ale",text="A place at the long table raises morale by up to 8 extra points."}}},
    {name="Guild exchange",role="Tutor",years=28,icon="college",materials={{"ink",1},{"cloth",2},{"paper",3},{"folio",1}},
     choices={{id="learn",name="Peer teaching",icon="folio",text="People learn new trades and improve their skills up to 85% faster."},
              {id="credit",name="Fair weights",icon="coin",text="Merchant requests pay up to 24% more silver next season."}}},
    {name="Evening rounds",role="Visitor",years=56,icon="clinic",materials={{"tonic",1},{"herbs",4},{"coat",1},{"lantern",1}},
     choices={{id="hearth",name="Seal roofs",icon="heat",text="Windproof the homes. Cut heating needs by up to 22%."},
              {id="care",name="Home care",icon="heart",text="Nurses help residents recover up to twice as quickly. Illness does up to 38% less harm."}}}
}
function Q.available(s,i)
    local p=s.chapterwork
    return p and p.stage>=1 and p.years>=Q.offices[i].years
end
local function entry()
    return {mode=1,plan=1,credit=0,served=0}
end
function Q.init(s)
    local p=s.chapterwork
    if not p or p.stage==0 then return end
    if not s.commons then
        s.commons={paid=0}
        for i=1,#Q.offices do s.commons[i]=entry() end
    end
    s.benefits=s.benefits or {}
end
function Q.read(s,i)
    return s.commons and s.commons[i] or entry()
end
function Q.mode(s,i,at)
    local r=Q.read(s,i)
    return r.pattern and r.pattern[at or C.season(s)] or r.mode
end
function Q.schedule(s)
    local result={}
    for i=1,#Q.offices do
        local row={}
        for j=1,4 do row[j]=Q.mode(s,i,j) end
        result[i]=row
    end
    return result
end
function Q.pct(s,i)
    local shift=Q.read(s,i).running
    if not shift then return 0 end
    return min(1,shift.done/shift.goal)
end
function Q.morale(s)
    if not s.commons then return 0 end
    local happy=0
    for i,v in ipairs(Q.offices) do
        if Q.available(s,i) then
            local pressure=min(11,max(0,(s.chapterwork.years-v.years)*.7))
            happy=happy-pressure+(pressure+1)*s.commons[i].credit
        end
    end
    return floor(happy+.5)
end
-- Costs are quoted for a full season. A smaller campaign has smaller bills.
-- Hired teams bring supplies. The liquid reserve applies to either option.
function Q.quote(s,i,mode,at)
    local q=Q.offices[i]
    local material=q.materials[at or C.season(s)]
    local population=#s.people
    local stage=s.chapterwork.stage
    local crew=max(1,ceil(population/24))
    local cost=ceil(population*(.65+stage*.115)+#s.buildings*.21+13*i)
    if mode==2 and s.realm.crossings and s.realm.crossings[2] then cost=ceil(cost*.88) end
    local goods={[material[1]]=ceil(population/18)*material[2],coin=cost}
    if mode==3 then goods={coin=ceil(cost*1.5+goods[material[1]]*D.item[material[1]].price*.79)} end
    if mode==1 then goods={} end
    return goods,crew
end
function Q.check(s,i,mode,at)
    if not Q.available(s,i) then return false,"This office is closed" end
    if mode==1 then return true end
    local cost=Q.quote(s,i,mode,at)
    local ok,k,n=C.can(s,cost,true)
    if not ok then return false,"Short "..C.amount(k,n) end
    for key,q in pairs(cost) do
        if D.item[key].rot and C.food(s)-q<C.consumption(s)*14 then return false,"Protecting two weeks of food" end
        if key=="tools" and s.stock.tools-q<ceil(#s.people/12) then return false,"Protecting tools" end
    end
    return true
end
local function store(r,row)
    r.mode=row[1]
    r.pattern=nil
    for j=2,4 do
        if row[j]~=r.mode then
            r.pattern={unpack(row,1,4)}
            break
        end
    end
end
-- The entire draft is validated before changing any existing funding. The
-- active shift and the benefits earned last season are independent of it.
function Q.adopt(s,draft)
    if not Q.available(s,1) then return false,"Complete civic chapter one" end
    for i=1,#Q.offices do
        for j=1,4 do
            local n=draft and draft[i] and draft[i][j]
            if not Q.modes[n] then return false,"Choose a crew for every season" end
            if n>1 and not Q.available(s,i) then return false,"Office locked" end
        end
    end
    Q.init(s)
    for i=1,#Q.offices do store(s.commons[i],draft[i]) end
    return true,"Service year saved. Changes begin next season."
end
function Q.set(s,i,mode,plan,at)
    if not Q.offices[i] or not Q.available(s,i) then return false,"Office locked" end
    if not Q.modes[mode] or not Q.offices[i].choices[plan] then return false,"Choose a service" end
    Q.init(s)
    local r=s.commons[i]
    if at then
        if not D.seasons[at] then return false,"Choose a season" end
        local row=Q.schedule(s)[i]
        row[at]=mode
        store(r,row)
        r.plan=plan
        return true,D.seasons[at].." budget saved"
    end
    r.mode=mode;r.plan=plan;r.pattern=nil
    return true,mode==1 and "Funding ends next season" or "Budget saved for next season"
end

-- Quote a year at today's population and prices. Within each season, check
-- services in payment order against a fresh copy of today's stores. Do not
-- pretend to know next year's production, births or trades.
function Q.estimate(s,draft)
    local t={annual=0,totals={},rows={},next=C.season(s)%4+1}
    draft=draft or Q.schedule(s)
    for j=1,4 do
        local temp=setmetatable({stock={}}, {__index=s})
        for id,n in pairs(s.stock) do temp.stock[id]=n end
        local sum=0
        for i=1,#Q.offices do
            if not t.rows[i] then t.rows[i]={} end
            local mode=draft[i][j]
            local cost,crew=Q.quote(s,i,mode,j)
            local price=cost.coin or 0
            local ok,why=Q.check(temp,i,mode,j)
            if ok then
                for id,n in pairs(cost) do temp.stock[id]=temp.stock[id]-n end
            end
            t.rows[i][j]={mode=mode,cost=cost,price=price,workers=mode==2 and crew or 0,ok=ok,why=why}
            sum=sum+price
        end
        t.annual=t.annual+sum
        t.totals[j]=sum
    end
    return t
end
function Q.shortfall(s)
    if not s.commons then return 0 end
    local nextseason=C.season(s)%4+1
    local silver=0
    for i=1,#Q.offices do
        local mode=Q.mode(s,i,nextseason)
        if mode>1 and Q.available(s,i) then silver=silver+Q.quote(s,i,mode,nextseason).coin end
    end
    return max(0,silver-C.spare(s,"coin"))
end
-- Benefits begin after service. The prior season stays in effect for one full
-- season, including after a switch of policy or a visit to another valley.
function Q.season(s)
    Q.init(s)
    if not s.commons then return end
    local value=0
    local misses={}
    s.benefits={}
    for i,office in ipairs(Q.offices) do
        if Q.available(s,i) then
            local r=s.commons[i]
            if not r.announced then
                r.announced=true
                C.log(s,office.name.." opens. Set next season’s funding in Council under Commons.",office.icon,W.center)
            end
            r.credit=Q.pct(s,i)
            local old=r.running
            if old then
                r.last=old.plan
                s.benefits[office.choices[old.plan].id]=r.credit
                if r.credit>=.999 then r.served=r.served+1 end
            end
            r.running=nil;r.reason=nil
            local mode=Q.mode(s,i)
            if mode>1 then
                local ok,why=Q.check(s,i,mode)
                if ok then
                    local cost,crew=Q.quote(s,i,mode)
                    assert(C.pay(s,cost,"office:"..i))
                    value=value+cost.coin
                    local goal=crew*D.ticks*14
                    r.running={mode=mode,plan=r.plan,cost=cost,crew=mode==2 and crew or 0,
                        done=mode==3 and goal or 0,goal=goal,staff=0}
                else
                    r.reason=why
                    misses[#misses+1]=office.name
                end
            end
        end
    end
    s.commons.bill=value
    s.commons.paid=s.commons.paid+value
    if #misses>0 then C.log(s,"Unfunded this season. "..table.concat(misses,", ")..".","coin",W.center) end
    s.reassign=true
end
local function reset(p,i)
    if p.duty~=i then
        p.duty=i;p.visit=nil;p.attend=nil
    end
end
function Q.assign(s,free)
    if not s.commons then return end
    local open={}
    for i=1,#Q.offices do
        local shift=s.commons[i].running
        if shift then
            shift.staff=0
            if shift.crew>0 and shift.done<shift.goal then open[#open+1]=i end
        end
    end
    for _,p in ipairs(s.people) do if p.job or p.away then reset(p) end end
    local function get()
        if #open==0 then return end
        local id=table.remove(open,1)
        local shift=s.commons[id].running
        shift.staff=shift.staff+1
        if shift.staff<shift.crew then open[#open+1]=id end
        return id
    end
    for _,p in ipairs(free) do
        if not p.drop then reset(p,get()) else reset(p) end
    end
end
local function target(s,p)
    local i=p.duty
    local list=s.buildings
    local first=(s.day*37+p.id*11+i*97)%#list
    for n=1,#list do
        local b=list[1+(first+n)%#list]
        local d=D.building[b.type]
        if b.done and b.type~="bridge" and (i==1 or i==3 and d.jobs>0 or (i==2 or i==4) and d.beds)
            and W.access(s,p.k,b.k) then return b.k end
    end
    return W.center
end
function Q.work(s,p)
    local shift=s.commons[p.duty].running
    if not shift or shift.done>=shift.goal then reset(p);s.reassign=true;return end
    if not p.visit or not s.map.build[p.visit] or not W.access(s,p.k,p.visit) then p.visit=target(s,p);p.attend=0 end
    if W.walk(s,p,p.visit) then
        shift.done=shift.done+1
        p.attend=p.attend+1
        if p.attend>=D.ticks*2 then
            p.visit=nil
            C.fx(s,p.k,Q.offices[p.duty].icon,0)
        end
        if shift.done>=shift.goal then s.reassign=true end
    end
end
return Q

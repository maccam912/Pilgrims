-- Long seasons follow each valley's own clock. A deterministic deck keeps
-- weather independent of visits, reloads and calls to the daily random stream.
local Y=require("sim.turns")
local C=require("sim.core")
local W=require("sim.world")
local D=require("sim.data")
local floor,ceil,max,min=math.floor,math.ceil,math.max,math.min
local A={turns=Y}
A.customs={
    {"hearth","Banked fires","firewood","Homes burn 12% less fuel.","heat",.88},
    {"water","Garden rills","well","Fields and orchards yield 12% more.","harvest",1.12},
    {"pantry","Cold larders","jar","Food spoils 38% more slowly.","rot",.62},
    {"roads","Road crews","cart","Everyone walks 13% faster.","pace",1.13},
    {"work","Honing day","tools","Tools wear 22% more slowly.","wear",.78},
    {"care","Wash houses","bath","Illness is 26% less likely.","sick",.74},
    {"books","Reading circle","folio","Schools and colleges work 28% faster.","study",1.28},
    {"feast","Table songs","ale","Raise local morale by 7.","mood",7}
}
local customs={}
for i,v in ipairs(A.customs) do customs[v[1]]=i end
local labels={
    temperature="Sheltered temperature",heat="Heating costs",dry="Crops without wells",pace="Walking speed",
    rot="Spoilage",wear="Tool wear",builders="Building speed",sick="Illness risk",mood="Morale",
    meals="Food needed",purse="Traders’ purse",harvest="Harvest",fruit="Apple harvest",study="Teaching",
    craft="Craft work"
}
function A.label(id)
    return labels[id] or D.building[id].name
end
function A.delta(id,n)
    local rounded=floor(n+(n<0 and .4999 or .5))
    return (rounded>0 and "+" or "")..rounded..(id=="temperature" and "°C" or id=="mood" and "" or "%")
end
local function severity(s,plan)
    return (s.mode==1 and .63 or s.mode==3 and 1.22 or 1)*(plan==1 and .25 or 1)
end
function A.values(s,plan)
    local q=s.almanac.front
    if not q then return {} end
    local v=Y.byid[q.id]
    local rows={}
    for _,r in ipairs(v.risks) do
        rows[#rows+1]={r[1],r[2]*severity(s,plan or q.plan)}
    end
    rows[#rows+1]={v.gain[1],v.gain[2]*((plan or q.plan)==2 and 1.5 or 1)}
    return rows
end
function A.slots(s)
    local n=s.almanac.won
    return n>=12 and 3 or n>=5 and 2 or n>=1 and 1 or 0
end
function A.used(s)
    local n=0
    for _ in pairs(s.almanac.kept) do n=n+1 end
    return n
end
function A.refresh(s)
    local m=s.almanac
    local q=m.front
    local effects={}
    local function apply(id,v)
        if id=="mood" then effects.mood=(effects.mood or 0)+v
        else effects[id]=(effects[id] or 1)*v end
    end
    for k in pairs(m.kept) do
        local v=A.customs[customs[k]]
        apply(v[5],v[6])
    end
    -- Store the permanent modifiers separately so forecasts can look
    -- across the start or end of the known front.
    s.map.baseline={heat=effects.heat,meals=effects.meals,rot=effects.rot}
    if q then
        q.heat=1;q.meals=1;q.rot=1;q.temp=0;q.climate=0;q.good=Y.byid[q.id].good
        for _,row in ipairs(A.values(s)) do
            if row[1]=="temperature" then q.temp=row[2];q.climate=row[2]*(q.plan==1 and 4 or 1) end
            local key=row[1]
            if key=="heat" or key=="meals" or key=="rot" then q[key]=q[key]*max(.1,1+row[2]*.01) end
        end
    end
    if q and s.day>=q.start then
        for _,row in ipairs(A.values(s)) do
            local id,n=row[1],row[2]
            if id=="mood" then apply(id,floor(n+.4999))
            elseif id~="temperature" then apply(id,max(.1,1+n*.01)) end
        end
    end
    s.map.era=next(effects) and effects or nil
    s.reassign=true
end
function A.keep(s,index)
    local spec=A.customs[index]
    if not spec then return false,"Unknown custom" end
    local k=spec[1]
    local m=s.almanac
    if not m.known[k] then return false,"Earn this custom in a long season" end
    if m.kept[k] then m.kept[k]=nil
    elseif A.used(s)>=A.slots(s) then return false,"Set another custom aside first"
    else m.kept[k]=true end
    A.refresh(s)
    return true,m.kept[k] and "Keeping "..spec[2] or "Set aside "..spec[2]
end
function A.custom(v) return A.customs[customs[v.custom]] end
local function band(s)
    local y=s.winters
    return y>=75 and 4 or y>=37 and 3 or y>=17 and 2 or 1
end
local function draw(s)
    local m=s.almanac
    local j=band(s)
    local pool=Y.bands[j]
    if j==4 and m.n>=21 then
        pool=Y.list
    end
    local best,high
    for i,v in ipairs(pool) do
        local age=m.last[v.id] and m.n-m.last[v.id] or 10000
        local score=W.noise(s.seed,m.n,s.province*131+i,81)+age*2
        if not best or score>high then best=v;high=score end
    end
    return best
end
function A.init(s)
    if not s.almanac then
        local spring=max(s.mode==3 and 1 or s.mode==1 and 4 or 3,ceil((s.day+24)/96))
        s.almanac={next=spring*96,n=0,history={},won=0,last={},known={},kept={}}
    end
    A.refresh(s)
end
function A.forecast(s,id)
    local m=s.almanac
    if m.front then return false end
    local v=id and Y.byid[id] or draw(s)
    local n=max(.6,min(3.2,#s.people/58))
    local cost={}
    for k,count in pairs(v.cost) do cost[k]=ceil(count*n) end
    local start=s.day+48
    local amount=ceil(v.amount*n)
    m.n=m.n+1;m.last[v.id]=m.n
    m.front={id=v.id,at=s.day,start=start,finish=start+24*v.seasons,plan=0,guard=cost,amount=amount,
        pay=ceil(amount*D.item[v.good].price*2.35),packed=0,steady=0}
    m.next=nil
    C.log(s,v.title.." expected in two seasons. Open the almanac to prepare.","book")
    A.refresh(s)
    return true
end
function A.can(s,plan)
    local q=s.almanac.front
    if not q or q.plan~=0 or plan<1 or plan>2 then return false,"No open decision" end
    if s.day>=q.finish then return false,"Season ended" end
    if plan==1 then
        local yes,k,n=C.can(s,q.guard)
        if not yes then return false,"Need "..n.." more "..D.item[k].name:lower() end
    elseif s.day>=q.start+24 then return false,"The commission closed after one season" end
    return true
end
function A.choose(s,plan)
    local event=s.event and s.event.almanac
    if plan==0 or plan==3 then
        if event then s.event=nil;return true,"Open the almanac to decide later" end
        return false,"No forecast pending"
    end
    local ok,why=A.can(s,plan)
    if not ok then return false,why end
    local q=s.almanac.front
    local v=Y.byid[q.id]
    if plan==1 then C.pay(s,q.guard,"guard") end
    q.plan=plan
    if event then s.event=nil end
    A.refresh(s)
    local label=plan==1 and v.defence or v.work
    C.log(s,v.title.." · "..label..".","book")
    return true,label
end
-- A commission draws only a local surplus made during its term. The initial
-- stock, imports, existing reserves and the household safety stock are safe.
function A.collect(s,load)
    local q=s.almanac.front
    if not q or q.plan~=2 or s.day<q.start or s.day>=q.finish or q.packed>=q.amount then return end
    local id=Y.byid[q.id].good
    local made=load[id] or 0
    if made<1 then return end
    local buffer=({firewood=45,tools=6,coat=4,herbs=6})[id] or 0
    local stock=s.stock[id]-max(C.reserve(s,id),buffer)
    if D.item[id].rot then stock=min(stock,C.food(s)-18*C.consumption(s)) end
    local take=floor(min(q.amount-q.packed,made,stock))
    if take<1 then return end
    C.adjust(s,id,-take,"commission")
    q.packed=q.packed+take
    if q.packed>=q.amount then C.log(s,"All goods ready for "..Y.byid[q.id].work:lower()..".","cart") end
end
function A.need(v) return ceil(v.seasons*24*.85) end
local function finish(s,q)
    local m=s.almanac
    local v=Y.byid[q.id]
    local paid=q.plan==2 and q.packed>=q.amount
    local win=q.steady>=A.need(v) and (paid or q.plan==1)
    local item={id=q.id,plan=q.plan,paid=paid,win=win,steady=q.steady,day=s.day,packed=q.packed,amount=q.amount,pay=q.pay}
    if paid then C.adjust(s,"coin",q.pay,"commission")
    elseif q.packed>0 then C.adjust(s,v.good,q.packed,"commission") end
    if win then
        m.won=m.won+1
        m.known[v.custom]=true
        if not m.kept[v.custom] and A.used(s)<A.slots(s) then m.kept[v.custom]=true end
        C.knowledge(s,4*v.band)
        s.cheer=min(28,s.cheer+8)
    end
    table.insert(m.history,1,item)
    if #m.history>40 then table.remove(m.history) end
    local closing=win and "Learned "..A.custom(v)[2].."." or "The long season is over."
    if paid then closing=closing.." +"..q.pay.." silver."
    elseif q.packed>0 then closing=closing.." Returned supplies." end
    C.log(s,v.title.." · "..closing,"book")
    C.announce(s,v.title.."  ·  "..(win and A.custom(v)[2] or "Ended"),"book")
    m.front=nil
    local rest=11+floor(W.noise(s.seed,m.n,s.province,788)*8)
    m.next=s.day+rest*24
    A.refresh(s)
end
function A.dawn(s)
    local m=s.almanac
    local q=m.front
    if not q then
        if s.day>=m.next then A.forecast(s) end
    elseif s.day>=q.finish then finish(s,q)
    elseif s.day==q.start then
        local v=Y.byid[q.id]
        C.log(s,v.title.." begins. "..C.units(v.seasons,"season").." ahead.","book")
        A.refresh(s)
    end
end
function A.day(s)
    local q=s.almanac.front
    if not q then return end
    if s.day==q.at and not s.policy.quiet and not s.event then
        local v=Y.byid[q.id]
        local function choice(label,cost) return {label=label,cost=cost or {},reward={},cheer=0,ideas=0} end
        s.event={almanac=true,name=v.title,icon=v.icon,choices={choice(v.defence,q.guard),choice(v.work),choice("Decide later")}}
    end
    if s.day>=q.start then
        if s.fed>=.99 and s.warm>=.99 and s.mood>=50 and C.beds(s)>=#s.people then q.steady=q.steady+1 end
    end
end
return A

-- The crop named on a sown field is immutable for the rest of that year.
-- A rotation stores the next three springs in order, separate from this crop.
local D=require("sim.data")
local C=require("sim.core")
local W=require("sim.world")
local Neighbourhoods=require("sim.neighbourhoods")
local F={ids={"roots","grain","flax"},days={roots=28,grain=35,flax=31},base={roots=111,grain=65,flax=39,apple=145}}
local floor,ceil,min,max=math.floor,math.ceil,math.min,math.max
local sowing_end,sowing_warning=36,7
function F.id(b) return b.type=="orchard" and "apple" or b.crop end
-- Sowing must finish by the end of Summer 12. A change of crop is only
-- possible before the first farmer starts work.
function F.sowing_days(s,b)
    if b.type=="field" and b.sown<1 then return max(0,sowing_end-s.day%D.year_length) end
end
function F.open(s,b) return b.sown==0 and s.day%D.year_length<sowing_end end
function F.prepare(s,b)
    if b.rotation then
        local a=b.rotation
        if F.open(s,b) then return {b.crop,a[1],a[2]} end
        return {a[1],a[2],a[3]}
    end
    return {b.next_crop,b.next_crop,b.next_crop}
end
local function shift(t,n)
    return {t[(n or 0)%3+1],t[((n or 0)+1)%3+1],t[((n or 0)+2)%3+1]}
end
function F.set(s,b,plan)
    if not b or b.type~="field" or s.map.build[b.k]~=b then return false,"Select a field" end
    for i=1,3 do if not F.days[plan[i]] then return false,"Choose a crop for each year" end end
    local repeat_crop=plan[1]==plan[2] and plan[2]==plan[3]
    if not repeat_crop and not s.tech.rotation then return false,"Learn Crop rotation" end
    local now=F.open(s,b)
    if now or not b.done then b.crop=plan[1] end
    b.rotation=nil
    if not repeat_crop then b.rotation=shift(plan,now and 1 or 0) end
    b.next_crop=b.rotation and b.rotation[1] or plan[1]
    s.reassign=true
    return true,(now and "Sow " or "Next spring  ·  ")..D.item[plan[1]].name:lower()
end
function F.choose(s,b,id)
    -- A manual change while a plan runs edits just the upcoming slot.
    local plan=F.prepare(s,b)
    if b.rotation then plan[1]=id else plan={id,id,id} end
    return F.set(s,b,plan)
end
function F.stagger(s,plan,anchor)
    if not s.tech.rotation then return false,"Learn Crop rotation" end
    for i=1,3 do if not F.days[plan[i]] then return false,"Choose three crops" end end
    local fields=s.map.bytype.field or {}
    if #fields==0 then return false,"Build a field" end
    -- Keep classes a spring apart even when a neighbour has already sown.
    local start=1
    for i,b in ipairs(fields) do
        if b.k==anchor then start=i+(F.open(s,b) and 0 or 1);break end
    end
    for i,b in ipairs(fields) do F.set(s,b,shift(plan,i-start+(F.open(s,b) and 0 or 1))) end
    return true,"Updated "..C.units(#fields,"field")
end
function F.picked(b)
    return floor((b.yield or 0)*floor((b.harvest or 0)*5+.0001)/5)
end
function F.spring(b)
    b.past=F.picked(b)
    b.past_crop=F.id(b)
    if b.type=="field" then
        b.penultimate=b.previous
        b.previous=b.sown==1 and b.crop or nil
        b.crop=b.next_crop
        if b.rotation then b.rotation=shift(b.rotation,1);b.next_crop=b.rotation[1] end
    end
    b.sown=0;b.harvest=0;b.yield=nil;b.care=0;b.dry=0;b.growth=0
end
function F.bonus(s,b)
    if b.type~="field" or not s.tech.rotation then return 0 end
    if not b.previous or b.crop==b.previous then return 25 end
    if b.penultimate and b.penultimate~=b.previous and b.penultimate~=b.crop then return 40 end
    return 35
end
function F.estimate(s,b,full_care)
    if b.yield then return b.yield end
    if F.sowing_days(s,b)==0 then return 0 end
    local id=F.id(b)
    local base=F.base[id]
    if id=="apple" then
        -- Trees keep maturing until picking begins. Before autumn the book
        -- compares today's care with a fully tended orchard at that date.
        local until_autumn=max(0,48-s.day%D.year_length)
        local care=full_care and until_autumn>0 and 9 or b.care
        base=base*(.28+.72*care/9)*min(1,.35+(s.day+until_autumn-b.since)/215)
    else
        base=base*(1+F.bonus(s,b)*.01)
        base=base*(1-min(.39,(b.dry or 0)*(s.tech.rotation and .009 or .026)))
    end
    return max(4,floor(base*(b.quality or 1)))
end
function F.started(b)
    -- Partial sowing never starts a crop. There is nothing for frost to take.
    return (b.sown or 0)>=1 or (b.care or 0)>0 or b.harvest>0
end
function F.note(s,b,event)
    local id=F.id(b)
    local r
    for _,v in ipairs(s.journal) do
        if v.day~=s.day then break end
        if v.crop==id and v.event==event then r=v;break end
    end
    if not r then
        C.log(s,"",event=="frost" and "cold" or id,b.k)
        r=s.journal[1]
        r.event=event;r.crop=id;r.fields={};r.total=0
    end
    local amount=F.picked(b)
    r.fields[#r.fields+1]={k=b.k,amount=amount,since=b.since}
    r.total=r.total+amount
    local name=D.item[id].name
    local places=C.units(#r.fields,b.type=="orchard" and "orchard" or "field")
    if event=="ready" then r.text=name.." ready to harvest in "..places.."."
    elseif event=="picked" then r.text=name.." gathered from "..places.."  ·  "..r.total
    else r.text="Frost took the unpicked "..name:lower().." in "..places.."." end
end
function F.risk(s,b)
    local sow=F.sowing_days(s,b)
    if sow then
        if sow==0 or sow>sowing_warning or (b.want==0 and b.sown==0) then return false end
        -- Estimate the crew's remaining worker-days, allowing a little
        -- time for walking. More hands can still save a late sowing.
        local days=sow-s.tick/D.ticks
        local rate=(s.stock.tools<1 and .61 or 1)*Neighbourhoods.speed(s,b)
        return (1-b.sown)*6.5>=days*b.staff*rate*.9
    end
    local left=72-s.day%96
    if left<=0 or left>16 or b.harvest>=1 or not F.started(b) then return false end
    if b.want==0 then return true end
    local _,walk=W.depot(s,b.k)
    local trips=max(0,4-floor(b.harvest*5+.0001))
    local labour=(1-b.harvest)*7.2/Neighbourhoods.speed(s,b)+trips*walk*2/(D.ticks*W.walk_speed)
    local growth=b.type=="field" and (1-b.growth)*F.days[b.crop] or 0
    return ceil(growth+labour/b.want)>=left or b.staff==0 and growth<.01 and left<=7
end
function F.losses(s)
    local n=0
    local day=s.day%D.year_length
    if (day>=sowing_end-sowing_warning and day<sowing_end) or (day>=56 and day<72) then
        for _,kind in ipairs({"field","orchard"}) do
            for _,b in ipairs(s.map.bytype[kind] or {}) do if F.risk(s,b) then n=n+1 end end
        end
    end
    return n
end
function F.plots(s,n)
    local rows={}
    if n then
        local note=s.journal[n]
        for _,v in ipairs(note.fields) do
            local b=s.map.build[v.k]
            if b and (b.since~=v.since or b.type~="field" and b.type~="orchard") then b=nil end
            rows[#rows+1]={k=v.k,site=b,picked=v.amount}
        end
    else
        for _,kind in ipairs({"field","orchard"}) do
            for _,b in ipairs(s.map.bytype[kind] or {}) do rows[#rows+1]={site=b,k=b.k} end
        end
    end
    return rows
end
return F

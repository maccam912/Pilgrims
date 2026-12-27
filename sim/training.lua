-- Practice belongs to a person. Keep the worker's current skill on the original
-- fields so older settlements and founding parties need no conversion.
local D=require("sim.data")
local W=require("sim.world")
local C=require("sim.core")
local min,max,floor=math.min,math.max,math.floor
local T={master=67,family_limit=48,family_gain=1.5}
T.trades={
    Wood={icon="log",cost={coin=24,plank=6},jobs="Foresters, sawyers and woodcutters"},
    Soil={icon="grain",cost={coin=24,grain=12},jobs="Farmers, shepherds and beekeepers"},
    Stone={icon="stone",cost={coin=24,stone=8},jobs="Quarry workers, miners and clay diggers"},
    Care={icon="herbs",cost={coin=24,herbs=5},jobs="Teachers, healers and bookbinders"},
    Craft={icon="tools",cost={coin=24,tools=2},jobs="Smiths, tailors and glassmakers"},
    Wild={icon="hunt",cost={coin=24,hide=5},jobs="Hunters, fishers and gatherers"},
    Food={icon="bread",cost={coin=24,flour=6},jobs="Millers, bakers, brewers and smokers"}
}
function T.level(p,skill)
    if p.skill==skill then return p.practice end
    return p.trades and p.trades[skill] or 0
end
local function set(p,skill,n)
    if p.skill==skill then p.practice=min(n,100)
    else
        p.trades=p.trades or {}
        p.trades[skill]=min(n,100)
    end
end
local function switch(p,skill)
    if p.skill==skill then return end
    local n=T.level(p,skill)
    p.trades=p.trades or {}
    p.trades[p.skill]=p.practice
    p.trades[skill]=nil
    p.skill=skill
    p.practice=n
    p.apprentice=nil;p.learning=nil
end
function T.skilled(p,skill)
    if skill then return T.level(p,skill)>=T.master end
    if p.practice>=T.master then return true end
    if p.trades then
        for _,v in pairs(p.trades) do if v>=T.master then return true end end
    end
    return false
end
function T.count(s,skill)
    local n=0
    for _,p in ipairs(s.people) do
        if C.adult(s,p) and T.skilled(p,skill) then n=n+1 end
    end
    return n
end
-- Pick the most useful campus to visit and count the ones offering lessons.
-- Colleges release their teachers between seminars. A paused college keeps
-- its timer, but cannot teach another lesson until it is staffed again.
function T.teacher(s,student)
    local staffed,session,only,idle,paused
    local open=0
    for _,id in ipairs({"school","college"}) do
        for _,b in ipairs(s.map.bytype[id] or {}) do
            if b.want==0 then
                paused=paused or b
            elseif b.staff>0 then
                open=open+1
                if student and student.job==b.k and b.staff==1 then only=b
                else staffed=staffed or b end
            elseif id=="college" and (b.until_day or 0)>s.day then
                open=open+1
                if not session or b.until_day<session.until_day then session=b end
            else idle=idle or b end
        end
    end
    return staffed or session or only or idle or paused,open
end
function T.class(s)
    local n=0
    for _,p in ipairs(s.people) do if p.course then n=n+1 end end
    local _,open=T.teacher(s)
    return n,W.count(s,"school")*2+W.count(s,"college")*4,open
end
function T.lesson_status(s,p)
    if p.away then return "Away from town","Lessons resume when the expedition returns." end
    local b,open=T.teacher(s,p)
    if not b then return "Lessons paused","Build a school to resume lessons." end
    if b.want==0 then return "Lessons paused","Staff a school or college to resume lessons.",b end
    if open==0 then return "Lessons paused","Staff a school or supply a college with folios.",b end
    if b.staff>0 then
        if p.job~=b.k or b.staff>1 then return end
        return "Only teacher","Lessons paused. Assign another adult to teach. Practice at work still counts.",b
    end
    return "College in session","The next seminar can start in "..C.units(b.until_day-s.day,"day")..". Keep a folio ready."
end
function T.mentor(s,skill,student)
    local best,score=nil,0
    for _,p in ipairs(s.people) do
        if p~=student and not p.away and C.adult(s,p) and T.skilled(p,skill) then
            local n=T.level(p,skill)
            if n>score then score=n;best=p end
        end
    end
    return best
end
-- A preference influences which adult a job will take. It never leaves a
-- higher priority post empty if this is the last person available.
function T.prefer(s,p,skill)
    if not p or not C.adult(s,p) or p.away then return false,"Choose a local worker" end
    if skill and not T.trades[skill] then return false,"Unknown trade" end
    if p.course and p.course.skill~=skill then return false,"Finish or leave the current course" end
    p.calling=skill;s.reassign=true
    return true,skill and p.name.." prefers "..skill or "Any job suits "..p.name
end
function T.ready(s,p,skill)
    if not T.trades[skill] then return false,"Choose a trade" end
    if not p or not C.adult(s,p) or p.away then return false,"Choose a local worker" end
    if T.skilled(p,skill) then return false,"Mastered" end
    if p.course then return false,"Already studying "..p.course.skill end
    local n,seats,open=T.class(s)
    if seats==0 then return false,"Build a school" end
    if n>=seats then return false,"All seats taken" end
    if open==0 then return false,"Staff a school or college" end
    if s.ideas<2 then return false,"Need 2 knowledge" end
    local ok,id,short=C.can(s,T.trades[skill].cost)
    if not ok then return false,"Need "..C.amount(id,short,true) end
    return true,"Start lessons"
end
function T.enrol(s,p,skill)
    local ok,why=T.ready(s,p,skill)
    if not ok then return false,why end
    C.pay(s,T.trades[skill].cost,"training");s.ideas=s.ideas-2
    p.course={skill=skill,lessons=0,prior=p.calling}
    p.calling=skill
    s.reassign=true
    C.log(s,p.name.." began studying "..skill..".","school",p.home>0 and p.home or W.center).person=p.id
    return true,p.name.." is studying "..skill
end
function T.withdraw(s,p)
    if not p or not p.course then return false,"No course to leave" end
    p.calling=p.course.prior;p.course=nil;s.reassign=true
    return true,"Practice kept"
end
function T.graduate(s,p)
    local c=p.course
    if not c or not T.skilled(p,c.skill) then return false end
    p.course=nil;s.reassign=true
    p.certificates=p.certificates or {}
    if p.certificates[c.skill] then return true end
    p.certificates[c.skill]={age=C.age(s,p),mentor=c.mentor,teacher=c.teacher,town=s.name}
    s.graduates=(s.graduates or 0)+1
    C.log(s,p.name.." mastered "..c.skill..(c.mentor and " with "..c.mentor or "")..".","school",p.home>0 and p.home or W.center).person=p.id
    return true
end
-- Older expeditions could grant the last practice without releasing a seat.
function T.reconcile(s)
    for _,p in ipairs(s.people) do if p.course then T.graduate(s,p) end end
end
-- Only a completed lesson grants practice. A town can lose its school and
-- rebuild it without losing fees. Teach the least recently served pupils first.
function T.teach(s,b,teacher)
    local list={}
    for _,p in ipairs(s.people) do
        if p.course and not T.graduate(s,p) and p~=teacher and not p.away then list[#list+1]=p end
    end
    if #list==0 then return end
    table.sort(list,function(p,q)
        local a,c=p.course.last or -1,q.course.last or -1
        return a<c or a==c and p.id<q.id
    end)
    local college=b.type=="college"
    for i=1,min(#list,college and 4 or 2) do
        local p=list[i]
        local c=p.course
        local tutor=T.mentor(s,c.skill,p)
        c.mentor=tutor and tutor.name or c.mentor
        c.teacher=teacher.name
        c.lessons=c.lessons+1
        c.last=s.tick_count
        local amount=(college and 10 or 4)+(tutor and 2 or 0)
        set(p,c.skill,T.level(p,c.skill)+amount)
        T.graduate(s,p)
    end
end
function T.work(s,p,skill,work)
    if p.skill~=skill then
        if T.level(p,skill)>=14 then switch(p,skill)
        else
            if p.apprentice~=skill then p.learning=0;p.apprentice=skill end
            p.learning=p.learning+work*(s.chapterwork.stage>=2 and 1.25 or 1)*(s.map.count.scriptorium and 2 or 1)
            if p.learning>12 then switch(p,skill);p.practice=14 end
            return
        end
    end
    if p.practice<100 then
        p.practice=min(100,p.practice+work*.65*(s.tech.guilds and 2 or 1)*(p.trait==3 and 1.6 or 1))
        if p.course and p.practice>=T.master then T.graduate(s,p) end
    end
end
-- The family record and the seasonal lesson use the same teacher and limits.
-- Only the seasonal pass needs an index of the whole town.
function T.family_status(s,p,parents)
    local skill=p.family_skill
    if not skill or C.adult(s,p) then return end
    local parent
    if parents then parent=parents[p.parent]
    elseif p.parent then
        for _,q in ipairs(s.people) do
            if q.lineage==p.parent then parent=q;break end
        end
    end
    local n=T.level(p,skill)
    local cap=parent and min(T.family_limit,T.level(parent,skill)) or 0
    local status
    if n>=T.family_limit then status="complete"
    elseif not parent then status="missing"
    elseif n>=cap then status="caught_up"
    elseif p.home==0 or parent.home==0 then status="unhoused"
    elseif p.home~=parent.home then status="apart"
    elseif parent.away then status="away"
    elseif parent.sick>0 then status="sick"
    else status="ready" end
    return status,n,cap,parent
end
-- A child can learn a family trade alongside their ordinary schooling.
function T.family(s)
    local parents={}
    for _,p in ipairs(s.people) do if p.lineage then parents[p.lineage]=p end end
    for _,p in ipairs(s.people) do
        local status,n,cap=T.family_status(s,p,parents)
        if status=="ready" then set(p,p.family_skill,min(cap,n+T.family_gain)) end
    end
end
function T.roster(s,skill,filter)
    local list={}
    for _,p in ipairs(s.people) do
        if C.adult(s,p) then
            local level=T.level(p,skill)
            local rank
            if filter==2 and p.course then
                -- All trades share this list. Show the nearest graduates first.
                level=T.level(p,p.course.skill)
                rank=level
            elseif (filter==1 and not p.away and not p.course and level<T.master) or (filter==3 and level>=T.master) then
                rank=level+(p.calling==skill and 150 or 0)
                if filter==1 then rank=rank+((p.trait==3 and 6 or 0)-C.age(s,p)*.19) end
            end
            if rank then list[#list+1]={p=p,level=level,rank=rank} end
        end
    end
    table.sort(list,function(v,q)
        return v.rank>q.rank or v.rank==q.rank and v.p.id<q.p.id
    end)
    return list
end
return T

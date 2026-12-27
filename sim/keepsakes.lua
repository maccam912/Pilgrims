-- A town can be making one object and caring for one of each finished kind.
-- A person only holds one place in these records. Use stable town IDs while
-- alive, and copy a small portrait and name into the book at each handover.
local D=require("sim.data")
local C=require("sim.core")
local W=require("sim.world")
local H=require("sim.households")
local T=require("sim.training")
local K=require("sim.heirlooms")
local min,max,floor=math.min,math.max,math.floor
K.homeRadius=3
K.workRadius=5
K.term=192
local function notify(s,text,obj,k,manual)
    C.log(s,text,obj.icon,k and k>0 and k or W.center).keepsake=obj.skill
    if not manual then C.announce(s,text,obj.icon) end
end
function K.get(s,skill)
    return s.keepsakes and s.keepsakes[skill]
end
function K.place(s,id)
    if s.promise and s.promise.maker==id then return s.promise.skill,"Maker" end
    if s.keepsakes then
        for _,skill in ipairs(K.order) do
            local r=s.keepsakes[skill]
            if r then
                if r.holder==id then return skill,"Keeper" end
                if r.heir==id then return skill,"Heir" end
            end
        end
    end
end
function K.count(s)
    local n=0
    for _,skill in ipairs(K.order) do if K.get(s,skill) then n=n+1 end end
    return n
end
local function eligible(s,p,heir)
    if not p or p.away or K.place(s,p.id) then return false end
    if heir and heir.holder then
        if heir.past[H.id(s,p)] then return false end
        local h=C.getperson(s,heir.holder)
        return h and p.born>h.born
    end
    return C.adult(s,p) and not (heir and heir.past[H.id(s,p)])
end
local function kin(h,p)
    if not h then return end
    if h.lineage==p.parent then return "Child",3 end
    if h.lineage==p.grandparent then return "Grandchild",2 end
    if h.parent and h.parent==p.parent then return "Sibling",1 end
end
-- A direct relative is different from a neighbour who shares a surname.
function K.coverage(s,skill,path,home)
    if not home or home==0 then return 0 end
    local n=0
    for _,b in ipairs(s.buildings) do
        if b.done then
            if path==1 then
                if (b.residents or 0)>0 and W.within(home,b.k,K.homeRadius) then n=n+b.residents end
            elseif D.roles[b.type]==skill and W.within(home,b.k,K.workRadius) then n=n+1 end
        end
    end
    return n
end
function K.candidates(s,skill,path)
    local list={}
    local r=K.get(s,skill)
    path=path or r and r.path or s.promise and s.promise.skill==skill and s.promise.path
    local last=r and r.pages[#r.pages]
    local zone={}
    for _,p in ipairs(s.people) do
        if eligible(s,p,r) then
            local link,n=kin(last,p)
            local level=T.level(p,skill)
            local on=p.job and s.map.build[p.job]
            local employed=on and on.done and D.roles[on.type]==skill
            local score=(n or 0)*1000+(C.adult(s,p) and 300 or 0)+level+
                (employed and 130 or 0)+(p.calling==skill and 55 or 0)-max(0,C.age(s,p)-40)*4
            local match
            if path then
                zone[p.home]=zone[p.home] or K.coverage(s,skill,path,p.home)
                local n=zone[p.home]
                if n>0 then score=score+210+min(n,16)*3 end
                if path==1 and not r then
                    match=K.condition(s,p,skill)
                    if match then score=score+310 end
                end
            end
            list[#list+1]={p=p,link=link,score=score,level=level,work=employed and on.type or nil,
                reach=zone[p.home],match=match}
        end
    end
    table.sort(list,function(a,b) return a.score>b.score or a.score==b.score and a.p.id<b.p.id end)
    return list
end
function K.condition(s,p,skill,destination,group)
    if not p or p.away then return false end
    local key=destination or p.home
    local home=s.map.build[key]
    if not home or not home.done then return false end
    if skill=="Wild" then
        local near=false
        W.near(s,key,6,function(t) if t.wet then near=true end end)
        return near
    elseif skill=="Wood" then return s.temp<9 and s.warm>=.99 and p.cold<.15
    elseif skill=="Stone" then return home.type=="house" or home.type=="rowhouse"
    elseif skill=="Soil" then return s.variety>=4 and W.service(s,key,"well")
    elseif skill=="Food" then return s.variety>=5 and W.service(s,key,"market")
    elseif skill=="Craft" then
        if group then for _,q in ipairs(group) do if q.coat<=0 then return false end end end
        for _,q in ipairs(s.people) do if q.home==home.k and q.coat<=0 then return false end end
        return true
    elseif skill=="Care" then
        if group then for _,q in ipairs(group) do if not C.adult(s,q) then return true end end end
        for _,q in ipairs(s.people) do if q.home==home.k and not C.adult(s,q) then return true end end
    end
    return false
end
-- Compare a possible address with the current one before moving anyone.
-- A household already inside the radius is included in the initial count.
function K.addresses(s,p,skill,path)
    local list,group=H.addresses(s,p)
    if not skill or not path then return list,group end
    for _,row in ipairs(list) do
        local key=row.home.k
        row.reach=K.coverage(s,skill,path,key)
        if path==1 then
            for _,who in ipairs(group) do
                if who.home==0 or not W.within(key,who.home,K.homeRadius) then row.reach=row.reach+1 end
            end
            if not K.get(s,skill) then row.match=K.condition(s,p,skill,key,group) end
        end
    end
    table.sort(list,function(a,b)
        if a.match~=b.match then return a.match end
        if a.reach~=b.reach then return a.reach>b.reach end
        return a.distance<b.distance or a.distance==b.distance and a.home.k<b.home.k
    end)
    return list,group
end
function K.available(s,skill)
    local d=K.books[skill]
    if not d or K.get(s,skill) then return false,"Already in the family chest" end
    if s.promise then return false,"Finish the "..K.books[s.promise.skill].name:lower().." first" end
    if s.winters<d.winters then return false,"After "..C.units(d.winters,"local winter") end
    return true
end
function K.begin(s,skill,path,id)
    local ok,note=K.available(s,skill)
    if not ok then return false,note end
    local p=C.getperson(s,id)
    if not eligible(s,p) then return false,"Choose an available adult" end
    local v=K.story(s,skill,path)
    if not v then return false,"Choose how to use it" end
    s.promise={skill=skill,path=path,maker=id,name=p.name,began=s.day,ticks=0,days=0,
        base=v.good and (s.totals[v.good] or 0) or nil}
    C.log(s,p.name.." began the "..K.books[skill].name:lower()..".",K.books[skill].icon,p.home>0 and p.home or W.center)
    s.reassign=true
    return true,"Promise made"
end
function K.progress(s)
    local q=s.promise
    if not q then return 0,0,false end
    local d=K.books[q.skill]
    local v=K.story(s,q.skill,q.path)
    local amount=v.good and floor((s.totals[v.good] or 0)-q.base) or q.days
    return q.ticks/D.ticks,amount,q.ticks>=d.days*D.ticks and amount>=v.need
end
function K.stop(s)
    if not s.promise then return false,"No promise in progress" end
    local p=s.promise
    C.log(s,p.name.." put aside the "..K.books[p.skill].name:lower()..".",K.books[p.skill].icon)
    s.promise=nil;s.reassign=true
    return true,"Promise released"
end
local function hand(s,r,p,reason)
    local last=r.pages[#r.pages]
    local link,lastname
    if last then
        link=kin(last,p)
        last.closed=last.closed or s.day
        lastname=last.name
    end
    local page={name=p.name,kin=p.kin,lineage=H.id(s,p),parent=p.parent,face=H.face(s,p),
        age=C.age(s,p),day=s.day,link=link,after=lastname,reason=reason}
    r.pages[#r.pages+1]=page
    -- Retain the original inscription and the most recent eleven keepers.
    if #r.pages>12 then table.remove(r.pages,2) end
    r.past[page.lineage]=true
    r.holder=p.id;r.heir=nil;r.since=s.day;r.count=r.count+1
    s.reassign=true
    local obj=K.books[r.skill]
    local text=p.name..(last and " inherited the " or " finished the ")..obj.name:lower().."."
    notify(s,text,obj,p.home,reason~="Inherited")
    return text
end
function K.seal(s)
    local q=s.promise
    if not q then return false,"No promise in progress" end
    local p=C.getperson(s,q.maker)
    if not p then return false,"Choose a new maker" end
    if p.away then return false,"Wait for "..p.name.." to return" end
    local _,_,ready=K.progress(s)
    if not ready then return false,"Both tasks must be finished" end
    local story=K.story(s,q.skill,q.path)
    local ok,key,missing=C.can(s,story.cost)
    if not ok then return false,"Need "..missing.." more "..D.item[key].name:lower() end
    C.pay(s,story.cost,"keepsake")
    local r={skill=q.skill,path=q.path,began=q.began,pages={},past={},count=0}
    s.keepsakes=s.keepsakes or {}
    s.keepsakes[q.skill]=r
    s.promise=nil
    return true,hand(s,r,p,"Made here")
end
function K.choose(s,skill,id)
    local r=K.get(s,skill)
    local p=C.getperson(s,id)
    if not eligible(s,p,r) then return false,"Choose an available successor" end
    if not r then
        if not s.promise or s.promise.skill~=skill or s.promise.maker then return false,"No unfinished work" end
        s.promise.maker=id;s.promise.name=p.name;s.reassign=true
        C.log(s,p.name.." took up the unfinished "..K.books[skill].name:lower()..".",K.books[skill].icon)
        return true,"Work resumed"
    end
    if r.holder then
        r.heir=p.id
        C.log(s,p.name.." will inherit the "..K.books[skill].name:lower()..".",K.books[skill].icon)
        return true,"Heir named"
    end
    if r.heir then return false,"An heir is waiting" end
    return true,hand(s,r,p,"Chosen by the village")
end
function K.withdraw(s,skill)
    local r=K.get(s,skill)
    if not r or not r.heir then return false,"No named heir" end
    r.heir=nil
    return true,"Heir released"
end
function K.ready(s,skill)
    local r=K.get(s,skill)
    local heir=r and C.getperson(s,r.heir)
    if not heir then return false,"Name a younger heir" end
    local keeper=C.getperson(s,r.holder)
    local birthday=C.comes_of_age(heir)
    local day=max(birthday,keeper and r.since+K.term or 0)
    if heir.away or keeper and keeper.away then
        if not s.trip then return false,"Away on the trail" end
        if s.trip.due>=day then return false,"Home in "..C.units(s.trip.due-s.day,"day"),"trails" end
    end
    if s.day<day then
        local wait=C.units(day-s.day,"day")
        return false,day==birthday and "Age 12 in "..wait or "In "..wait
    end
    return true,"Pass it on"
end
function K.pass(s,skill)
    local ok,note=K.ready(s,skill)
    if not ok then return false,note end
    local r=K.get(s,skill)
    return true,hand(s,r,C.getperson(s,r.heir),"Given in person")
end
-- Family ties, rather than a matching surname, decide an unplanned succession.
local function successor(s,r,last)
    local best,score
    for _,p in ipairs(s.people) do
        local _,n=kin(last,p)
        if n and not p.away and not r.past[H.id(s,p)] and not K.place(s,p.id) then
            local value=n*10+(C.adult(s,p) and 50 or 0)+min(C.age(s,p),55)*.07
            if not best or value>score then best=p;score=value end
        end
    end
    return best and best.id
end
function K.reconcile(s)
    local q=s.promise
    if q and q.maker and not C.getperson(s,q.maker) then
        q.maker=nil
        local d=K.books[q.skill]
        notify(s,q.name.." left the "..d.name:lower().." unfinished.",d)
    end
    if not s.keepsakes then return end
    local living
    if s.day%96==0 then
        living={}
        for _,p in ipairs(s.people) do living[H.id(s,p)]=true end
    end
    for _,skill in ipairs(K.order) do
        local r=s.keepsakes[skill]
        if r then
            if living then
                for id in pairs(r.past) do if not living[id] then r.past[id]=nil end end
            end
            if r.heir and not C.getperson(s,r.heir) then r.heir=nil end
            if r.holder and not C.getperson(s,r.holder) then
                local last=r.pages[#r.pages]
                last.closed=s.day
                r.holder=nil
                r.heir=r.heir or successor(s,r,last)
                local young=C.getperson(s,r.heir)
                local obj=K.books[skill]
                if not young then notify(s,obj.name.." returned to the chest.",obj)
                elseif young.away or not C.adult(s,young) then notify(s,"The "..obj.name:lower().." waits for "..young.name..".",obj) end
            end
            if not r.holder and r.heir and K.ready(s,skill) then
                hand(s,r,C.getperson(s,r.heir),"Inherited")
            end
        end
    end
end
function K.day(s)
    if not s.promise and not s.keepsakes then return end
    K.reconcile(s)
    local q=s.promise
    if not q or not q.maker or q.ready then return end
    local p=C.getperson(s,q.maker)
    if q.path==1 and K.condition(s,p,q.skill) then q.days=q.days+1 end
    local _,_,done=K.progress(s)
    if done then
        q.ready=true
        notify(s,p.name.." is ready to finish the "..K.books[q.skill].name:lower()..".",K.books[q.skill],p.home)
    end
end
-- Rebuild only when jobs are assigned. The house is the centre of the
-- circle, so moving is a meaningful choice even after a handover.
function K.index(s)
    local m=s.map
    m.heirhomes=nil;m.heirjobs=nil;m.heircounts=nil
    if not s.keepsakes then return end
    local homes,jobs,counts={},{},{}
    for _,skill in ipairs(K.order) do
        local r=s.keepsakes[skill]
        local p=r and r.holder and C.getperson(s,r.holder)
        if p and not p.away and p.home>0 then
            local n=0
            if r.path==1 then
                for _,kind in ipairs(D.homes) do
                    for _,b in ipairs(m.bytype[kind] or {}) do
                        if W.within(p.home,b.k,K.homeRadius) then
                            local row=homes[b.k] or {}
                            row[skill]=true;homes[b.k]=row
                            n=n+(b.residents or 0)
                        end
                    end
                end
            else
                local rate=K.story(s,skill,r.path).boost
                for _,b in ipairs(s.buildings) do
                    if b.done and D.roles[b.type]==skill and W.within(p.home,b.k,K.workRadius) then
                        jobs[b.k]=1+rate/100
                        n=n+1
                    end
                end
            end
            counts[skill]=n
        end
    end
    m.heirhomes=homes;m.heirjobs=jobs;m.heircounts=counts
end
return K

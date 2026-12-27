-- A home is an address, not a position in the population list. Only settling,
-- displacement and the construction of new housing cause automatic moves.
local D=require("sim.data")
local W=require("sim.world")
local H={}
local warm={hall=1,cabin=2,house=3,rowhouse=4}
local function adult(s,p) return s.day-p.born>=1152 end
function H.id(s,p)
    return p.lineage or s.province.."-"..p.id
end
function H.face(s,p)
    if p.face then return p.face end
    local variant=math.floor(W.noise(s.seed,p.id,p.trait,13)*4)
    return p.outfit*2+variant%2+1+math.floor(variant/2)*12
end
function H.portrait(s,p)
    local age=p.age or math.floor((s.day-p.born)/96)
    local stage=age<13 and 1 or age<32 and 2 or age<57 and 3 or 4
    local face=p.face or (p.id and H.face(s,p))
    return face and ("portrait_"..face.."_"..stage)
end
function H.child(s,p,parent)
    p.parent=H.id(s,parent)
    p.parent_name=parent.name
    p.grandparent=parent.parent
    p.grandparent_name=parent.parent_name
    p.generation=(parent.generation or 1)+1
    p.family_skill=parent.calling or parent.skill
    p.origin=s.name
    parent.parented=s.day
    parent.children=(parent.children or 0)+1
end
function H.remember(s,p,cause)
    return {lineage=H.id(s,p),name=p.name,age=math.floor((s.day-p.born)/96),day=s.day,cause=cause,face=H.face(s,p),
        generation=p.generation,parent=p.parent,parent_name=p.parent_name,grandparent=p.grandparent,grandparent_name=p.grandparent_name,
        skill=p.calling or p.skill,origin=p.origin or p.from or s.name}
end
local function vacancy(b)
    return D.building[b.type].beds-b.residents
end
local function settle(s,p,b)
    local old=s.map.build[p.home]
    if old and old.done and D.building[old.type].beds then old.residents=old.residents-1 end
    p.home=b.k;b.residents=b.residents+1
end
function H.group(s,p)
    local leader=p
    if p.parent and not adult(s,p) then
        for _,q in ipairs(s.people) do if H.id(s,q)==p.parent then leader=q;break end end
    end
    local list={leader}
    local family=H.id(s,leader)
    for _,q in ipairs(s.people) do if q.parent==family and not adult(s,q) then list[#list+1]=q end end
    return list
end
local function space(b,group)
    local need=0
    for _,p in ipairs(group) do if p.home~=b.k then need=need+1 end end
    return need
end
-- A newborn may be housed elsewhere while a parent keeps a fixed address.
-- A split household can release that pin or move together, never pin by mistake.
function H.shared_home(s,group)
    local b=s.map.build[group[1].home]
    local pinned=false
    for _,p in ipairs(group) do
        if b and p.home~=b.k then b=nil end
        if p.pinned then pinned=true end
    end
    return b,pinned
end
function H.pin(s,p,keep)
    if not p then return false,"Choose a resident" end
    local group=H.group(s,p)
    local b=H.shared_home(s,group)
    if keep and not (b and b.done and D.building[b.type].beds) then return false,"Choose a home for everyone first" end
    for _,q in ipairs(group) do q.pinned=keep and b.k or nil end
    return true,keep and "Home pinned" or "May move into new warmer homes"
end
function H.addresses(s,p)
    local group=H.group(s,p)
    local list={}
    for _,kind in ipairs(D.homes) do
        for _,b in ipairs(s.map.bytype[kind] or {}) do
            local n=space(b,group)
            if n>0 and vacancy(b)>=n then
                local site=group[1].job and math.abs(group[1].job) or W.center
                list[#list+1]={home=b,room=vacancy(b),distance=W.distance(site,b.k)}
            end
        end
    end
    table.sort(list,function(a,b)
        return a.distance<b.distance or a.distance==b.distance and a.home.k<b.home.k
    end)
    return list,group
end
function H.move(s,p,k)
    local b=s.map.build[k]
    if not p or not b or not b.done or not D.building[b.type].beds then return false,"Choose a home" end
    local group=H.group(s,p)
    if vacancy(b)<space(b,group) then return false,"Not enough beds" end
    for _,q in ipairs(group) do settle(s,q,b);q.pinned=k end
    s.reassign=true
    return true,"Moved to "..D.building[b.type].name:lower()
end
function H.arrange(s,new)
    local homes,byname={},{}
    for _,id in ipairs(D.homes) do
        for _,b in ipairs(s.map.bytype[id] or {}) do
            b.residents=0
            homes[#homes+1]=b
        end
    end
    local unplaced={}
    for _,p in ipairs(s.people) do
        -- Previously the building supplying a load could overwrite a migrant's
        -- place of departure. Keep the two facts separate, even mid-delivery.
        if type(p.from)=="number" then p.loadsite=p.from;p.from=nil end
        if p.arrival and not p.from and p.origin~=s.name then p.from=p.origin end
        p.lineage=H.id(s,p);p.face=H.face(s,p)
        byname[p.lineage]=p
        local home=s.map.build[p.home]
        if home and home.done and D.building[home.type].beds and vacancy(home)>0 then
            home.residents=home.residents+1
        else
            p.home=0;p.pinned=nil
            unplaced[#unplaced+1]=p
        end
    end
    local function available(near,group,level)
        local best,score
        for _,b in ipairs(homes) do
            -- Compare distances only among homes the family can move into.
            -- A sibling already at the address keeps their bed.
            if (not level or warm[b.type]>=level) and vacancy(b)>0 and
                (not group or vacancy(b)>=space(b,group)) then
                if not near then return b end
                local d=W.distance(b.k,near)
                if not best or d<score then best=b;score=d end
            end
        end
        return best
    end
    local function assign(p)
        if p.home~=0 then return end
        local parent=p.parent and byname[p.parent]
        if parent and not adult(s,p) then
            local old=s.map.build[parent.home]
            if old and vacancy(old)>0 then settle(s,p,old);return end
            if not parent.pinned then
                local group=H.group(s,parent)
                local dest=available(old and old.k,group,old and warm[old.type])
                if dest then
                    for _,q in ipairs(group) do settle(s,q,dest) end
                    return
                end
            end
        end
        local b=available(parent and parent.home~=0 and parent.home or nil)
        if b then settle(s,p,b) end
    end
    -- Keep the youngest sheltered when there are fewer beds than people.
    for _,p in ipairs(unplaced) do if not adult(s,p) then assign(p) end end
    for _,p in ipairs(unplaced) do assign(p) end
    if not new or not warm[new.type] or vacancy(new)==0 then return end
    local function move_family(parent)
        local group=H.group(s,parent)
        if vacancy(new)>=space(new,group) then
            for _,q in ipairs(group) do settle(s,q,new) end
        end
    end
    -- Reunite families in a home at least as warm as the parent's.
    for _,p in ipairs(s.people) do
        local parent=p.parent and byname[p.parent]
        if parent and not adult(s,p) and not p.pinned and p.home~=parent.home then
            local home=s.map.build[parent.home]
            if home and vacancy(home)>0 then
                settle(s,p,home)
            elseif home and warm[home.type]<=warm[new.type] and not parent.pinned and vacancy(new)>0 then
                move_family(parent)
            end
        end
    end
    -- Offer the remaining beds to the coldest homes first.
    for level=1,warm[new.type]-1 do
        if vacancy(new)==0 then return end
        for _,p in ipairs(s.people) do
            local old=s.map.build[p.home]
            if old and warm[old.type]==level and not p.pinned and adult(s,p) then
                move_family(p)
                if vacancy(new)==0 then return end
            end
        end
    end
end
-- All cross-town links use the persistent id the person first received. No
-- mutable references to a neighbour's archive are kept in the active save.
function H.relatives(s,p)
    local rows={}
    local id=H.id(s,p)
    local parent,grand
    local function match(t,q)
        local key=q.lineage or (q.id and H.id(t,q))
        if not key or key==id then return end
        local label,rank
        if key==p.parent then label="Parent";rank=1;parent=true
        elseif key==p.grandparent then label="Grandparent";rank=2;grand=true
        elseif q.parent==id then label="Child";rank=3
        elseif p.parent and q.parent==p.parent then label="Sibling";rank=4
        elseif q.grandparent==id then label="Grandchild";rank=5
        else return end
        rows[#rows+1]={role=label,rank=rank,p=q,place=t.name,province=t.province,age=q.age or math.floor((t.day-q.born)/96),face=H.portrait(t,q)}
    end
    local function find(t)
        for _,q in ipairs(t.people) do match(t,q) end
        for _,q in ipairs(t.memorial or {}) do match(t,q) end
    end
    find(s)
    for _,t in pairs(s.archives) do find(t) end
    local function past(name,role,rank)
        rows[#rows+1]={role=role,rank=rank,p={name=name},age=0}
    end
    if p.parent_name and not parent then past(p.parent_name,"Parent",1) end
    if p.grandparent_name and not grand then past(p.grandparent_name,"Grandparent",2) end
    table.sort(rows,function(a,b)
        if a.rank~=b.rank then return a.rank<b.rank end
        if a.age~=b.age then return a.age>b.age end
        return a.p.name<b.p.name
    end)
    return rows
end
return H

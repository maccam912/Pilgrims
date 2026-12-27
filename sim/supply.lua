-- The recipe book and the live workshops share one catalogue. Building ids are
-- kept separate from stock ids (in particular the fishing pier and its catch).
local D=require("sim.data")
local C=require("sim.core")
local W=require("sim.world")
local V=require("sim.wards")
local Crops=require("sim.crops")
local Q={sources={},users={}}
local min,max,ceil=math.min,math.max,math.ceil
local function add(id,kind,n,harvest)
    local t=Q.sources[id] or {}
    t[#t+1]={kind=kind,number=n,harvest=harvest,index=#t+1,id=id}
    Q.sources[id]=t
end
local function uses(id,kind)
    local a=Q.users[id] or {}
    if a[#a]~=kind then a[#a+1]=kind end
    Q.users[id]=a
end
for _,g in ipairs(D.build_groups) do
    for _,kind in ipairs(g.ids) do
        if kind=="field" then
            for _,id in ipairs({"roots","grain","flax"}) do add(id,kind,1,true) end
        elseif kind=="orchard" then add("apple",kind,1,true)
        else
            for i,r in ipairs(D.building[kind].recipes or {}) do
                for id in pairs(r.out) do add(id,kind,i) end
                for id in pairs(r.need) do uses(id,kind) end
            end
        end
    end
end
uses("grain","fold")
-- These are recalculated from current stock, temperature and service cover.
-- Do not write a temporary ingredient choice back to the player's switch.
function Q.recipe(s,b,n)
    local d=D.building[b.type]
    if not d.recipes then return end
    n=n or b.recipe
    local r=d.recipes[n]
    if b.type=="smith" and n==3 and C.spare(s,"coal")>=2 then r=d.recipes[2] end
    if b.type=="smoke" and n==1 and C.spare(s,"meat")>C.spare(s,"fish") then r=d.recipes[3] end
    if b.type=="fold" and C.season(s)==4 and (not b.k or V.power(s,b.k,"grange",2)==0) then
        return {label="Winter feed",need={grain=1},out=r.out,days=r.days}
    end
    return r
end
function Q.matches(b,route)
    if b.type~=route.kind then return false end
    if b.type=="field" then return b.crop==route.id end
    return b.recipe==route.number
end
function Q.first(s,b)
    if not b then return end
    if b.type=="field" then return b.crop end
    if b.type=="orchard" then return "apple" end
    local r=Q.recipe(s,b)
    if not r then return end
    local best,which=-1
    for _,id in ipairs(D.stock_order) do
        if r.out[id] and r.out[id]>best then which=id;best=r.out[id] end
    end
    return which
end
function Q.tree_options(s,b)
    local trees,empty={},{}
    local t=s.map.tiles[b.k]
    W.near(s,b.k,4,function(q)
        if q.far==t.far and not q.wet and not q.site and not s.map.build[q.k] and not s.map.queue[q.k] and not s.roads[q.k] then
            if q.kind=="tree" then trees[#trees+1]=q.k
            elseif not q.kind then
                -- Leave worn lanes and ground marked Keep clear open.
                local marks=s.tracks[q.k] or 0
                if marks>=0 and marks<W.faint_marks then empty[#empty+1]=q.k end
            end
        end
    end)
    return trees,empty
end
function Q.field_status(s,b)
    local day=s.day%96
    if day>=72 then return "Winter rest" end
    if b.harvest>=1 then return "Harvest complete" end
    if b.type=="orchard" then
        if day<24 then return "Tend in summer" end
        if day<48 and b.care>=9 then return "Ripens in autumn" end
        return nil
    end
    if b.sown<1 and day>=36 then return "Missed sowing season" end
    if b.growth<1 and b.sown>=1 then return "Growing" end
end
function Q.weather_wait(s,b)
    local id=b.type
    local season=C.season(s)
    if id=="saltpan" and b.recipe==1 and (s.temp<=7 or s.weather==1) then return "Needs warm, dry days" end
    if id=="garden" and (season==1 or season==4) then return "Flowers in summer" end
    if season==4 and (id=="gather" or id=="hives" or id=="healer") then return "Winter rest" end
    if id=="hives" and s.temp<6 then return "Bees are resting" end
end
function Q.fuel_reserved(s,r)
    return r.need.firewood and s.stock.firewood-r.need.firewood<s.policy.reserve and s.temp<9
end
local function route_score(s,r,b)
    if not b then
        local tech=D.building[r.kind].tech
        return tech and not s.tech[tech] and -3 or -1
    end
    if not Q.matches(b,r) then return 0 end
    if b.want==0 then return 1 end
    -- Guild planning precedes assignment. Check the site itself, since the
    -- last shift's wait, staff and guild targets may all be out of date.
    local score=min(3,b.want)+(b.priority and 1 or 0)
    local idle=r.harvest and Q.field_status(s,b) or Q.weather_wait(s,b)
    if b.type=="forester" then
        local trees=Q.tree_options(s,b)
        idle=#trees==0
    end
    -- A dormant source still beats a paused post or a change of recipe.
    if idle then return 1+score end
    local v=Q.recipe(s,b)
    if v and (Q.fuel_reserved(s,v) or not C.can(s,v.need,true)) then return 6+score end
    return 11+score
end
function Q.select(s,id,index,site)
    local rows=Q.sources[id]
    if not rows then return end
    local best,entry,example=-1e6
    for _,r in ipairs(rows) do
        if not index or r.index==index then
            local value=route_score(s,r)
            if value>best then best=value;entry=r end
            for _,b in ipairs(s.map.bytype[r.kind] or {}) do
                if site==b.k and Q.matches(b,r) then return r,b end
                value=route_score(s,r,b)
                if value>best then best=value;entry=r;example=b end
            end
        end
    end
    return entry,example
end
function Q.details(s,id,index,site)
    local r,b=Q.select(s,id,index,site)
    if not r then return end
    local d=D.building[r.kind]
    local rec
    if not r.harvest then rec=Q.recipe(s,b or {type=r.kind},r.number) end
    local info={route=r,example=b,kind=r.kind,number=r.number,id=id,building=d,
        recipe=rec,output=rec and rec.out[id],label=rec and d.recipes[r.number].label or D.item[id].name,
        inputs={},sites={},staff=0,want=0,matching=0,started=0}
    for _,key in ipairs(D.stock_order) do
        local n=rec and rec.need[key]
        if n then
            local keep=C.reserve(s,key)
            local available=C.spare(s,key)
            local home=key=="firewood" and s.temp<9 and s.policy.reserve or 0
            local free=max(0,min(available,s.stock[key]-home))
            info.inputs[#info.inputs+1]={id=key,need=n,free=free,keep=keep,home=home,missing=max(0,ceil(n-free-1e-6)),
                cargo=s.map.cargo[key] or 0}
        end
    end
    -- A second pass puts alternates below the currently matching works. Stable
    -- spatial order keeps the +/- buttons under the same finger during edits.
    for i=1,2 do
        for _,v in ipairs(s.map.bytype[r.kind] or {}) do
            if Q.matches(v,r)==(i==1) then
                info.sites[#info.sites+1]=v
                if i==1 then
                    info.matching=info.matching+1
                    info.staff=info.staff+v.staff
                    info.want=info.want+v.want
                end
            end
        end
    end
    for _,v in ipairs(s.buildings) do
        if not v.done and v.type==r.kind then info.started=info.started+1 end
    end
    return info
end
function Q.use(s,k,id,index)
    local r=Q.sources[id] and Q.sources[id][index]
    local b=s.map.build[k]
    if not r or not b or not b.done or b.type~=r.kind then return false,"Choose a working site" end
    if b.type=="field" then
        return Crops.choose(s,b,id)
    end
    if not D.building[r.kind].recipes then return false,"This crop is permanent" end
    b.recipe=r.number
    s.reassign=true
    return true,D.building[r.kind].recipes[r.number].label
end
-- A single, live explanation for a link in the diagram. Detailed information
-- remains one tap away. Respect the same manual floors and cargo as the workers.
function Q.status(s,id,work)
    local r,b=Q.select(s,id)
    if not r then return "Trade at the pass" end
    if not b then
        for _,v in ipairs(s.buildings) do
            if v.type==r.kind then return "Under construction" end
        end
        local tech=D.building[r.kind].tech
        if tech and not s.tech[tech] then return "Learn "..D.tech[tech].name end
        return "Build "..D.building[r.kind].name:lower()
    end
    if not Q.matches(b,r) then
        if b.type=="field" and b.next_crop==id then return "Next spring" end
        return "Change recipe"
    end
    local reason=work.block(s,b,id)
    if reason then return reason end
    if b.staff<1 then return "Needs workers" end
    return D.building[b.type].name.." working",true
end
-- Only show consumers with a post and a recipe using this input today.
function Q.consumers(s,id)
    local list={}
    for _,kind in ipairs(Q.users[id] or {}) do
        for _,b in ipairs(s.map.bytype[kind] or {}) do
            local r=Q.recipe(s,b)
            if b.want>0 and r and r.need[id] then
                list[#list+1]={site=b,output=Q.first(s,b)}
                break
            end
        end
    end
    return list
end
return Q

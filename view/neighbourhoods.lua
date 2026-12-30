local N=require("sim.neighbourhoods")
local D=require("sim.data")
local B=require("view.widgets")
local Draw=require("view.draw")
local M={}

function M.applies(id)
    return N.homes[id] or N.partners[id]~=nil
end

function M.hint(id)
    local range=" within "..N.radius.." tiles"
    if N.homes[id] then
        return "Save "..N.fuel.."% fuel per cabin, house or terrace"..range.."   ·   Up to "..2*N.fuel.."%"
    end
    local pair=N.partners[id]
    if pair then
        return D.building[pair[1]].name.." or "..D.building[pair[2]].name..range..
            "   ·   "..N.work.."% faster with one, "..2*N.work.."% with both"
    end
end

local function effect(id,n,first,second)
    if N.homes[id] then
        return first..(first==1 and " nearby home" or " nearby homes").."   ·   "..n.."% less fuel"
    end
    local pair=N.partners[id]
    local a,b=D.building[pair[1]].name,D.building[pair[2]].name
    return (first and second and a.." + "..b or first and a or b).."   ·   "..n.."% faster"
end

local function diamonds(u,x,y,z,count)
    for dot=1,count do
        local px=x+(dot-(count+1)*.5)*21*z
        u:box("lozenge",px,y,22*z,16*z,"73370F")
        u:box("lozenge",px,y,16*z,10*z,"FFDC73")
    end
end

local function marks(id,n)
    return n/(N.homes[id] and N.fuel or N.work)
end

function M.tile(u,s,id,k,x,y,z)
    local n=N.bonus(s,id,k,true)
    if n==0 then return end
    local count=marks(id,n)
    u:box("lozenge",x,y,140*z,70*z,"FFD05C",count==1 and .3 or .49)
    -- At the widest zoom, use just the two shades of gold.
    if z>=.8 then diamonds(u,x,y+17*z,z,count) end
    return true
end

-- The top of the map is free while choosing a site. Leave the survey,
-- recipe, route warnings and material shortages together on the bottom bar.
function M.preview(u,s,id,k)
    if not M.applies(id) then return end
    local n,first,second=N.bonus(s,id,k,true)
    local label
    if n>0 then label="Once built   ·   "..effect(id,n,first,second)
    elseif not k then label=M.hint(id)
    elseif N.homes[id] then label="Normal fuel use   ·   Group homes within "..N.radius.." tiles to save fuel"
    else
        local pair=N.partners[id]
        label="Normal pace   ·   Try within "..N.radius.." tiles of "..D.building[pair[1]].name.." or "..D.building[pair[2]].name
    end
    local x,y=u.w/2,u.top+111
    local show=not k or n>0
    local w=math.min(u.w-2*u.pad,Draw.width(label,21,"bold")+(show and 96 or 56))
    B.card(u,x,y,w,52,n>0 and B.leaf or B.ink,B.brass,.97,11)
    if show then diamonds(u,x-w/2+38,y,1,n>0 and marks(id,n) or 1) end
    u:text(label,x+(show and 20 or 0),y,21,n>0 and B.green or B.text,"bold",nil,w-(show and 80 or 40))
    u:hit("neighbourhood",x,y,w,52,"noop")
end

function M.inspector(u,s,b,x,y,w)
    local n,first,second=N.bonus(s,b.type,b.k,not b.done)
    local label
    if n>0 then
        label=effect(b.type,n,first,second)
        if not b.done then label="Once built   ·   "..label end
    elseif N.homes[b.type] then
        label="Save "..N.fuel.."% fuel per home within "..N.radius.." tiles"
    else
        local pair=N.partners[b.type]
        label=N.work.."% faster near "..D.building[pair[1]].name.." or "..D.building[pair[2]].name
    end
    B.card(u,x,y,w,39,n>0 and B.leaf or B.base,B.edge)
    u:text(label,x,y,20,n>0 and B.green or B.sub,"bold",nil,w-16)
end
return M

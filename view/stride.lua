-- A courier on cobbles can take several turns in one simulation tick.
-- Trace those exact tiles without copying paths or running another search.
local W=require("sim.world")
local abs,floor,min,max=math.abs,math.floor,math.min,math.max
local M={}

local function length(dx,dy)
    return math.sqrt(dx*dx+dy*dy)
end
function M.sample(s,p,f)
    local x,y=W.position(s,p)
    local px,py=p.px or x,p.py or y
    local dx,dy=x-px,y-py
    local from,path=p.stepFrom,p.path
    -- Also covers the first frame after loading an earlier save.
    if not from or not path or not p.at or from==p.k and (dx==0 or dy==0) then
        return px+dx*f,py+dy*f,dx,dy,p.at
    end

    -- The origin is omitted from a fresh path. Otherwise it is at most
    -- this tick's travel behind the cursor.
    local first=p.at
    while first>1 and path[first-1]~=from do first=first-1 end
    local ox,oy=W.xy(from)
    local kx,ky=W.xy(p.k)
    local finish=length(x-kx,y-ky)
    local start=length(px-ox,py-oy)
    if start>0 and path[first] then
        local nx,ny=W.xy(path[first])
        -- On reassignment retrace the old edge to the turn, including
        -- changes from a diagonal to one of its two neighbouring axes.
        if (nx-ox)*(px-ox)+(ny-oy)*(py-oy)<=0 or
            abs((nx-ox)*(py-oy)-(ny-oy)*(px-ox))>1e-6 then start=-start end
    end
    local ax,ay=ox,oy
    for i=first,p.at-1 do
        local nx,ny=W.xy(path[i])
        finish=finish+length(nx-ax,ny-ay)
        ax,ay=nx,ny
    end
    local pos=start+(finish-start)*f
    if pos<0 then
        return ox+(ox-px)*pos/(-start),oy+(oy-py)*pos/(-start),ox-px,oy-py,first
    end
    for i=first,min(p.at,#path) do
        local nx,ny=W.xy(path[i])
        local d=length(nx-ox,ny-oy)
        if pos<d or i==#path or i==p.at then
            local t=min(1,pos/d)
            return ox+(nx-ox)*t,oy+(ny-oy)*t,nx-ox,ny-oy,i
        end
        pos=pos-d
        ox,oy=nx,ny
    end
    return x,y,dx,dy,p.at
end

-- Use the front corner of each occupied plot. Consecutive plots then
-- form a narrow lane along either axis. Stay between the bridge rails.
local function stance(s,x,y,lane)
    local m=s.map
    local k=W.key(x,y)
    local t=m.tiles[k]
    if not t then return x,y end
    if m.bridges[k] then return x,y+lane end
    local u,v=x+lane+.07,y-lane+.101
    if m.build[k] then u=x+.45+lane;v=y+.45-lane end
    if t.shore<1.75 then
        if t.bank and (m.bridges[k+1] or m.bridges[k-1]) then
            u=x;v=y+lane
        else
            v=min(v,y+.37)
        end
        local center,width=W.river(s,v)
        if t.far then u=max(u,center+width+.06)
        else u=min(u,center-width-.06) end
    end
    return u,v
end
function M.view(a,s,p)
    local x,y,dx,dy=M.sample(s,p,min(1,a.part or 1))
    -- Use the actual two corners on the rising diagonal.
    local ix,iy=floor(x),dy*dx<0 and math.ceil(y) or floor(y)
    local lane=((p.id*147)%19-9)*.015
    local u,v=stance(s,ix,iy,lane)
    if ix~=x or iy~=y then
        local nx,ny=stance(s,math.ceil(x),dy*dx<0 and floor(y) or math.ceil(y),lane)
        local f=max(x-ix,abs(y-iy))
        u=u+(nx-u)*f
        v=v+(ny-v)*f
    end
    return u,v,dx,dy,abs(dx)+abs(dy)>.004
end
-- Show the next turns while following a resident. Keep the dots fixed
-- to the ground as the walker passes them, including on a fast corner.
function M.trail(a,p,project)
    local path=p.path
    if not path or not p.at or p.replan or not p.to then return end
    local s,u=a.s,a.ui
    local x,y,_,_,i=M.sample(s,p,min(1,a.part or 1))
    if not i or not path[i] then return end
    local first=i
    local rest=max(abs(x-s.map.tiles[path[i]].x),abs(y-s.map.tiles[path[i]].y))
    if rest<.001 then first=first+1 end
    if first>#path then return end
    local lane=((p.id*147)%19-9)*.015
    local z=min(1.38,max(.81,a.camera.z))
    for j=first,min(first+7,#path) do
        local dest=s.map.tiles[path[j]]
        local cx,cy=project(a,stance(s,dest.x,dest.y,lane))
        local start=s.map.tiles[path[j-1] or p.stepFrom]
        local alpha=min(1,(first+8-j)*.22)
        if start then
            local sx,sy=project(a,stance(s,start.x,start.y,lane))
            for part=1,3 do
                if j~=i or part/3>1-rest+.13 then
                    local px,py=sx+(cx-sx)*part/3,sy+(cy-sy)*part/3
                    local d=part==3 and 13*z or 8*z
                    u:box("lozenge",px,py,d+4,d*.56+4,"46230E",.82*alpha)
                    u:box("lozenge",px,py,d,d*.56,"FFE9A0",alpha)
                end
            end
        end
    end
    return {k=p.to,count=#path-first+1}
end
return M

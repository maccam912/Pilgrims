-- Tracks and shoals are visual, like chimney smoke. No simulation draws
-- random numbers for the camera, and no creature needs room in a save.
local W=require("sim.world")
local M={}
local abs,min,max,floor,sin,cos=math.abs,math.min,math.max,math.floor,math.sin,math.cos
local span=11
local function clear(s,t)
    return t and not t.kind and not t.wet and not t.site and not s.roads[t.k] and
        not s.map.build[t.k] and not s.map.queue[t.k]
end
local function crossing(s,ix,iy)
    local m=s.map
    m.runs=m.runs or {}
    local id=ix*40+iy
    local r=m.runs[id]
    if r and r.revision==m.revision then return r end
    if r and r.t then
        local kept=true
        for i=0,r.length do
            if not clear(s,m.tiles[r.t.k+i*(r.dx+r.dy*W.N)]) then kept=false;break end
        end
        if kept then
            local n=0
            W.near(s,r.t.k,2,function(t) if t.kind=="tree" then n=n+1 end end)
            if n>=3 then
                r.rich=n>=6;r.revision=m.revision
                return r
            end
        end
    end
    r={revision=m.revision}
    m.runs[id]=r
    local best=4
    local x0=ix*span;local y0=iy*span
    local seed=s.seed
    for j=1,24 do
        local x=x0+floor(W.noise(seed,ix,iy,421+j)*span)
        local y=y0+floor(W.noise(seed,ix,iy,481+j)*span)
        local start=m.tiles[W.key(x,y)]
        if clear(s,start) then
            local step=j%2==0 and 1 or W.N
            local length=0
            local edge=step==1 and (x0+span-1-x) or (y0+span-1-y)
            while length<min(3,edge) and clear(s,m.tiles[start.k+(length+1)*step]) do length=length+1 end
            if length>=1 then
                local count=0
                W.near(s,start.k,2,function(q)
                    if q.kind=="tree" then count=count+1 end
                end)
                local rank=count+length*.571
                if rank>best then
                    best=rank
                    r.t=start;r.dx=step==1 and 1 or 0;r.dy=1-r.dx
                    r.length=length;r.rich=count>=6
                end
            end
        end
    end
    return r
end
local function add(a,project,rows,x,y,id,scale,flip,radius,wake,alpha)
    local u,z=a.ui,a.camera.z
    local sx,sy=project(a,x,y)
    if sx< -125 or sx>u.w+125 or sy< -90 or sy>u.h+165 then return end
    local row=rows[floor(x+y+.15)]
    if not row then return end
    row[#row+1]={sx,sy,id,z*scale,flip,false,x+y,radius,wake,alpha}
end
local function deer(a,r,rows,project,time)
    local s=a.s
    local t=r.t
    if not t or not clear(s,t) then return end
    if s.map.era and (s.map.era.hunt or 1)<.75 and t.flavor>.24 then return end
    local spring=s.day%96<45
    local n=r.rich and (spring and 3 or 2) or 1
    local length=r.length-(r.rich and .45 or 0)
    local walk=length*3
    local wait=4+t.flavor*5
    local cycle=walk+wait
    for i=1,n do
        local phase=(time+t.alt*43-i*.276)%(cycle*2)
        local back=phase>=cycle
        local dt=phase%cycle
        local pos=min(length,dt/3)
        if back then pos=length-pos end
        local across=i==1 and -.268 or i==2 and .029 or .296
        if r.rich then pos=pos+.223+(i==1 and .432 or i==2 and 0 or -.393) end
        local x,y=t.x+pos*r.dx+across*r.dy,t.y+pos*r.dy+across*r.dx
        local pose
        if dt<walk then
            pose=floor(dt*8)%8
        else
            local age=dt-walk
            local grazing=min(1,age*1.78,(wait-age)*2.6)
            if i==1 and length>1 and not back then grazing=grazing*max(0,cos(age*1.52)) end
            pose=grazing<.2 and 2 or 7+floor(4*grazing+.41)
        end
        local buck=i==1 and (r.rich or t.alt>.5)
        local id="herd"..(buck and 1 or 0)..(back and 1 or 0)..pose
        add(a,project,rows,x,y,id,i==3 and .676 or buck and 1 or .887,(back and r.dx==1 or not back and r.dy==1),43)
    end
end
-- A single river crosses the map. Depth-sort actors between the banks. The
-- hull travels under bridges, and colour dissolves before the plank deck.
local function afloat(a,project,rows,y,offset,id,scale,width,time)
    local s=a.s
    if abs(y)>W.R-1 then return end
    local x,bank=W.river(s,y)
    x=x+offset*bank
    local fade=1
    for i=floor(y-1),math.ceil(y+1) do
        if s.map.bridges[W.key(floor(W.river(s,i)+.5),i)] then
            fade=min(fade,max(0,(abs(y-i)-.579)*1.912))
        end
    end
    if fade>0 then add(a,project,rows,x,y,id,scale,false,width,time,fade) end
end
local function river(a,project,rows,time,ymin,ymax)
    local s=a.s
    local ys={}
    local winter=s.day%96>=72
    if not winter then
        for _,b in ipairs(s.map.bytype.bridge or {}) do
            local y=s.map.tiles[b.k].y
            ys[y-1]=true;ys[y]=true;ys[y+1]=true
        end
        local boats=s.map.skiffs or {}
        s.map.skiffs=boats
        for _,b in ipairs(s.map.bytype.fish or {}) do
            local bank=s.map.tiles[b.k]
            local y=bank.y
            if b.want>0 and not (ys[y-1] or ys[y] or ys[y+1]) then
                ys[y]=true
                if y>=ymin-3 and y<=ymax+3 then
                    local state=boats[b.k] or {last=time,t=bank.alt*43}
                    boats[b.k]=state
                    local fishing=b.staff>0 and not b.wait
                    if fishing then state.t=state.t+1.14*(time-state.last) end
                    state.last=time
                    local pulse=state.t
                    local o=bank.far and 1 or -1
                    -- Keep the boat in the water between shifts. Stock targets
                    -- can close and reopen a pier several times in a single day.
                    local inland=.5-.5*cos(pulse*.218)
                    local position=y+sin(pulse*.218)*.88
                    local pose=fishing and inland<.68 and floor(pulse*6.58)%8 or 2
                    afloat(a,project,rows,position,o*(.39-.51*inland),"skiff"..pose,1,61,pulse)
                end
            end
        end
    end
    if W.active(s,nil,"port") and s.temp> -15 then
        local start=(time*.617+s.seed)%37
        for i=-2,2 do
            local y=start+i*37
            if y>=ymin and y<=ymax then
                afloat(a,project,rows,y,-.48,"lighter",1.274,64,time*2.37)
            end
        end
    end
    if not winter and s.temp>0 then
        local start=(time*.248+s.seed%17)%24
        for i=-3,3 do
            local y=start+i*24
            local group=s.day%96<44 and 5 or 2
            if y>=ymin and y<=ymax+2 then
                for j=1,group do
                    local id=j==1 and "duck0" or j==2 and "duck1" or "duck2"
                    afloat(a,project,rows,y-j*.211,.572+.101*sin(j*4.7+time*.817),id,j<=2 and 1.087 or .732,19,time*1.31+j*.71)
                end
            end
        end
    end
end
function M.draw(a,rows,project)
    local c,u=a.camera,a.ui
    if a.cutaway or c.z<.68 or a.tool then return end
    local time=a.scenery or 0
    local ux,uy=c.x/144,c.y/72
    local x,y=ux+uy,uy-ux
    local half=u.w/c.z/288+u.h/c.z/144+3
    for ix=floor((x-half-3)/span),floor((x+half)/span) do
        for iy=floor((y-half-3)/span),floor((y+half)/span) do
            deer(a,crossing(a.s,ix,iy),rows,project,time)
        end
    end
    if abs(x-5)<half+23 then river(a,project,rows,time,y-half,y+half) end
end
function M.wake(u,x,y,z,width,time,alpha)
    local w=z*width
    u:box("shadow",x,y,w*1.46,w*.44,"12434E",.61*alpha,nil,26)
    for i=1,3 do
        local f=(time*.593+i/3)%1
        local v=.225+f*.25
        u:box("beam",x+w*(f*.61+.133),y-w*(f*.375-v*.4),w*.41,w*.04,"D0F8DF",(1-f)*.856*alpha,nil,17)
        u:box("beam",x+w*(f*.51-.2),y-w*(f*.467+v*.66),w*.332,w*.039,"C1F3E8",(1-f)*.841*alpha,nil,36)
    end
end
return M

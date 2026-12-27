-- Tracks and shoals are visual, like chimney smoke. No simulation draws
-- random numbers for the camera, and no creature needs room in a save.
local W=require("sim.world")
local River=require("view.riverfront")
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
-- A new building index also means a new set of bridge decks and jetties.
-- Keep their geometry out of saves and out of the per-frame drawing loop.
local function channel(s)
    local m=s.map
    local c=m.channel
    if c and c.build==m.build then return c end
    -- At the ends of the map, turn the skiffs back into the valley.
    c={build=m.build,bridge={[-W.R]=true,[W.R]=true},near={},far={}}
    m.channel=c
    for _,b in ipairs(s.buildings) do
        if b.type=="bridge" then
            c.bridge[m.tiles[b.k].y]=true
        elseif b.type=="fish" and b.done then
            local t=m.tiles[b.k]
            local _,offset=River.jetty(s,t)
            if offset then
                -- The jetty centre is halfway from the shed's edge to its tip.
                local bank=t.far and c.far or c.near
                bank[t.y]=t.x+2*offset+(t.far and .35 or -.35)
            end
        end
    end
    return c
end
local function smooth(t)
    t=max(0,min(1,t))
    return t*t*(3-2*t)
end
-- Hulls are fixed to the isometric axes. Check both ends on a bend,
-- and start moving out around the head of a jetty before reaching it.
local function course(s,c,x,y,scale)
    local length=.425*scale
    local bow,bw=W.river(s,y+length)
    local stern,sw=W.river(s,y-length)
    local left=max(bow-bw,stern-sw)+.115
    local right=min(bow+bw,stern+sw)-.115
    local reach=length+.19
    for i=floor(y)-1,floor(y)+2 do
        local near,far=c.near[i],c.far[i]
        if near or far then
            local mix=smooth(1+(reach-abs(y-i))/.86)
            local gap=.17*scale
            if near then left=left+mix*max(0,near+gap-left) end
            if far then right=right+mix*min(0,far-gap-right) end
        end
    end
    -- A jetty can span the remaining gap on a hairpin. Fade behind it.
    return max(left,min(right,x)),smooth((right-left)*5)
end
local function afloat(a,project,rows,y,offset,id,scale,width,time)
    local s=a.s
    if abs(y)>W.R-1 then return end
    local c=channel(s)
    local x,bank=W.river(s,y)
    x=x+offset*bank
    local fade=1
    local clearance=.579
    if id=="lighter" or id:sub(1,5)=="skiff" then
        clearance=.25+.425*scale
        x,fade=course(s,c,x,y,scale)
    end
    for i=floor(y)-1,floor(y)+2 do
        if c.bridge[i] then
            fade=min(fade,max(0,(abs(y-i)-clearance)*2.28))
        end
    end
    if fade>0 then add(a,project,rows,x,y,id,scale,false,width,time,fade) end
end

local function free(bridge,occupied,y)
    return abs(y)<W.R and not bridge[y] and not (bridge[y-1] and bridge[y+1])
        and not (occupied[y-1] or occupied[y] or occupied[y+1])
end
local function skiffs(a,project,rows,time,ymin,ymax,start)
    local s=a.s
    local bridge=channel(s).bridge
    local occupied={}
    for _,b in ipairs(s.map.bytype.fish or {}) do
        if b.want>0 then
            local y=s.map.tiles[b.k].y
            if bridge[y] then y=free(bridge,occupied,y+1) and y+1 or y-1 end
            if free(bridge,occupied,y) then occupied[y]=b end
        end
    end
    local boats=s.map.skiffs or {}
    s.map.skiffs=boats
    for y,b in pairs(occupied) do
        if y>=ymin-3 and y<=ymax+3 then
            local bank=s.map.tiles[b.k]
            local state=boats[b.k]
            if not state or state.building~=b then
                state={building=b,last=time,t=bank.alt*43}
                boats[b.k]=state
            end
            -- Stock targets can close and reopen a pier several times a day.
            local fishing=b.staff>0 and not b.wait
            local dt=min(.25,max(0,time-state.last))
            if fishing then state.t=state.t+1.14*dt end
            state.last=time
            local pulse=state.t
            -- Shorten the loop beside a bridge or a neighbouring boat.
            local low=bridge[y-1] and .12 or occupied[y-2] and -.53 or -.88
            local high=bridge[y+1] and -.12 or occupied[y+2] and .53 or .88
            local position=y+low+(high-low)*(.5+.5*sin(pulse*.218))
            local inland=.5-.5*cos(pulse*.218)
            local lane=(bank.far and 1 or -1)*(.39-.51*inland)
            if start then
                -- Yield to the nearest passing barge, including at wraparound.
                local d=abs((position-start+18.5)%37-18.5)
                local mix=smooth((2.6-d)/1.6)
                lane=lane+(.54-lane)*mix
                position=position+(y+(low+high)*.5-position)*mix
            end
            -- Approach a changed berth or a newly opened freight lane gradually.
            local prev=state.y or position
            state.y=max(prev-dt*.45,min(prev+dt*.45,position))
            prev=state.lane or lane
            state.lane=max(prev-dt,min(prev+dt,lane))
            local pose=fishing and inland<.68 and floor(pulse*6.58)%8 or 2
            afloat(a,project,rows,state.y,state.lane,"skiff"..pose,1,61,pulse)
        end
    end
end
local function river(a,project,rows,time,ymin,ymax)
    local s=a.s
    local winter=s.day%96>=72
    local start=W.active(s,nil,"port") and s.temp> -15 and (time*.617+s.seed)%37
    if not winter then skiffs(a,project,rows,time,ymin,ymax,start) end
    if start then
        for i=-2,2 do
            local y=start+i*37
            if y>=ymin and y<=ymax then
                afloat(a,project,rows,y,-.61,"lighter",1.274,64,time*2.37)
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

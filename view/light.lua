-- Lamplight has its own slow presentation clock. Pausing the village freezes
-- the time of day. A season can pass in just 19.5 real seconds on fast forward.
local D=require("sim.data")
local W=require("sim.world")
local H=require("sim.hamlets")
local panes=require("view.windows")
local sin,cos,min,max,floor=math.sin,math.cos,math.min,math.max,math.floor
local M={period=156}
local colors={}
local function smooth(t)
    t=min(1,max(0,t));return t*t*(3-2*t)
end
function M.advance(a,dt)
    local c=a.camera
    if not a.page and a.speed>0 and not a.settings.still and a.settings.light==1 then
        c.skytime=((c.skytime or 0)+dt)%M.period
    end
end
function M.sky(a)
    local s=a.s
    local night=0
    if a.settings.light==3 then night=1
    elseif a.settings.light==1 and not a.settings.still then
        local hour=(a.camera.skytime or 0)/M.period
        local phase=.5+.5*cos((hour-.7)*math.pi*2)
        night=smooth((phase-.62)/.322)
    end
    -- Leave construction lines, routes and translucent survey markers clear.
    if a.tool or a.cutaway then night=night*.49 end
    local slot=floor(night*112+.5)
    if colors[slot] then return colors[slot] end
    night=slot/112
    local sunset=4*night*(1-night)
    local grade={r=min(1,1-.58*night+.265*sunset),g=1-.45*night+.044*sunset,
        b=1-.214*night-.233*sunset,shade=night,amber=sunset}
    colors[slot]=grade
    return grade
end
local function strength(s,b)
    local kind=b.type
    local d=D.building[kind]
    if d.beds then
        if (b.residents or 0)==0 then return 0 end
        return s.warm
    end
    if kind=="lamp" then return (b.until_day or 0)>s.day and 1 or 0 end
    if kind=="beacon" or d.monument then return 1 end
    if kind=="hamlet" then return H.houses(s,b)>=4 and .91 or .16 end
    if d.jobs==0 or (b.until_day or 0)>s.day then return .72 end
    if b.staff==0 or b.wait then return 0 end
    return b.lit and 1 or .7
end
M.strength=strength
function M.onroad(s,t)
    if not s.map.count.lamp or t.kind or t.wet or not s.roads[t.k] then return end
    if (t.x+2*t.y)%5~=0 then return end
    if W.active(s,t.k,"lamp") then return true end
    if W.service(s,t.k,"lamp") then return false end
end
local function flicker(a,k)
    if a.settings.still then return 1 end
    local t=a.ambient*2.86+k
    return .959+.027*sin(t)+.014*sin(3.2*t)
end
function M.panes(a,u,draw,b,id,x,y,z,opacity,lite)
    local key=panes[id]
    if not key then return end
    local s=a.s
    local grade=u.daylight
    local night=grade.shade
    local warmth=strength(s,b)
    local cold=warmth<.18
    if night==0 and not (cold and (D.building[b.type].beds or b.type=="lamp")) then return end
    local intensity=warmth*min(1,night*1.53)
    u.daylight=nil
    if cold then
        draw(u,key,x,y,z,false,"292D42",opacity*(.68+.24*night))
    else
        local power=intensity*flicker(a,b.k)
        draw(u,key,x,y,z,false,nil,power*opacity)
        if not lite and power>.35 and D.building[b.type].beds then
            u:box("glow",x-19*z,y+8*z,105*z,58*z,"FFA731",power*.47*opacity)
        end
    end
    u.daylight=grade
end
function M.post(a,u,draw,x,y,z,k,active,snow)
    local id=snow and "streetlamp_snow" or "streetlamp"
    local grade=u.daylight
    local power=active and grade.shade*flicker(a,k) or 0
    if power>0 then
        u.daylight=nil
        u:box("glow",x+8*z,y,143*z,81*z,"FFAE3A",power*.65)
        u.daylight=grade
    end
    u:box("shadow",x,y,19*z,10*z,"1E1920",.63)
    draw(u,id,x,y,z)
    u.daylight=nil
    if active then
        if power>0 then draw(u,panes[id],x,y,z,false,nil,power) end
    else draw(u,panes[id],x,y,z,false,"27283C",.86) end
    u.daylight=grade
end
return M

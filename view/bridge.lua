-- All positions come from the ordered wet tiles, regardless of where the
-- player touched the river. Landings stay free for other uses.
local W=require("sim.world")
local C=require("sim.core")
local M={}
local min,floor=math.min,math.floor

-- Pan just enough to show both landings above the Build bar.
function M.frame(a,k)
    local span=W.span(a.s,k)
    if not span or not W.allowed(a.s,"bridge",k) then return end
    local u,c=a.ui,a.camera
    local nx,ny=W.xy(span.near)
    local fx,fy=W.xy(span.far)
    local top,bottom=u.top+122,u.h-u.bottom-148
    local left,right=u.pad+121,u.w-u.pad-51
    local width=(fx-nx)*72
    local z=min(c.z,(bottom-top)/(width*.5),(right-left)/width)
    local x=C.clamp(c.x,(fx-fy)*72-(right-u.w*.5)/z,(nx-ny)*72-(left-u.w*.5)/z)
    local y=C.clamp(c.y,(fx+fy)*36-(bottom-u.h*.5)/z,(nx+ny)*36-(top-u.h*.5)/z)
    -- At the tips of the valley an otherwise valid framing can put the
    -- camera outside the playable diamond. The normal camera clamp would
    -- then push a landing under the controls. Centre on the crossing there.
    if math.abs(x)+2*math.abs(y)>144*(W.R-1) then
        x=(nx+fx-2*ny)*36
        y=(nx+fx+2*ny)*18
        z=min(z,(u.w-2*left)/width,(2*bottom-u.h)*2/width,
            (2*right-u.w)/width,(u.h-2*top)*2/width)
    end
    c.goal=nil;c.dx=0;c.dy=0
    if a.settings.still then c.x=x;c.y=y;c.z=z
    else c.goal={x,y,z} end
end

function M.section(s,b,k)
    local span=W.span(s,b.k)
    local i=k-span.near
    local laid=floor((1-b.remaining/b.work)*#span.tiles)
    if i<=laid then return "bridge" end
    if i==laid+1 then return "bridgeworks" end
    return "trestle"
end

-- The rendered shore is continuous and can fall between a tile centre
-- and its edge. Short timber aprons join the end boards to dry ground.
function M.apron(u,s,k,x,y,z,snow,image)
    local span=W.span(s,k)
    local function endpiece(dir)
        -- Fourteen boards per full tile. Add three at a time until the
        -- last board rests at least an eighth of a tile past the shore.
        local step=3/14
        local count=math.ceil((.625-s.map.tiles[k+dir].shore)/step)
        for i=1,count do
            local offset=dir*(.5+(i-.5)*step)
            image(u,snow and "apron_snow" or "apron",x+offset*72*z,y+offset*36*z,z)
        end
    end
    if k==span.near+1 then endpiece(-1) end
    if k==span.far-1 then endpiece(1) end
end

function M.preview(a,view,image)
    local s,u,z=a.s,a.ui,a.camera.z
    local span=W.span(s,a.sel)
    local snow=(s.snowpack or 0)>=.42
    for _,k in ipairs(span.tiles) do
        local x,y=view(a,W.xy(k))
        u:box("lozenge",x,y,144*z,72*z,"7BF0AC",.54)
        u:box("tileline",x,y,146*z,73*z,"F6FFC5",.98)
        M.apron(u,s,k,x,y,z,snow,image)
    end
    for _,k in ipairs(span.tiles) do
        local x,y=view(a,W.xy(k))
        image(u,snow and "bridge_snow" or "bridge",x,y,z,false,nil,.94)
    end
    for _,k in ipairs({span.near,span.far}) do
        local x,y=view(a,W.xy(k))
        u:box("tileline",x,y,144*z,72*z,"FFE8A7")
        u:box("coinback",x,y,44,44,"492B1C")
        if k==span.near then u:icon("tool_build",x,y,37)
        else u:icon("flag",x,y,28,"FFE3A1") end
    end
end
return M

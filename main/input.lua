local Valley=require("view.valley")
local M={}
local abs,max,min,sqrt,ceil=math.abs,math.max,math.min,math.sqrt,math.ceil
local function xy(a,act)
    return act.x/a.ui.sx,(720-act.y)/a.ui.sy
end
local function begin(a,x,y)
    if a.page then a.flash=0 end
    local hit=a.ui:pick(x,y)
    a.touch={x=x,y=y,px=x,py=y,time=a.time,key=hit and hit.key,hit=hit}
    a.camera.goal=nil;a.camera.dx=0;a.camera.dy=0
end
local function drag(a,x,y)
    local t=a.touch
    if not t then return end
    local dx,dy=x-t.x,y-t.y
    if not t.dragged and dx*dx+dy*dy>=13*13 then t.dragged=true end
    if t.dragged and not t.hit and not a.page and a.s then
        if a.tool=="road" or a.tool=="mark" then
            local n=max(1,ceil((abs(x-t.px)+abs(y-t.py))/(16*a.camera.z)))
            for i=0,n do
                a:brush(Valley.tile(a,t.px+(x-t.px)*i/n,t.py+(y-t.py)*i/n))
            end
        else
            local c=a.camera
            local dt=max(.012,a.time-t.time)
            local sx,sy=(t.px-x)/c.z,(t.py-y)/c.z
            c.x=c.x+sx;c.y=c.y+sy
            c.dx=max(-2281,min(2281,c.dx*.44+.56*sx/dt))
            c.dy=max(-2281,min(2281,c.dy*.44+.56*sy/dt))
            Valley.clamp(c)
        end
    end
    t.px=x;t.py=y;t.time=a.time
end
local function finish(a,x,y)
    local t=a.touch
    if not t then return end
    local last=a.time-t.time
    if abs(t.px-x)+abs(t.py-y)>.25 then drag(a,x,y) end
    a.touch=nil
    if last>.094 or a.settings.still then a.camera.dx=0;a.camera.dy=0 end
    if t.dragged then
        if a.page and a.maxpage and a.maxpage>1 and max(abs(x-t.x),abs(y-t.y))>60 then
            local diff=abs(x-t.x)>abs(y-t.y) and x-t.x or y-t.y
            a:action(diff<0 and "next" or "prev")
        elseif t.draw~=nil then a:changed() end
        return
    end
    if t.hit then
        local current=a.ui:pick(x,y)
        if current and t.hit.key==current.key then a:action(current.action,current.arg,x,y) end
    else a:mapTap(x,y) end
end
local function multi(a,points)
    local p,q,done
    for _,row in ipairs(points) do
        if row.released then done=row
        elseif not p then p=row else q=row end
    end
    if p and q then
        local ax,ay=xy(a,p)
        local bx,by=xy(a,q)
        local x,y=(ax+bx)/2,(ay+by)/2
        local r=max(12,sqrt((ax-bx)^2+(ay-by)^2))
        if a.pinch and a.s and not a.page then
            local c=a.camera
            c.x=c.x+(a.pinch.x-x)/c.z
            c.y=c.y+(a.pinch.y-y)/c.z
            Valley.zoom(a,c.z*r/a.pinch.r,x,y)
        end
        a.pinch={x=x,y=y,r=r};a.touch=nil
    elseif a.pinch then
        if not p then a.pinch=nil end
    elseif p then
        local x,y=xy(a,p)
        if p.pressed or not a.touch then begin(a,x,y) else drag(a,x,y) end
        if p.pressed then a.touch.finger=p.id end
    elseif done then finish(a,xy(a,done)) end
end
local keys={}
for _,key in ipairs({"pause","one","two","three","cancel","build","home","up","down","left","right"}) do keys[hash(key)]=key end
function M.input(a,id,v)
    if not a.ui.sx then return end
    if id==hash("touches") and v.touch then multi(a,v.touch);return true end
    if not a.android and v.source~=hash("touch") and (id==hash("press") or not id and a.touch) then
        local x,y=xy(a,v)
        if v.pressed then begin(a,x,y)
        elseif v.released then finish(a,x,y)
        elseif a.touch and not a.pinch then drag(a,x,y) end
        return true
    end
    if id==hash("zoom_in") or id==hash("zoom_out") then
        if v.value>0 then
            if a.s and not a.page then Valley.zoom(a,a.camera.z*(id==hash("zoom_in") and 1.15 or 1/1.15),xy(a,v))
            elseif a.page and a.maxpage>1 then a:action(id==hash("zoom_in") and "prev" or "next") end
        end
        return true
    end
    local key=keys[id]
    if key=="cancel" and v.pressed then a:back();return true end
    if key and a.s and not a.page then
        if key=="left" or key=="right" or key=="down" or key=="up" then
            if not v.released then
                local c=a.camera
                c.x=c.x+(key=="left" and -13 or key=="right" and 13 or 0)/c.z
                c.y=c.y+(key=="up" and -13 or key=="down" and 13 or 0)/c.z
            end
        elseif v.pressed then a:action(key=="home" and "nav:home" or key) end
        return true
    end
end
return M

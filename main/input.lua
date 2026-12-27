local Valley=require("view.valley")
local Work=require("sim.work")
local M={}
local abs,max,min,sqrt,ceil=math.abs,math.max,math.min,math.sqrt,math.ceil
local function xy(a,act)
    return act.x/a.ui.sx,(720-act.y)/a.ui.sy
end
local function begin(a,x,y)
    if a.page and not a.bulletin then a.flash=0 end
    local hit=a.ui:pick(x,y)
    a.touch={x=x,y=y,px=x,py=y,time=a.time,began=a.time,key=hit and hit.key,hit=hit}
    -- Pausing or inspecting a button shouldn't interrupt a flight to a site.
    if not hit then a.camera.goal=nil end
    a.camera.dx=0;a.camera.dy=0
end
local function startGather(a,t)
    local k=Valley.tile(a,t.x,t.y)
    local sign,marker,d=Valley.sign(a,t.x,t.y,true)
    if sign and d<=12*12 and a.s.map.queue[sign] then
        -- An axe may cover another marked tile. A small slip on the
        -- icon should cancel exactly the same order as a tap.
        t.raised=marker
        a:brush(sign)
    else
        -- Preserve deliberate strokes from a marked diamond's edge.
        a:brush(a.s.map.queue[k] and k or Valley.pick(a,t.x,t.y,true))
        if t.harvest and t.harvest.count>0 then t.raised={t.x,t.y} end
    end
end
local function drag(a,x,y)
    local t=a.touch
    if not t then return end
    if t.hinted then
        -- After the first label appears the whole strip is safe to explore.
        -- Never start a brush gesture, flip a page or act on release.
        local hit=a.ui:pick(x,y)
        if hit and hit.action~="noop" then
            t.hit=hit;t.key=hit.key
        end
        t.px=x;t.py=y
        return
    end
    local dx,dy=x-t.x,y-t.y
    if not t.dragged and dx*dx+dy*dy>=13*13 then
        -- Small movements inside the tap tolerance may already cross a
        -- tile boundary. The first tile decides whether the brush erases.
        t.dragged=true
        t.px,t.py,t.time=t.x,t.y,t.began
    end
    if t.dragged and not t.hit and not a.page and a.s then
        a.tracking=nil;a.follow=nil;a.camera.goal=nil
        if a.tool=="road" or a.tool=="mark" then
            local n=max(1,ceil((abs(x-t.px)+abs(y-t.py))/(16*a.camera.z)))
            for i=0,n do
                local sx,sy=t.px+(x-t.px)*i/n,t.py+(y-t.py)*i/n
                if a.tool=="mark" and not t.harvest then
                    startGather(a,t)
                elseif not t.raised or (sx-t.raised[1])^2+(sy-t.raised[2])^2>18^2 then
                    t.raised=nil
                    local k=Valley.tile(a,sx,sy)
                    -- Keep a row of trunks continuous under overlapping
                    -- crowns. Above empty ground, brush the visible tree.
                    local cell=t.harvest and a.s.map.tiles[k]
                    if cell and not a.s.map.queue[k] and not Work.gather_yield(cell.kind) then
                        k=Valley.pick(a,sx,sy,true)
                    end
                    a:brush(k)
                end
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
        elseif t.stroke and a.tool=="road" and not a.page then a:paint(t.stroke)
        elseif t.harvest and a.tool=="mark" and not a.page then a:gather(t.harvest) end
        return
    end
    if t.hinted then return end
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
        if a.s and not a.page then
            local c=a.camera
            c.dx,c.dy=0,0
            c.goal=nil
            if a.pinch then
                c.x=c.x+(a.pinch.x-x)/c.z
                c.y=c.y+(a.pinch.y-y)/c.z
                Valley.zoom(a,c.z*r/a.pinch.r,x,y)
            end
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
local help={
    guide="Field guide",settings="Settings",new="New settlement",slots="Saved settlements",continue="Resume settlement",
    build="Build",mark="Gather resources",road="Lay paths",work="People and jobs",stores="Stores",council="Council",
    trade="Trade",map="Valley map",charter="Charter",projects="Civic chapters",roads="Lantern Roads",cutaway="See through roofs",
    ["nav:plus"]="Zoom in",["nav:minus"]="Zoom out",["nav:home"]="Return to the hall",more="Add one worker",
    less="Remove one worker",priority="Toggle priority",menu="Pause menu",survey_to="Survey a path",finish="Done",
    ["repeat"]="Keep building",next_site="Next site",back="Back",cancel="Close",roll="Try another map",save="Save now",
    ["cap:more"]="Raise target",["cap:less"]="Lower target",prev="Previous page",next="Next page",calendar="Almanac",mood="Morale",
    ["stock:firewood"]="Firewood",["stock:log"]="Logs",["stock:stone"]="Stone",["stock:tools"]="Tools",food="Food and heat",
    recipe="Change recipe",confirm="Confirm",warnings="Warnings",knowledge="Knowledge",policy="Policies",
    survey_map="Survey on the map",["method:1"]="Next recipe",["method:-1"]="Previous recipe",
    all_plots="Show all fields",unwatch="Stop following",book_help="About keepsakes",
    release_maker="Put aside the work",withdraw_heir="Release this heir",inscription="Read the family book"
}
local prefixes={watch="Follow on the map",my_keepsake="Keepsake",person="Meet this settler",members="At home",star="Toggle priority",plus="Add one worker",minus="Remove one worker"}
function M.hint(a)
    local t=a.touch
    if not t or not t.hit or t.dragged or a.time-(t.began or a.time)<.46 then return end
    local id=t.hit.key
    local name=t.hit.hint or help[id] or prefixes[id:match("^[^:]+")]
    if id=="pause" then name=a.speed==0 and "Resume" or "Pause" end
    if id=="cutaway" and a.cutaway then name="Restore roofs" end
    if id=="speed" then name="Change speed" end
    if not name then return end
    t.hinted=true
    local u=a.ui
    local width=math.max(134,require("view.draw").width(name,23,"bold")+47)
    local x=math.max(u.pad+width/2,math.min(u.w-u.pad-width/2,t.hit.x))
    local y=t.hit.y>u.top+137 and t.hit.y-t.hit.h*.5-48 or t.hit.y+t.hit.h*.5+54
    u:box("band",x,y,width,60,nil,1,12)
    u:text(name,x,y,23,"FFF1CF","bold",nil,width-20)
end
return M

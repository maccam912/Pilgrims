local G=require("sim.game")
local C,D,W=G.core,G.data,G.world
local V=require("sim.wards")
local B=require("view.widgets")
local M={}

function M.markers(a,xx,yy,d)
    local u,s=a.ui,a.s
    for _,b in ipairs(s.map.halls) do
        local x,y=W.xy(b.k)
        x=xx+x*d/W.N;y=yy+y*d/W.N
        local size=d*V.radius(b)*2/W.N
        local spec=V.spec(b.type)
        local active=V.active(s,b)
        local color=active and spec.color or B.red
        u:box("coinback",x,y,size,size,color,.46)
        u:box("coinback",x,y,36,36,B.dark)
        u:icon(b.type,x,y,33)
        u:hit("look:"..b.k,x,y,49,49)
    end
end
function M.list(a,x,y,w,h)
    local u,s=a.ui,a.s
    local halls=s.map.halls
    local cx=x+w/2
    local n=V.count(s,1,true)
    u:text(n.." active   ·   "..C.units(#halls,"district"),cx,y+119,27,B.gold,"serif",nil,w)
    if #halls==0 then
        u:icon("hearthcourt",cx,y+247,144)
        u:wrap("Place district halls ten tiles apart. A steward needs local workplaces and supplies to open each season.",x+6,y+378,w-13,22,B.text,"regular","left",5,28)
    else
        local from,to=B.pages(a,#halls,4,cx,y+516,251)
        for i=from,to do
            local b=halls[i]
            local yy=y+197+85*(i-from)
            u:rect(cx,yy,w-3,76,B.base,1,9)
            u:icon(b.type,x+37,yy,57)
            local ready=b.done and V.upgrade(s,b,C,W)
            u:text(D.building[b.type].name,x+79,yy-15,22,B.text,"bold","left",w-199)
            u:text(V.status(s,b,C),x+79,yy+14,19,V.active(s,b) and B.green or B.gold,"regular","left",w-125)
            if ready then u:icon("up",x+w-104,yy-15,22,B.green) end
            u:text("Lv "..V.level(b),x+w-44,yy-15,19,ready and B.green or B.sub,"bold","right",46)
            u:icon("next",x+w-24,yy,22,B.gold)
            u:hit("look:"..b.k,cx,yy,w,78)
        end
    end
    B.button(a,"browse:hearthcourt",cx,y+h-68,w-5,68,"Build a district","grange","green")
end
local function guidance(s,b,active,rating)
    if b.want==0 then
        return active and "The current service runs until it expires. Resume service to renew it." or
            "Resume service to call a steward. Each opening pays for 24 days."
    end
    if rating<1 then return "Meet the local requirements before the steward can open another term." end
    local p=V.program(b,true)
    local short,_,home,reserved=V.shortfall(s,p,C)
    if home then return "Village policies protect fuel for homes below 9°C. Split more logs or choose another service." end
    if reserved then
        local limit=math.floor(s.stock[reserved]-p.cost[reserved])
        return "Lower the reserve to "..limit.." to free "..C.amount(reserved,p.cost[reserved])..".",reserved
    end
    if short then return "Restock the supplies in red or choose another service before the next opening." end
    if not active and b.staff==0 then
        if b.priority then return "This hall already has priority. Free a worker at another site to open the service." end
        return "Give this hall high priority or free a worker. The steward leaves after opening the service."
    end
    return "Each service lasts 24 days and renews automatically. The steward returns to other work after opening."
end
function M.ward(a)
    local u,s=a.ui,a.s
    local b=s.map.build[a.wardId]
    if not b or not b.done then a:back();return end
    local spec=V.spec(b.type)
    local x,y,w,h,cx=B.start(a,D.building[b.type].name,1068,671,b.type,"DISTRICT  ·  LEVEL "..V.level(b))
    local left=x+35
    local lw=w*.416
    local mx=left+lw*.5
    local rx=x+lw+84
    local rw=x+w-rx-32
    local center=rx+rw*.5
    local rating,note=V.survey(s,b.k,b.type,W)
    local active=V.active(s,b)
    local ok,why,cost,goal=V.upgrade(s,b,C,W)
    u:icon(b.type,mx,y+146,116)
    u:text(note,mx,y+223,23,rating==1 and B.green or B.red,"bold",nil,lw)
    u:text(V.radius(b).." tiles   ·   "..C.units(b.cycle,"season").." served",mx,y+259,21,B.sub,nil,nil,lw)
    if goal then
        B.progress(u,mx,y+290,lw-44,13,b.cycle/goal)
        u:text("Next level    ·    "..(V.radius(b)+1).." tiles",mx,y+324,26,B.gold,"serif")
        local p=V.program(b,true)
        local bonus=V.bonus(b,p)
        u:text(p.name.."   "..bonus.."% to "..(bonus+p.step).."%",mx,y+357,20,B.sub,"bold",nil,lw)
        B.cost(u,cost,mx,y+400,lw-2,34,s,true)
        B.button(a,"improve",mx,y+471,lw-9,65,why,ok and "up" or "lock",ok and "gold" or "muted")
    else
        u:icon("star",mx,y+327,55,B.gold)
        u:text("Fully improved",mx,y+388,30,B.gold,"serif")
        B.button(a,"districts",mx,y+471,lw-9,65,"All districts","compass")
    end
    u:rect(rx-27,y+307,1.5,397,B.edge)
    u:text(V.status(s,b,C),center,y+113,24,active and B.green or B.gold,"bold",nil,rw)
    for i,p in ipairs(spec.programs) do
        local yy=y+229+(i-1)*183
        local chosen=b.recipe==i
        local current=active and b.active_program==i
        local key="program:"..i
        B.card(u,center,yy,rw,170,chosen and B.mid or B.base,chosen and B.gold or B.edge)
        u:text(p.name,rx+22,yy-52,25,chosen and B.light or B.text,"serif","left",rw-186)
        local label=current and (chosen and b.want>0 and "Now & next" or "Now") or chosen and (b.want>0 and "Next" or "Selected")
        if label then u:text(label,rx+rw-56,yy-52,18,B.sub,"bold","right",103) end
        u:wrap(V.detail(b,i),rx+23,yy-16,rw-43,20,B.sub,"regular","left",3,22)
        B.cost(u,p.cost,rx+23,yy+54,157,34,s,false,true)
        local short,reserved=V.shortfall(s,p,C)
        if short then u:text(reserved or short,rx+rw-23,yy+54,19,B.red,"bold","right",rw-215) end
        u:icon(chosen and "check" or "next",rx+rw-34,yy-52,32,chosen and B.gold or B.sub)
        u:hit(key,center,yy,rw,172)
    end
    B.line(u,cx,y+526,w-68)
    local footer=y+526+(h-526)*.46
    local pause=b.want>0
    local toggle=pause and (active and "Pause renewal" or "Pause service") or "Resume service"
    B.button(a,(pause and "minus:" or "plus:")..b.k,mx-lw*.24,footer,lw*.51,65,toggle,nil,not pause and "green" or nil)
    B.button(a,"star:"..b.k,mx+lw*.268,footer,lw*.46,65,b.priority and "High priority" or "Normal priority","star",b.priority and "gold" or nil)
    local tip,reserved=guidance(s,b,active,rating)
    if reserved then
        u:text(tip,center,footer-37,20,B.sub,"regular",nil,rw-6)
        B.button(a,"instructions:"..reserved,center,footer+15,rw-6,61,"Edit reserve",reserved,"green")
    else
        u:wrap(tip,rx+3,footer-17,rw-6,20,B.sub,"regular","left",3,24)
    end
    B.done(a)
end
return M

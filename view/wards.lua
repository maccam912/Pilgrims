local G=require("sim.game")
local C,D,W,E=G.core,G.data,G.world,G.work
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
            local label=not b.done and "Building" or V.active(s,b) and V.program(b).name or b.wait or "Opening"
            u:text(D.building[b.type].name,x+79,yy-15,22,B.text,"bold","left",w-172)
            u:text(label,x+79,yy+14,19,V.active(s,b) and B.green or B.gold,"regular","left",w-170)
            u:text("Lv "..V.level(b),x+w-44,yy,19,B.sub,"bold","right",62)
            u:icon("next",x+w-24,yy,22,B.gold)
            u:hit("look:"..b.k,cx,yy,w,78)
        end
    end
    B.button(a,"browse:hearthcourt",cx,y+h-68,w-5,68,"Build a district","grange","green")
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
    u:icon(b.type,mx,y+185,156)
    u:text(note,mx,y+293,23,rating==1 and B.green or B.red,"bold",nil,lw)
    u:text(V.radius(b).." tiles   ·   "..C.units(b.cycle,"season").." served",mx,y+331,21,B.sub,nil,nil,lw)
    B.line(u,mx,y+368,lw)
    local ok,why,cost,goal=V.upgrade(s,b,C,W)
    if goal then
        u:text("Next level    ·    "..(V.radius(b)+1).." tiles",mx,y+405,26,B.gold,"serif")
        B.progress(u,mx,y+445,lw-44,13,b.cycle/goal)
        B.cost(u,cost,mx,y+495,lw-2,34,s,true)
        B.button(a,"improve",mx,y+h-94,lw-9,71,why,ok and "up" or "lock",ok and "gold" or "muted")
    else
        u:icon("star",mx,y+430,55,B.gold)
        u:text("Fully improved",mx,y+492,30,B.gold,"serif")
        B.button(a,"districts",mx,y+h-94,lw-9,71,"All districts","compass")
    end
    u:rect(rx-27,y+365,1.5,515,B.edge)
    local status=active and (V.program(b).name.."  ·  "..C.units(b.until_day-s.day,"day").." left") or b.wait or (b.staff==0 and "Needs a steward" or "Opening")
    u:text(status,center,y+120,24,active and B.green or B.gold,"bold",nil,rw)
    for i,p in ipairs(spec.programs) do
        local yy=y+258+(i-1)*190
        local chosen=b.recipe==i
        local key="program:"..i
        B.card(u,center,yy,rw,176,chosen and B.mid or B.base,chosen and B.gold or B.edge)
        u:text(p.name,rx+22,yy-54,25,chosen and B.light or B.text,"serif","left",rw-86)
        u:wrap(V.detail(b,i),rx+23,yy-15,rw-43,20,B.sub,"regular","left",3,23)
        B.cost(u,p.cost,rx+23,yy+54,rw-45,34,s)
        u:icon(chosen and "check" or "next",rx+rw-34,yy-51,32,chosen and B.gold or B.sub)
        u:hit(key,center,yy,rw,179)
    end
    u:wrap("Choose next season’s service. Supplies buy 24 days. The steward then returns to other work.",rx+3,y+570,rw-6,20,B.sub,"regular","left",3,24)
    B.done(a)
end
return M

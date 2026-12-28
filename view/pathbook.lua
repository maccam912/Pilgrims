local G=require("sim.game")
local B=require("view.widgets")
local W,C=G.world,G.core
local M={}

local function track(a,r,x,y,w)
    local u,s=a.ui,a.s
    local tx,ty=W.xy(r.k)
    local location=(s.map.tiles[r.k].far and "Far bank" or "Home bank").."   ·   "..tx..", "..ty
    local formed=s.roads[r.k]
    local label=formed and (s.tech.roads and "Cobbled path" or "Dirt path") or "Worn grass"
    u:icon("path",x+49,y,51,formed and B.gold or B.green)
    u:text(label,x+94,y-14,27,B.text,"serif","left")
    u:text(location,x+95,y+16,19,B.sub,"regular","left")
    local speed=math.floor(100*W.bonus(s,r.n)+.5).."% faster"
    u:text(speed,x+w*.43,y-14,23,B.green,"bold","left",w*.57-221)
    if formed then
        u:text(r.day and "Formed "..C.date(r) or "Old path",x+w*.43,y+16,19,B.sub,"regular","left",w*.57-221)
    else
        B.progress(u,x+w*.55,y+17,w*.24,13,math.min(1,r.n/W.path_marks),B.green)
    end
    B.button(a,"look:"..r.k,x+w-103,y,181,60,"Find","target")
end
function M.draw(a)
    local u,r=a.ui,a.topic
    local x,y,w,h,cx=B.start(a,"Path book",970,648,"tool_road")
    B.tabs(a,{"Footprints","Paths","Map"},"tab",a.tab,cx+85,y+40,w-350,58)
    if a.tab==3 then require("view.pathmap").draw(a,x,y,w,h);B.done(a);return end
    local list=a.tab==1 and r.tracks or r.formed
    local goal=r.goal and ("Chapter "..r.chapter.."   ·   "..r.total.." / "..r.goal.." tiles ever worn") or C.units(r.laid,"path tile")
    u:text(goal,x+35,y+118,27,B.text,"serif","left",w*.51)
    u:text("Up to "..math.floor(W.bonus(a.s,W.full_marks)*100+.5).."% faster than grass",x+w-35,y+118,21,B.green,"bold","right",w*.45)
    local hint=a.tab==1 and "Each crossing speeds up the next walker. The busiest tracks appear first."
        or "New paths appear first. When traffic slows, grass grows back over the trail."
    u:text(hint,x+35,y+160,21,B.sub,"regular","left",w-70)
    local first,last=B.pages(a,#list,4,cx,y+h-58,255)
    local step=(h-301)/4
    for i=first,last do
        local row=y+186+(i-first+.5)*step
        B.card(u,cx,row,w-54,step-7,B.base,B.edge)
        track(a,list[i],x+27,row,w-54)
    end
    if #list==0 then
        local msg=a.tab==1 and "No fresh tracks today. Regular trips between workplaces and stores leave footprints on open ground."
            or "No established paths yet. Follow the busiest trails in Footprints as people wear them in."
        u:icon("tool_road",cx,y+h*.43,99)
        u:wrap(msg,cx,y+h*.55,w*.76,24,B.sub,"regular","center",3,31)
    end
    B.done(a)
end
return M

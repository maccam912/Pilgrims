local G=require("sim.game")
local B=require("view.widgets")
local W,C=G.world,G.core
local M={}

local function location(s,k)
    local x,y=W.xy(k)
    return (s.map.tiles[k].far and "Far bank" or "Home bank").."   ·   "..x..", "..y
end
local function route(a,r,i,x,y,w)
    local u,p=a.ui,r.plan
    u:icon(r.icon,x+49,y,62)
    u:text(r.name,x+94,y-14,27,B.text,"serif","left",w*.44-98)
    u:text(location(a.s,p.to),x+95,y+16,19,B.sub,"regular","left")
    local jobs=p.clear+p.stairs
    local note=jobs>0 and C.units(jobs,"crew order") or "Clear ground"
    if p.stairs>0 then note=note.."   ·   "..C.units(p.stairs,"tool") end
    u:text(C.units(p.add,"new tile"),x+w*.46,y-14,23,B.green,"bold","left")
    u:text(note,x+w*.46,y+16,19,B.sub,"regular","left",w*.54-208)
    B.button(a,"survey_route:"..i,x+w-103,y,181,60,"Preview","tool_map","green")
end
local function track(a,r,x,y,w)
    local u=a.ui
    u:icon("path",x+49,y,51,B.green)
    u:text(r.n<0 and "Kept clear" or "Worn grass",x+94,y-14,27,B.text,"serif","left")
    u:text(location(a.s,r.k),x+95,y+16,19,B.sub,"regular","left")
    if r.n<0 then
        u:text("Footprints disabled",x+w*.43,y,22,B.sub,"regular","left")
    else
        local pct=math.min(100,math.floor(100*r.n/W.path_marks))
        B.progress(u,x+w*.48,y,w*.24,17,pct/100,B.green)
        u:text(pct.."%",x+w*.625,y,22,B.green,"bold","left")
    end
    B.button(a,"look:"..r.k,x+w-103,y,181,60,"Find","target")
end
function M.draw(a)
    local u,r=a.ui,a.topic
    local x,y,w,h,cx=B.start(a,"Path book",970,648,"tool_road")
    B.tabs(a,{"Routes","Footprints"},"tab",a.tab,cx+105,y+40,w-458,58)
    local paths=a.tab==1
    local list=paths and r.routes or r.tracks
    local goal=r.goal and ("Chapter "..r.chapter.."   ·   "..r.laid.." / "..r.goal.." path tiles") or C.units(r.laid,"path tile")
    u:text(goal,x+35,y+118,27,B.text,"serif","left",w*.51)
    local faster=math.floor((1-W.road_cost(a.s))*100+.5).."% less travel time"
    u:text(r.queued.." on order   ·   "..faster,x+w-35,y+118,21,B.green,"bold","right",w*.45)
    local hint=paths and "From the hall to a crossing, storehouse or distant site. Preview before laying."
        or "Busy ground becomes a path on its own. Light tracks fade when people stop using them."
    if paths and r.need and a.index==1 and list[1] then
        local left=r.need-list[1].plan.add
        hint=C.units(r.need,"more tile").." needed. "..(left<=0 and "The first route would meet the goal once work is complete."
            or "After the first route, "..C.units(left,"tile").." would still be needed.")
    elseif paths and r.goal and r.laid<r.goal and r.laid+r.queued>=r.goal then
        hint="Your crews have enough orders to meet the goal. Let them finish the route."
    end
    u:text(hint,x+35,y+160,21,B.sub,"regular","left",w-70)
    local by=y+h-58
    local first,last=B.pages(a,#list,4,cx,by,255)
    local step=(h-301)/4
    for i=first,last do
        local row=y+186+(i-first+.5)*step
        B.card(u,cx,row,w-54,step-7,B.base,B.edge)
        if paths then route(a,list[i],i,x+27,row,w-54)
        else track(a,list[i],x+27,row,w-54) end
    end
    if #list==0 then
        local msg=paths and "No new routes here yet. Choose your own destination on the map."
            or "No worn grass yet. Check back after a few days of regular trips across open land."
        u:icon(paths and "tool_map" or "tool_road",cx,y+h*.45,99)
        u:wrap(msg,cx,y+h*.61,w*.68,24,B.sub,"regular","center",3,31)
    end
    B.button(a,a.tool=="road" and "back" or "road",x+148,by,230,66,"Draw paths","path")
    B.button(a,"survey_route",x+w-148,by,230,66,"Pick on map","target","gold")
    B.done(a)
end
return M

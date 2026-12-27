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
    local label=r.day and (a.s.tech.roads and "Cobbled path" or "Dirt path") or r.n<0 and "Kept clear" or "Worn grass"
    u:text(label,x+94,y-14,27,B.text,"serif","left")
    u:text(location(a.s,r.k),x+95,y+16,19,B.sub,"regular","left")
    if r.day then
        u:text(C.date(r),x+w*.43,y-14,23,B.text,"bold","left",w*.57-221)
        local days=a.s.day-r.day
        local elapsed=days>=2*G.data.year_length and C.units(math.floor(days/G.data.year_length),"year") or C.units(days,"day")
        u:text(days==0 and "Formed today" or elapsed.." ago",x+w*.43,y+16,19,B.sub,"regular","left")
    elseif r.n<0 then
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
    B.tabs(a,{"Routes","Footprints","New paths","Map"},"tab",a.tab,cx+85,y+40,w-350,58)
    if a.tab==4 then require("view.pathmap").draw(a,x,y,w,h);B.done(a);return end
    local paths=a.tab==1
    local list=paths and r.routes or a.tab==2 and r.tracks or r.formed
    local goal=r.goal and ("Chapter "..r.chapter.."   ·   "..r.laid.." / "..r.goal.." path tiles") or C.units(r.laid,"path tile")
    u:text(goal,x+35,y+118,27,B.text,"serif","left",w*.51)
    local faster=math.floor((1-W.road_cost(a.s))*100+.5).."% less travel time"
    u:text(r.queued.." on order   ·   "..faster,x+w-35,y+118,21,B.green,"bold","right",w*.45)
    local hint=paths and "From the hall to a crossing, storehouse or distant site. Preview before laying."
        or a.s.tech.roads and "Work trips now wear paths faster. A daily crossing takes about 13 days."
        or "A daily work trip forms a path in 32 days. Learn Cobbled paths to speed it up."
    if a.tab==3 then
        hint=C.units(#list,"tile").." still in use with recorded formation dates. Newest first."
    elseif a.tab==2 and #list==0 and #r.formed>0 then
        hint=C.units(#r.formed,"path tile").." already worn in by foot traffic."
    elseif paths and r.need and a.index==1 and list[1] then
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
        if a.tab==3 then msg="New paths will appear here when enough people walk the same ground. Follow their progress in Footprints." end
        if a.tab==2 and #r.formed>0 then
            msg="No new patches of worn grass today. See New paths to find routes the town already uses."
            if r.need and r.routes[1] then
                msg="No worn grass right now. You need "..C.units(r.need,"more tile")..". Try the route to the "..r.routes[1].name:lower().."."
                B.button(a,"survey_route:1",cx,y+h*.79,360,64,"Preview route","tool_map","green")
            end
        end
        u:icon(paths and "tool_map" or "tool_road",cx,y+h*.43,99)
        u:wrap(msg,cx,y+h*.55,w*.76,24,B.sub,"regular","center",3,31)
    end
    B.button(a,a.tool=="road" and "back" or "road",x+148,by,230,66,"Draw paths","path")
    B.button(a,"survey_route",x+w-148,by,230,66,"Pick on map","target","gold")
    B.done(a)
end
return M

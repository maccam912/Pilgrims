local G=require("sim.game")
local H,T,C,W,D=G.homes,G.training,G.core,G.world,G.data
local B=require("view.widgets")
local M={}
local floor=math.floor
local function services(s,b)
    local list={}
    if W.service(s,b.k,"well") then list[#list+1]="Well" end
    if W.service(s,b.k,"watch") then list[#list+1]="Watch" end
    if W.service(s,b.k,"market") then list[#list+1]="Market" end
    return #list>0 and table.concat(list,"  ·  ") or "No nearby services"
end
function M.members(a)
    local u,s=a.ui,a.s
    local b=s.map.build[a.focus]
    local d=D.building[b.type]
    local x,y,w,h,cx=B.start(a,d.name,1006,641,b.type,b.residents.." / "..d.beds.." BEDS")
    local j,heat=0,0
    local step=(w-52)/2
    for _,p in ipairs(s.people) do if p.home==b.k then
        local xx=x+26+(j%2)*step
        local yy=y+148+floor(j/2)*98
        local id="person:"..p.id
        u:rect(xx+step/2,yy,step-12,88,B.down(a,id) and B.mid or B.base,1,12)
        u:icon(H.portrait(s,p),xx+52,yy,80)
        u:text(p.name,xx+106,yy-15,25,B.text,"bold","left",step-157)
        local status=not C.adult(s,p) and "Child" or p.away and "Exploring" or p.calling or p.skill
        u:text(C.age(s,p).." yr   ·   "..status.."   ·   "..(p.cold>0 and "Cold" or "Warm"),xx+106,yy+18,21,p.cold>0 and B.red or B.green,"regular","left",step-157)
        u:icon("next",xx+step-37,yy,24,B.gold)
        u:hit(id,xx+step/2,yy,step-12,92)
        j=j+1
        if not p.away then heat=heat+C.heat(s,p) end
    end end
    if j==0 then u:text("Ready for a family",cx,y+281,29,B.paper,"serif") end
    B.line(u,cx,y+502,w-73)
    u:icon("firewood",x+64,y+559,43)
    u:text(string.format("%.1f firewood today",heat),x+98,y+558,22,B.light,"bold","left",230)
    u:text(services(s,b),cx+24,y+559,21,B.sub,"regular",nil,w-588)
    B.button(a,"look:"..b.k,x+w-151,y+558,234,68,"Find home","target","green")
    B.done(a)
end
local function lesson(s,p,status,parent)
    if status=="complete" then return "Home lessons end at "..T.family_limit.." practice." end
    if status=="missing" then return "Home lessons stopped. This child’s parent no longer lives here." end
    local nextLesson=s.day+D.season_length-s.day%D.season_length
    if C.comes_of_age(p)<=nextLesson then
        return "This child will be 12 by the next lesson. Home lessons are over."
    end
    if status=="caught_up" then return "Lessons paused. "..parent.name.." needs more practice." end
    if status=="unhoused" then return "Lessons paused. The family needs beds in one home." end
    if status=="apart" then return "Lessons paused. Choose a home to live with "..parent.name.."." end
    if status=="away" then return "Lessons paused until "..parent.name.." returns from the trail." end
    if status=="sick" then return "Lessons paused while "..parent.name.." recovers." end
    return parent.name.." can teach up to "..T.family_gain.." each season."
end
function M.family(a)
    local u,s=a.ui,a.s
    local p=C.getperson(s,a.person)
    local x,y,w,h,cx=B.start(a,p.name,1040,653,"home","FAMILY")
    local left=x+36
    local width=w*.364
    local lc=left+width/2
    local right=left+width+45
    local rw=x+w-right-34
    local rc=right+rw/2
    u:rect(right-22,y+h*.555,1.6,h-145,B.edge)
    u:icon(H.portrait(s,p),lc,y+213,213)
    u:text("Generation "..(p.generation or 1).."   ·   "..C.age(s,p).." yr",lc,y+363,25,B.light,"serif","center",width)
    u:text(p.from and "From "..p.from or s.name,lc,y+399,21,B.sub,"regular","center",width)
    local skill=p.family_skill
    local status,n,_,parent=T.family_status(s,p)
    if status then
        local amount=string.format("%.1f",n):gsub("%.0$","")
        u:text(skill.."   ·   "..amount.." practice",lc,y+449,22,B.gold,"bold","center",width)
        u:wrap(lesson(s,p,status,parent),lc,y+482,width,21,B.paper,"regular","center",3,25)
    else
        local note=skill and ("Family trade   ·   "..skill..". Children can gain up to "..T.family_limit.." practice at home.")
            or "A child can learn a parent’s trade each season they share a home."
        u:wrap(note,lc,y+449,width,21,B.paper,"regular","center",4,25)
    end
    B.button(a,"move_home",lc,y+h-63,width,70,"Choose home","home","gold")
    local list=a.focus
    B.small(u,right,y+122,"FAMILY RECORD")
    local first,last=B.pages(a,#list,5,rc,y+h-60,275)
    for i=first,last do
        local item=list[i]
        local q=item.p
        local dead=q.cause
        local near=item.province==s.province
        local key=item.province and not dead and (near and "person:"..q.id or "kin_town:"..item.province)
        local yy=y+189+(i-first)*79
        u:rect(rc,yy,rw,73,key and B.down(a,key) and B.mid or B.base,1,9)
        u:icon(item.face or "leaf",right+42,yy,62,dead and B.dull or "FFFFFF")
        u:text(q.name,right+84,yy-14,23,B.text,"bold","left",rw-239)
        local detail
        if dead then detail="Died at "..q.age.."  ·  "..dead
        elseif near then detail=item.age.." yr  ·  "..(q.home==p.home and p.home>0 and "Same home" or item.place)
        else detail=item.place or "Earlier generation" end
        u:text(detail,right+84,yy+15,20,B.sub,"regular","left",rw-139)
        u:text(item.role,right+rw-40,yy-14,19,B.gold,"bold","right",132)
        if key then u:icon("next",right+rw-22,yy,21,B.gold);u:hit(key,rc,yy,rw,76) end
    end
    if #list==0 then
        u:icon("scroll",rc,y+258,111)
        u:wrap("No relatives recorded here yet. This page follows the family into the next generation.",rc,y+371,rw-72,24,B.sub,"regular","center",4,29)
    end
    B.done(a)
end
function M.move_home(a)
    local u,s=a.ui,a.s
    local p=C.getperson(s,a.person)
    local K=G.keepsakes
    local skill,path=a.topic.skill,a.topic.path
    local r=K.get(s,skill)
    local list,group=a.topic.list,a.topic.group
    local current,pinned=H.shared_home(s,group)
    local status=C.units(#group,"person","people")
    if pinned then status=status..(current and "  ·  PINNED" or "  ·  PARTLY PINNED")
    elseif current then status=status.."  ·  AUTO MOVES" end
    local x,y,w,h,cx=B.start(a,"Choose a home",1010,639,"home",status)
    local note=group[1].name..(#group>1 and " and "..C.units(#group-1,"child","children") or "")
    if current then
        local xx,yy=W.xy(current.k)
        note=note.."   ·   "..D.building[current.type].name.." ("..xx..", "..yy..")"
    else
        note=note..(#group>1 and "   ·   No shared home" or "   ·   No bed")
    end
    u:text(note,cx,y+120,26,B.light,"serif","center",w-72)
    local message="Chosen homes stay fixed. Distance is measured from work, or the hall if idle."
    if skill then
        message=K.books[skill].name.."   ·   "..(path==1 and not r and "A check marks homes that qualify today. " or "").."Chosen homes stay fixed."
    end
    u:text(message,cx,y+161,21,B.sub,"regular","center",w-72)
    local first,last=B.pages(a,#list,4,cx,y+h-57,238)
    for i=first,last do
        local v=list[i]
        local b=v.home
        local yy=y+237+(i-first)*87
        u:rect(cx,yy,w-61,79,B.base,1,12)
        u:icon(b.type,x+86,yy,76)
        local xx,zy=W.xy(b.k)
        u:text(D.building[b.type].name.."   ("..xx..", "..zy..")",x+144,yy-14,22,B.text,"bold","left",skill and 226 or 302)
        u:text(services(s,b),x+144,yy+16,20,B.sub,"regular","left",skill and 232 or 301)
        u:text(C.units(v.room,"bed").." free",x+(skill and 437 or 476),yy-14,22,B.light,"bold","left",skill and 132 or 158)
        u:text(C.units(v.distance,"tile").." away",x+(skill and 437 or 476),yy+16,20,B.sub,"regular","left",skill and 132 or 158)
        if skill then
            u:text(C.units(v.reach,path==1 and "resident" or "workplace"),x+w-359,yy-14,21,v.reach>0 and B.green or B.red,"bold",nil,138)
            u:text("in reach",x+w-359,yy+16,19,B.sub)
            if v.match then u:icon("check",x+396,yy,34,B.green) end
        end
        B.button(a,"address:"..i,x+w-246,yy,69,60,"View","target","plain")
        B.button(a,"relocate:"..b.k,x+w-132,yy,154,60,"Move","home","green")
    end
    if #list==0 then u:wrap("No other home has enough free beds. Build more housing to move this family together.",cx,y+311,w*.65,26,B.sub,"regular","center",3,32) end
    if pinned then B.button(a,"unpin_home",x+162,y+h-57,248,65,"Allow upgrades","loop")
    elseif current then B.button(a,"pin_home",x+162,y+h-57,248,65,"Keep this home","home","green") end
    B.button(a,"browse:cabin",x+w-159,y+h-57,242,65,"Build housing","cabin")
    B.done(a)
end
function M.address(a)
    local F=require("view.valley")
    local u,s,choices=a.ui,a.s,a.topic
    local row=choices.list[a.index]
    local b=row.home
    local skill,path=choices.skill,choices.path
    local d=skill and G.keepsakes.books[skill]
    local radius=path==2 and G.keepsakes.workRadius or G.keepsakes.homeRadius
    local cx=u.w/2
    local width=math.min(970,u.w-2*u.pad)
    local y=u.top+43
    local x=cx-width/2
    if d then
        for _,other in ipairs(s.buildings) do
            if other.done and other.k~=b.k and W.within(b.k,other.k,radius) and
                ((path==2 and D.roles[other.type]==skill) or (path==1 and (other.residents or 0)>0)) then
                local sx,sy=F.view(a,W.xy(other.k))
                u:box("coinback",sx,sy-29,42,42,B.green)
                u:icon("check",sx,sy-29,33,B.cream)
            end
        end
    end
    local sx,sy=F.view(a,W.xy(b.k))
    u:stamp("seal_oak",sx,sy-64,76)
    u:icon(d and d.icon or "home",sx,sy-65,54,d and "FFFFFF" or B.cream)
    B.card(u,cx,y,width,86,B.ink)
    B.button(a,"back",x+51,y,62,63,false,"back","plain")
    u:icon(H.portrait(s,choices.group[1]),x+134,y,77)
    u:text(choices.group[1].name,x+190,y-15,25,B.text,"serif","left",304)
    u:text(services(s,b),x+190,y+18,20,B.sub,"regular","left",312)
    local subtitle=skill and C.units(row.reach,path==1 and "resident" or "workplace").." within "..radius.." tiles" or C.units(row.distance,"tile").." away"
    u:text(d and d.name or D.building[b.type].name,x+width-38,y-15,25,B.text,"serif","right",345)
    u:text(subtitle,x+width-38,y+18,21,B.green,"bold","right",345)
    y=u.h-u.bottom-55
    B.card(u,cx,y,width,99,B.ink)
    B.button(a,"address:"..(a.index-1),x+55,y,76,68,false,"back","plain")
    u:text(a.index.." / "..#choices.list,x+151,y,22,B.sub,"bold",nil,112)
    B.button(a,"address:"..(a.index+1),x+249,y,76,68,false,"next","plain")
    u:text(D.building[b.type].name,cx+35,y-15,25,B.text,"serif")
    u:text(C.units(row.room,"bed").." free   ·   "..C.units(row.distance,"tile").." away",cx+35,y+17,21,B.sub)
    B.button(a,"relocate:"..b.k,x+width-130,y,212,68,"Move","home","green")
end
return M

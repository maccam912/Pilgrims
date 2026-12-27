local G=require("sim.game")
local D,C,E,W=G.data,G.core,G.work,G.world
local B=require("view.widgets")
local Training=require("view.training")
local Care=require("view.care")
local M={pupil=Training.pupil,care=Care.draw}
local floor,min,max=math.floor,math.min,math.max
local Jobs=require("view.occupations")
local role,current=Jobs.role,Jobs.current
local Keep=require("view.keepsakes")
function M.work(a)
    local s,u=a.s,a.ui
    local m=C.summary(s)
    local x,y,w,h,cx=B.start(a,"People",1128,676,"people",#s.people.." SETTLERS")
    B.tabs(a,{"Worksites","Residents","Housing","Memorial","Training","Keepsakes"},"tab",a.tab,cx,y+108,w-55,57)
    if a.tab==6 then Keep.shelf(a,x,y,w,h,cx);B.done(a);return end
    if a.tab==5 then Training.roster(a,x,y,w,h,cx);B.done(a);return end
    local list={}
    if a.tab==1 then
        for _,b in ipairs(s.buildings) do
            local show=a.focus and b.done and D.roles[b.type]==a.focus
            if show or (not a.focus and (not b.done or D.building[b.type].jobs>0)) then list[#list+1]=b end
        end
    elseif a.tab==2 then list=s.people
    elseif a.tab==3 then
        for _,b in ipairs(s.buildings) do if b.done and D.building[b.type].beds then list[#list+1]=b end end
    elseif a.tab==4 then list=s.memorial end
    local caption=m.idle.." available     "..m.workers.." at work     "..m.builders.." building or gathering     "..m.young.." children     "..m.away.." away"
    if a.tab==1 and a.focus then caption=a.focus.." workplaces   ·   "..G.keepsakes.books[a.focus].help end
    if a.tab==3 then caption=C.beds(s).." beds   ·   "..#s.people.." / "..D.population_limit.." residents   ·   "..m.clothed.." wearing coats" end
    if a.tab==4 then caption=s.deaths.." deaths   ·   "..s.births.." births" end
    u:text(caption,cx,y+169,20,B.sub,"regular",nil,w-64)
    local target=a.tab==1 and type(a.topic)=="table" and a.topic.vacancy
    if target and a.topic.jump then
        for i,b in ipairs(list) do if b.k==target then a.index=math.ceil(i/5);break end end
        a.topic.jump=false
    end
    local first,last=B.pages(a,#list,5,cx,y+h-48,275)
    for i=first,last do
        local yy=y+230+(i-first)*80
        u:rect(cx,yy,w-46,74,i%2==1 and B.base or B.ink,1,10)
        local v=list[i]
        if a.tab==1 then
            local d=D.building[v.type]
            if v.k==target then
                B.card(u,cx,yy,w-46,74,B.mid,B.gold)
            end
            local label=not v.done and "Building" or v.wait or (v.staff==0 and "Needs hands" or v.staff.." working")
            local color=v.wait and B.gold or v.staff==0 and B.red or B.green
            if v.done and not v.wait and v.staff<v.want then
                label=v.staff.." working  ·  "..C.units(v.want-v.staff,"vacancy","vacancies")
                color=B.red
            end
            u:figure(v.done and v.type or "site",x+72,yy,63)
            u:text(d.name,x+126,yy-13,23,B.text,"bold","left",w-682)
            u:text(label,x+126,yy+16,20,color,"regular","left",w-682)
            u:hit("look:"..v.k,x+(w-535)/2,yy,w-569,74)
            if v.done then
                B.button(a,"minus:"..v.k,x+w-518,yy,63,60,false,"minus",v.want==0 and "muted" or nil)
                u:text(v.want.." / "..d.jobs,x+w-435,yy,23,B.text,"bold")
                B.button(a,"plus:"..v.k,x+w-349,yy,63,60,false,"plus",v.want==d.jobs and "muted" or nil)
            else
                B.progress(u,x+w-431,yy,223,18,1-v.remaining/v.work)
            end
            B.button(a,"star:"..v.k,x+w-237,yy,65,60,false,"star",v.priority and "gold" or nil)
            B.button(a,"look:"..v.k,x+w-115,yy,125,60,"View","target","plain")
        elseif a.tab==2 then
            local p=v
            u:icon(G.homes.portrait(s,p),x+73,yy,68)
            local skill=G.keepsakes.place(s,p.id)
            if skill then u:icon(G.keepsakes.books[skill].icon,x+100,yy+16,35) end
            u:text(p.name,x+122,yy-14,23,B.text,"bold","left",215)
            u:text(C.age(s,p).." yr   ·   "..D.traits[p.trait].name,x+122,yy+16,19,B.sub,"regular","left",219)
            u:text(role(s,p),x+391,yy-14,21,B.light,"bold","left",w-704)
            u:text(current(s,p),x+391,yy+16,19,B.sub,"regular","left",w-718)
            u:icon("heart",x+w-259,yy,32)
            u:text(Care.percent(p),x+w-227,yy,21,(p.sick>0 or p.health<30) and B.red or B.text,"bold","left")
            if p.coat>0 then u:icon("coat",x+w-114,yy,38) end
            u:icon("next",x+w-56,yy,22,B.gold)
            u:hit("person:"..p.id,cx,yy,w-46,77)
        elseif a.tab==3 then
            local nearby={}
            if W.service(s,v.k,"well") then nearby[#nearby+1]="Well" end
            if W.service(s,v.k,"market") then nearby[#nearby+1]="Market" end
            if W.service(s,v.k,"watch") then nearby[#nearby+1]="Watch" end
            local d=D.building[v.type]
            u:icon(v.type,x+74,yy,64)
            u:text(d.name,x+131,yy-14,23,B.text,"bold","left")
            u:text(v.residents.." / "..d.beds.." beds",x+131,yy+16,20,B.sub,"regular","left")
            u:text(#nearby>0 and table.concat(nearby,"  ·  ") or "No nearby services",cx+38,yy,21,#nearby>0 and B.green or B.red,"regular","center",w-622)
            u:hit("members:"..v.k,cx,yy,w-46,77)
            B.button(a,"members:"..v.k,x+w-122,yy,152,60,"People","people","plain")
        else
            u:icon(G.homes.portrait(s,v) or "leaf",x+68,yy,58,B.sub)
            u:text(v.name,x+120,yy,23,B.text,"bold","left",264)
            u:text("Age "..v.age.."  ·  "..v.cause,cx,yy,22,B.sub)
            u:text(C.date({day=v.day}),x+w-51,yy,20,B.gold,"regular","right")
        end
    end
    if #list==0 then u:text("No names to remember yet.",cx,y+354,25,B.sub,"serif") end
    if a.tab==1 and a.focus then
        local site=G.keepsakes.books[a.focus].site
        B.button(a,"browse:"..site,x+136,y+h-50,210,61,"Build",site)
    elseif a.tab==2 then B.button(a,"care",x+136,y+h-50,210,61,"Health","heart",m.sick>0 and "gold" or nil)
    else B.button(a,"policy",x+136,y+h-50,210,61,"Policies","scroll") end
    B.button(a,"mood",x+w-136,y+h-50,210,61,"Morale","heart")
    B.done(a)
end
function M.person(a)
    local s,u=a.s,a.ui
    local p=C.getperson(s,a.person)
    local x,y,w,h,cx=B.start(a,p.name,842,614,"people","AGED "..C.age(s,p))
    u:icon(G.homes.portrait(s,p),x+138,y+221,217)
    u:text(role(s,p),x+287,y+130,31,B.gold,"serif","left")
    u:text(current(s,p),x+287,y+180,23,B.text,"regular","left",w-330)
    local trait=D.traits[p.trait]
    u:text(trait.name,x+287,y+239,23,B.light,"bold","left")
    u:text(trait.desc,x+287,y+272,22,B.sub,"regular","left",w-327)
    u:text(p.skill.." skill   "..floor(p.practice).." / 100",x+287,y+320,21,B.green,"bold","left")
    B.progress(u,x+w-147,y+319,214,15,p.practice/100,B.green)
    B.line(u,cx,y+365,w-70)
    local infos={{"Health",Care.percent(p),Care.condition(p)},
        {"Clothes",p.coat>0 and "Coat" or "No coat",p.coat>0 and C.units(p.coat,"day").." left" or "Needs a tailor"},
        {"Home",p.home==0 and "No bed" or D.building[s.map.build[p.home].type].name,p.cold>0 and "Cold" or "Warm"}}
    for i,v in ipairs(infos) do
        local xx=x+(i-.5)*w/3
        u:text(v[1],xx,y+397,19,B.dull,"bold")
        u:text(v[2],xx,y+436,26,i==1 and p.health<30 and B.red or B.text,"bold")
        u:text(v[3],xx,y+472,19,B.sub,"regular",nil,w/3-20)
    end
    u:icon("next",x+w/3-22,y+436,22,B.gold)
    u:hit("care",x+w/6,y+437,w/3-30,118)
    local actions={{"family","Family","familytree"}}
    local skill=G.keepsakes.place(s,p.id)
    if skill or C.adult(s,p) then
        actions[#actions+1]={"my_keepsake:"..p.id,false,skill and G.keepsakes.books[skill].icon or "chest"}
    end
    if p.away then
        actions[#actions+1]={"trails","Expedition","compass","green"}
    else
        if C.adult(s,p) then actions[#actions+1]={"pupil:"..p.id,"Training","school","gold"} end
        actions[#actions+1]={"watch:"..p.id,"Follow","target","green"}
        if p.home>0 then actions[#actions+1]={"members:"..p.home,false,"home"} end
    end
    local each=(w-54)/#actions
    for i,btn in ipairs(actions) do B.button(a,btn[1],x+27+(i-.5)*each,y+h-64,each-10,70,btn[2],btn[3],btn[4]) end
    B.done(a)
end
function M.mood(a)
    local s,u=a.s,a.ui
    local x,y,w,h,cx=B.start(a,"Village morale",997,628,"heart")
    u:text(floor(s.mood).." %",cx,y+133,43,B.gold,"serif")
    B.progress(u,cx,y+188,w*.609,16,s.mood/100,s.mood<35 and B.red or B.green)
    u:text("Moving toward "..floor(s.map.moodtarget).."%   ·   Base morale 38",cx,y+227,21,B.sub)
    local factors={}
    for _,v in ipairs(s.map.morale or {}) do if v[2]~=0 then factors[#factors+1]=v end end
    local first,last=B.pages(a,#factors,10,cx,y+h-54,277)
    for i=first,last do
        local j=i-first
        local col=j%2
        local yy=y+285+floor(j/2)*51
        local xx=x+35+col*w*.482
        local v=factors[i]
        u:text(v[1],xx,yy,21,B.text,"regular","left")
        u:text((v[2]>0 and "+" or "")..v[2],xx+w*.404,yy,23,v[2]>0 and B.green or B.red,"bold","right")
    end
    B.button(a,"policy",x+145,y+h-55,224,62,"Policies","scroll")
    B.button(a,"work",x+w-145,y+h-55,224,62,"People","people")
    B.done(a)
end
function M.warnings(a)
    local s,u=a.s,a.ui
    local x,y,w,h,cx=B.start(a,"Village concerns",872,614,"bell")
    local list=G.warnings(s)
    local first,last=B.pages(a,#list,5,cx,y+h-43,234)
    for i=first,last do
        local e=list[i]
        local yy=y+139+(i-first)*93
        u:rect(cx,yy,w-58,80,B.base,1,10)
        u:icon(e.icon,x+83,yy,54)
        u:text(e.text,x+150,yy,24,B.text,"bold","left",w-421)
        local action=({stores="food",people="work"})[e.action] or e.action
        B.button(a,action,x+w-135,yy,168,60,"Review","next")
    end
    if #list==0 then u:text("All is quiet.",cx,y+h*.5,28,B.sub,"serif") end
    B.done(a)
end
return M

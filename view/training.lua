local G=require("sim.game")
local T,D,C,W=G.training,G.data,G.core,G.world
local B=require("view.widgets")
local floor=math.floor
local M={}
local function campus(s)
    local b=T.teacher(s)
    if b then
        local label=b.staff>0 and "Find teacher" or "Visit "..D.building[b.type].name:lower()
        return "look:"..b.k,label,b.type
    end
    for _,site in ipairs(s.buildings) do
        if not site.done and (site.type=="school" or site.type=="college") then
            return "look:"..site.k,"View site",site.type
        end
    end
    return "browse:school","Build a school","school"
end
local function away(s)
    return s.trip and "Back in "..C.units(s.trip.due-s.day,"day") or "Away from town"
end
function M.roster(a,x,y,w,h,cx)
    local u,s=a.ui,a.s
    local skill=a.focus or D.skills[1]
    local n,capacity,open=T.class(s)
    local summary
    if capacity==0 and n>0 then summary="Reopen a school for "..C.units(n,"student").."."
    elseif capacity==0 then summary="A school opens two seats for apprentices."
    elseif open==0 then summary=C.units(n,"student").."   ·   Lessons on hold"
    else summary=n.." / "..capacity.." seats taken    ·    "..(s.graduates or 0).." courses finished" end
    local left=343
    local rx=x+left+59
    local rw=x+w-rx-30
    local rc=rx+rw/2
    u:rect(rx-18,y+363,1.6,396,B.edge)
    for i,key in ipairs(D.skills) do
        local yy=y+179+(i-1)*60
        local id="specialty:"..key
        local picked=skill==key
        u:rect(x+left/2+26,yy,left,55,(picked or B.down(a,id)) and B.mid or B.ink,1,9)
        if picked then u:rect(x+28,yy,4,40,B.gold,1,2) end
        u:icon(T.trades[key].icon,x+66,yy,43)
        u:text(key,x+111,yy,22,picked and B.gold or B.text,"bold","left")
        u:text(C.units(T.count(s,key),"master"),x+left+9,yy,20,B.green,"regular","right",124)
        u:hit(id,x+left/2+26,yy,left,58)
    end
    local filter=a.classFilter or 1
    B.tabs(a,{"Candidates","In class","Masters"},"class",filter,rc,y+179,rw,58)
    local list=T.roster(s,skill,filter)
    local tip=filter==2 and "All trades   ·   Graduate at "..T.master.." practice" or T.trades[skill].jobs
    u:text(tip,rc,y+237,21,B.paper,"regular","center",rw)
    local first,last=B.pages(a,#list,4,x+w-155,y+h-59,252)
    for i=first,last do
        local b=list[i]
        local p=b.p
        local role=filter==2 and p.course.skill or skill
        local amount=T.level(p,role)
        local yy=y+297+(i-first)*77
        local id="pupil:"..p.id
        u:rect(rc,yy,rw,71,B.down(a,id) and B.mid or B.base,1,8)
        u:icon(G.homes.portrait(s,p),rx+39,yy,61)
        u:text(p.name,rx+83,yy-13,22,B.text,"bold","left",rw-339)
        local detail=p.course and ("Studying "..p.course.skill) or p.calling and ("Prefers "..p.calling) or D.traits[p.trait].name
        local line=C.age(s,p).." yrs   ·   "..detail
        if p.away then line=away(s)
        elseif filter==2 then line=T.lesson_status(s,p) or C.units(p.course.lessons,"lesson").." completed" end
        local goal=filter==2 and T.master or 100
        u:text(line,rx+83,yy+15,19,p.away and B.gold or B.sub,"regular","left",rw-339)
        u:text(role.."   "..floor(amount).." / "..goal,rx+rw-149,yy-11,20,B.light,"bold")
        B.progress(u,rx+rw-149,yy+13,181,11,amount/goal,amount>=T.master and B.green or B.gold)
        u:icon("next",rx+rw-24,yy,24,B.gold)
        u:hit(id,rc,yy,rw,74)
    end
    if #list==0 then
        local t=({"Every available worker knows this trade or is in class.","Choose a candidate to start a course.","Workers become masters at 67 practice."})[filter]
        u:wrap(t,rc,y+379,rw-84,24,B.sub,"regular","center",3,30)
    end
    local key,label,icon=campus(s)
    B.button(a,key,x+left/2+26,y+h-59,left,65,label,icon,"green")
    u:text(summary,rx,y+h-60,21,capacity>0 and open==0 and B.red or B.sub,"regular","left",rw-260)
end
function M.pupil(a)
    local u,s=a.ui,a.s
    local p=C.getperson(s,a.person)
    local skill=D.skills[a.tab]
    local t=T.trades[skill]
    local level=T.level(p,skill)
    local x,y,w,h,cx=B.start(a,p.name,1076,660,"school","TRAINING")
    B.tabs(a,D.skills,"tab",a.tab,cx,y+112,w-38,63)
    local left=x+42
    local wide=w*.4
    local right=x+wide+94
    local rw=x+w-36-right
    local rc=right+rw/2
    u:rect(right-27,y+353,1.6,346,B.edge,.85)
    u:icon(G.homes.portrait(s,p),left+63,y+238,159)
    u:text(C.age(s,p).." years   ·   "..D.traits[p.trait].name,left+146,y+201,22,B.text,"bold","left",wide-147)
    u:text("Current skill",left+146,y+249,19,B.dull,"bold","left")
    u:text(p.skill.."  "..floor(p.practice),left+146,y+285,25,B.light,"bold","left")
    B.line(u,left+wide/2,y+340,wide)
    B.small(u,left,y+381,"PREFERRED WORK")
    u:text(p.calling or "Any trade",left,y+428,34,B.light,"serif","left",wide)
    local preference=p.course and "Training sets a preference for this trade. Leaving early restores the previous preference. Practice stays with the worker."
        or "A preference is free. If a job is urgent or the right workshop is idle, other work comes first."
    u:wrap(preference,left,y+477,wide,21,B.sub,"regular","left",4,25)
    local pref=p.calling==skill
    if p.away and s.trip then
        B.button(a,"trails",left+wide/2,y+h-60,wide,70,"Expedition   ·   "..away(s),"compass","green")
    elseif p.course then
        B.button(a,"class_list",left+wide/2,y+h-60,wide,70,"View class","people","green")
    else
        B.button(a,"preference",left+wide/2,y+h-60,wide,70,pref and "Clear preference" or "Prefer "..skill,"people",not pref and "green")
    end
    local course=p.course
    local ongoing=course and course.skill==skill
    local goal=ongoing and T.master or 100
    u:icon(t.icon,right+34,y+211,64)
    u:text(skill,right+85,y+198,29,B.text,"serif","left",rw-237)
    u:text(floor(level).." / "..goal,right+rw,y+198,23,B.light,"bold","right")
    B.progress(u,right+(rw+85)/2,y+235,rw-85,17,level/goal,level>=T.master and B.green or B.gold)
    u:text(t.jobs,rc,y+282,20,B.sub,"regular","center",rw)
    B.line(u,rc,y+320,rw)
    local record=p.certificates and p.certificates[skill]
    local expert=T.skilled(p,skill)
    local mentor=T.mentor(s,skill,p)
    local ok,why=T.ready(s,p,skill)
    local visit
    if ongoing then
        local status,tip,b=T.lesson_status(s,p)
        visit=b
        B.small(u,right,y+366,"APPRENTICE")
        u:text(C.units(course.lessons,"lesson").." completed",right,y+410,25,B.light,"bold","left",rw)
        u:text(status or mentor and "Mentor   "..mentor.name or "Working with the teacher",right,y+456,21,b and B.red or B.paper,"regular","left",rw)
        u:wrap(tip or "Graduate at 67 practice. Working in this trade counts toward mastery too.",right,y+502,rw,21,B.sub,"regular","left",3,25)
    elseif expert then
        B.small(u,right,y+366,"MASTER OF "..skill:upper(),B.green)
        u:text(record and "Age "..record.age.." at "..record.town or "Trained through work",right,y+409,24,B.light,"bold","left",rw)
        local person=record and (record.mentor or record.teacher)
        local desc=(person and "Taught by "..person..". " or "").."Masters help other apprentices. Skills stay with workers who change jobs or move to another town."
        u:wrap(desc,right,y+461,rw,22,B.sub,"regular","left",4,26)
    else
        B.small(u,right,y+363,"TUITION")
        B.cost(u,t.cost,right,y+413,rw*.58,38,s)
        u:icon("book",right+rw*.59,y+413,35)
        u:text("2 knowledge",right+rw*.59+28,y+413,21,s.ideas<2 and B.red or B.text,"bold","left",rw*.41-28)
        local tip=mentor and (mentor.name.." will mentor for 2 extra practice.") or "A local master gives 2 extra practice."
        u:wrap("Mastery at 67. A school lesson gives 4 practice and a college seminar gives 10. "..tip,right,y+463,rw,21,B.paper,"regular","left",4,25)
    end
    local id=ongoing and "withdraw" or course and "class_now" or expert and "back" or "enrol"
    local label=ongoing and "Leave course" or course and "Studying "..course.skill or expert and "Done" or why
    if id=="enrol" and not ok and not p.away then
        local n,seats,open=T.class(s)
        if seats==0 or n<seats and open==0 then
            local key,text,icon=campus(s)
            B.button(a,key,rc,y+h-60,rw,70,text,icon,"green")
            B.done(a);return
        elseif n>=seats then
            B.button(a,"class_list",rc,y+h-60,rw,70,"All seats taken   ·   View class","school","green")
            B.done(a);return
        end
    end
    if visit then
        B.button(a,"look:"..visit.k,rc-rw*.25,y+h-60,rw*.48,70,D.building[visit.type].name,"target","green")
        B.button(a,id,rc+rw*.25,y+h-60,rw*.48,70,label,nil,"red")
    else
        B.button(a,id,rc,y+h-60,rw,70,label,expert and "check" or "school",ongoing and "red" or (ok or course or expert) and "gold" or "muted")
    end
    B.done(a)
end
return M

local G=require("sim.game")
local D,C,W,E,S=G.data,G.core,G.world,G.work,G.story
local B=require("view.widgets")
local M={}
local floor,ceil,max,min=math.floor,math.ceil,math.max,math.min
local bookmarks={
    {"charter","Charter","scroll","Milestones & rewards"},
    {"knowledge","Knowledge","book","Skills & new buildings"},
    {"policy","Policies","hall","Meals, fuel & work"},
    {"trails","Expeditions","camp","Recover valley relics"},
    {"journal","Journal","bell","Village events"},
    {"ledger","Ledger","folio","Seasonal reports"}
}
function M.council(a)
    local s,u=a.s,a.ui
    local x,y,w,h,cx=B.start(a,"Council",992,625,"tool_council",s.name)
    local step=(w-48)/3
    for i,v in ipairs(bookmarks) do
        if i==1 and not S.chapter(s) then
            v={"projects","Civic chapters",D.monuments[s.province],s.chapterwork.stage.." of 6 complete"}
        elseif v[1]=="knowledge" and s.research then
            v={"knowledge","Knowledge","book","Studying "..D.tech[s.research.id].name}
        end
        local xx=x+24+((i-1)%3+.5)*step
        local yy=y+204+floor((i-1)/3)*204
        B.card(u,xx,yy,step-15,189,B.down(a,v[1]) and B.mid or B.base,B.edge)
        u:icon(v[3],xx,yy-40,80,v[3]=="stores" and B.gold or nil)
        u:text(v[2],xx,yy+26,27,B.text,"serif","center",step-25)
        u:text(v[4],xx,yy+60,19,B.sub,"regular","center",step-25)
        u:hit(v[1],xx,yy,step-12,191)
    end
    if s.chapterwork.stage>0 then
        B.button(a,"commons",x+w*.253,y+h-64,w*.408,72,"Commons","station","green")
    else
        u:text(s.ideas.." knowledge    ·    "..C.units(s.relics,"relic").."    ·    "..C.units(s.winters,"winter"),x+39,y+h-64,21,B.gold,"bold","left",w*.48)
    end
    B.button(a,"roads",x+w*.756,y+h-64,w*.413,72,"Lantern Roads","chart","gold")
    B.done(a)
end
function M.charter(a)
    local s,u=a.s,a.ui
    local current=S.chapter(s)
    if not current then return require("view.projects").projects(a) end
    local rows,focus=S.charter.report(s)
    local x,y,w,h,cx=B.start(a,"Valley charter",1024,664,"scroll","CHAPTER "..s.chapter.." OF "..#S.chapters)
    u:icon(current.icon,x+135,y+193,170)
    u:text(current.name,x+250,y+119,33,B.gold,"serif","left",w-302)
    u:text(current.tip,x+250,y+167,23,B.text,"bold","left",w-295)
    u:wrap(current.text,x+250,y+207,w-295,22,B.sub,"regular","left",3,27)
    local instruction=current.any and "Complete any one" or #rows>1 and "Complete all" or "Progress"
    u:text(instruction,x+40,y+305,21,B.gold,"bold","left")
    u:text("Reward   +"..current.ideas.." knowledge    +"..current.silver.." silver",x+w-40,y+305,21,B.gold,"bold","right")
    local step=(w-62)/#rows
    for i,row in ipairs(rows) do
        local mid=x+31+step*(i-.5)
        local yy=y+386
        local key="goal:"..i
        local width=step-14
        local ink=row.ready and B.green or B.text
        B.card(u,mid,yy,width,104,row.ready and B.leaf or B.down(a,key) and B.mid or B.base,row.ready and B.green or B.edge)
        local left=mid-width/2
        local narrow=#rows>2
        u:icon(row.icon,left+(narrow and 31 or 52),yy-7,narrow and 45 or 72)
        u:text(row.name,left+(narrow and 61 or 104),yy-21,22,ink,"bold","left",width-(narrow and 94 or 149))
        u:text(floor(row.n).." / "..row.need,left+(narrow and 61 or 104),yy+10,23,ink,"bold","left",width-(narrow and 94 or 149))
        u:icon(row.ready and "check" or "next",mid+width/2-24,yy-5,26,ink)
        B.progress(u,mid,yy+34,width-35,11,row.n/max(1,row.need),B.green)
        if not row.ready then u:hit(key,mid,yy,width,104,row.action,nil,row.label) end
    end
    local line,ink
    if not focus then
        line=a.speed==0 and "Ready for the next dawn. Press play to continue." or "Ready for the next dawn."
        ink=B.green
    elseif focus.site then
        local b=focus.site
        line=D.building[b.type].name.."   ·   "..floor(100*(1-b.remaining/b.work)).."% built   ·   "..C.units(b.staff,"builder")
        if a.speed==0 then line=line.."   ·   Press play to work" end
        ink=B.green
    elseif focus.beds then
        local arrivals=s.policy.arrivals
        line=focus.beds.." beds for "..focus.need.." settlers   ·   Visitors "
        if arrivals then
            local day=S.next_visit(s)
            line=line..(arrivals=="safe" and "Auto" or "Ask").."   ·   "..C.date({day=day}).." in "..C.units(day-s.day,"day")
        else
            line=line.."Off   ·   Enable visitors in Policies"
        end
    else
        local after=S.chapters[s.chapter+1]
        line=after and "Next   ·   "..after.tip or "Last chapter   ·   Seal the charter"
    end
    u:text(line,cx,y+477,22,ink or B.sub,"bold",nil,w-80)
    local segment=(w-78)/#S.chapters
    for i=1,#S.chapters do
        local xx=x+39+(i-.5)*segment
        u:rect(xx,y+517,segment-5,11,i<s.chapter and B.green or i==s.chapter and B.gold or "CFAB76",1,4)
        if i==s.chapter then u:box("lozenge",xx,y+517,14,9,B.cream) end
    end
    local beginner=s.chapter<=6
    local offset=beginner and (w-76)/3 or 176
    local width=beginner and offset-18 or 319
    if focus then
        B.button(a,focus.action,cx-offset,y+h-74,width,69,focus.label,focus.site and "target" or focus.icon,"gold")
    else
        B.button(a,"return_village",cx-offset,y+h-74,width,69,"Back to town","home","gold")
    end
    if beginner then B.button(a,"guide",cx,y+h-74,width,69,"Field guide","tool_help") end
    B.button(a,"council",cx+offset,y+h-74,width,69,"Council","hall")
    B.done(a)
end
function M.knowledge(a)
    local u,s=a.ui,a.s
    local x,y,w,h,cx=B.start(a,"Knowledge",1111,677,"book",s.ideas.." AVAILABLE")
    B.tabs(a,{"Land","Craft","Society","Industry","Letters","Invention"},"tab",a.tab,cx,y+109,w-64,57)
    local list=D.branches[a.tab].ids
    local progress,leftTicks=C.research_progress(s,a.part)
    local step=(w-43)/2
    for i,key in ipairs(list) do
        local tech=D.tech[key]
        local xx=x+21.5+((i-1)%2+.5)*step
        local yy=y+226+floor((i-1)/2)*145
        local left=xx-step/2+24
        local got=s.tech[key]
        local active=s.research and s.research.id==key
        local blocked=tech.need and not s.tech[tech.need]
        local afford,why=C.study(s,key)
        B.card(u,xx,yy,step-13,134,got and "C3CF91" or active and B.panel or B.base,(active or a.focus==key) and B.gold or got and "6D8741" or B.edge)
        u:icon(tech.icon,left+41,yy-4,83,blocked and "A8B9AE" or "FFFFFF")
        u:text(tech.name,left+102,yy-39,23,got and B.green or B.text,"bold","left",step-271)
        u:wrap(tech.desc,left+102,yy-1,step-155,19,B.sub,"regular","left",2,21)
        if got then u:icon("check",xx+step/2-53,yy-36,30,B.green)
        elseif active then
            u:text("Studying",xx+step/2-30,yy-39,19,B.green,"bold","right")
            B.progress(u,left+102+(step-152)/2,yy+45,step-152,13,progress,B.green)
        else
            local note=C.units(tech.days,"day").."  ·  "..(afford and "Ready to study" or why)
            u:text(note,left+102,yy+45,18,afford and B.green or B.gold,"regular","left",step-152)
            B.button(a,"examine:"..key,xx+step/2-78,yy-38,98,49,tostring(tech.cost),"book",afford and "gold" or "muted")
        end
        u:hit("examine:"..key,xx,yy,step-14,134)
    end
    if s.research then
        local t=D.tech[s.research.id]
        local yy=y+h-47
        B.card(u,cx,yy,w-56,65,B.base,B.edge)
        u:icon("book",x+63,yy,42)
        u:text("Studying "..t.name,x+97,yy,21,B.text,"bold","left",w*.34)
        u:text(floor(progress*100).."%   ·   "..C.units(ceil(leftTicks/D.ticks),"day").." left",cx,yy,20,B.green,"bold")
        u:text("Time pauses in menus",x+w-84,yy,19,B.sub,"regular","right")
        u:icon("next",x+w-56,yy,23,B.gold)
        u:hit("examine:"..t.id,cx,yy,w-56,65)
    else
        u:text("Earn knowledge each season, at schools, through requests and by searching ruins.",cx,y+h-47,20,B.sub,"regular",nil,w-69)
    end
    B.done(a)
end
function M.discovery(a)
    local s,u=a.s,a.ui
    local t=D.tech[a.focus]
    local got=s.tech[a.focus]
    local active=s.research and s.research.id==a.focus
    local x,y,w,h,cx=B.start(a,t.name,936,657,t.icon,got and "LEARNED" or active and "STUDYING" or "DISCOVERY")
    local wide=w*.47
    local left=x+wide/2+10
    u:icon(t.icon,left,y+208,199)
    u:wrap(t.desc,left,y+346,wide-42,24,B.text,"regular","center",4,28)
    if active then
        local progress,remaining=C.research_progress(s,a.part)
        u:text(floor(progress*100).."%   ·   "..C.units(ceil(remaining/D.ticks),"day").." left",left,y+461,23,B.green,"bold")
        B.progress(u,left,y+493,wide-75,18,progress,B.green)
        u:text("Time pauses in menus",left,y+534,20,B.sub)
    elseif not got then
        B.line(u,left,y+459,wide-75)
        u:text(C.units(t.days,"day").." of study",left,y+497,26,B.gold,"bold")
        u:text("One study at a time in each town",left,y+534,20,B.sub)
    end
    u:rect(x+wide+17,y+331,1.5,441,B.edge)
    local xx=x+wide+44
    local tw=w-wide-80
    B.small(u,xx,y+121,got and "MASTERED" or active and "REQUIREMENTS MET" or "REQUIREMENTS")
    for i,r in ipairs(C.requirements(s,t)) do
        local yy=y+121+i*55
        local full=got or active or r.ok
        u:icon(r.icon,xx+19,yy,39)
        u:text(r.text,xx+49,yy,20,full and B.text or B.gold,"bold","left",tw-88)
        if full then u:icon("check",xx+tw-11,yy,26,B.green)
        elseif i==1 and t.need then
            u:icon("next",xx+tw-11,yy,24,B.gold)
            u:hit("examine:"..t.need,xx+tw*.5,yy,tw+12,56)
        end
    end
    u:text(s.ideas.." knowledge  ·  "..floor(s.stock.coin).." silver",xx,y+534,21,B.sub,"regular","left",tw)
    local ok=C.study(s,a.focus)
    if got then
        if D.building[t.icon] and D.building[t.icon].tech==a.focus then
            B.button(a,"browse:"..t.icon,cx,y+h-61,w-66,69,"View plans","build","green")
        else B.button(a,"back",cx,y+h-61,w-66,69,"Done","check","green") end
    elseif active then
        B.button(a,"resume_study",cx,y+h-61,w-66,69,a.speed==0 and "Resume time in the village" or "Return to village","play","green")
    elseif t.need and not s.tech[t.need] then
        B.button(a,"examine:"..t.need,cx,y+h-61,w-66,69,"See "..D.tech[t.need].name,D.tech[t.need].icon,"green")
    elseif s.research then
        local current=D.tech[s.research.id]
        B.button(a,"examine:"..current.id,cx,y+h-61,w-66,69,"Now studying "..current.name,"book","green")
    else
        B.button(a,"learn:"..a.focus,cx,y+h-61,w-66,69,"Study "..t.name.."   ·   "..C.units(t.days,"day"),"book",ok and "gold" or "muted")
    end
    B.done(a)
end
local policies={
    {"ration","Meals",{"Lean","Regular","Generous"},"Lean saves 20% food. Larger portions lift morale."},
    {"heat","Hearths",{"Cool","Even","Toasty"},"Cool saves 20% fuel. Warmer homes lift morale."},
    {"shift","Shifts",{"Short","Normal","Long"},"Long days raise output at a cost to morale."},
    {"builders","Work crews",{"1","2","3"},"Hands reserved for construction and gathering."},
    {"reserve","Fuel reserve",{"0","30","60"},"Set aside firewood for homes in cold weather."}
}
function M.policy(a)
    local u,s=a.ui,a.s
    local x,y,w,h,cx=B.start(a,"Village policies",1077,673,"hall","TAKES EFFECT TODAY")
    for i,r in ipairs(policies) do
        local yy=y+133+(i-1)*91
        u:text(r[2],x+36,yy-16,24,B.text,"bold","left",w*.46)
        u:text(r[4],x+36,yy+16,19,B.sub,"regular","left",w*.469)
        local p=s.policy[r[1]]
        local ix=r[1]=="reserve" and 1+p/30 or p
        B.tabs(a,r[3],"policy_"..r[1],ix,x+w*.744,yy,w*.457,63)
        B.line(u,cx,yy+45,w-70)
    end
    for i,q in ipairs({{"arrivals","Visitors"},{"family","Births"},{"quiet","Skip events"}}) do
        local p=s.policy[q[1]]
        local status=p and "On" or "Off"
        if q[1]=="arrivals" and p then status=p=="safe" and "Auto" or "Ask" end
        B.button(a,"policyset:"..q[1],x+(i-.5)*w/3,y+h-90,w*.286,62,q[2].."  "..status,nil,p and "green" or nil)
    end
    u:text("Auto needs beds, warm homes, 57 morale, 21 days of food after spoilage and 16 days of fuel.",cx,y+h-34,19,B.sub,nil,nil,w-68)
    B.done(a)
end
function M.trails(a)
    local u,s=a.ui,a.s
    local x,y,w,h,cx=B.start(a,"Expeditions",1091,678,"compass",s.relics.." OF "..#S.routes.." RELICS")
    local left=x+29
    local width=w*.348
    for i,r in ipairs(S.routes) do
        local yy=y+139+(i-1)*89
        local chosen=i==(a.route or 1)
        B.card(u,left+width*.5,yy,width,79,chosen and B.mid or B.base,chosen and B.gold or B.edge)
        u:icon(r.icon,left+48,yy,63)
        u:text(r.name,left+94,yy-12,23,chosen and B.light or B.text,"bold","left")
        local state=s.boons[r.boon] and "Recovered" or r.days.." days"
        if s.trip and s.trip.id==i then state="On the trail" end
        u:text(state,left+94,yy+17,19,s.boons[r.boon] and B.green or B.sub,"regular","left")
        u:hit("route:"..i,left+width*.5,yy,width+1,83)
    end
    local r=S.routes[a.route or 1]
    local xx=left+width+48
    local ww=x+w-xx-48
    local mid=xx+ww*.5
    u:text(r.name,xx,y+136,34,B.gold,"serif","left")
    u:text(r.days.." days  ·  2 adults",x+w-46,y+138,21,B.sub,"bold","right")
    u:wrap(r.desc,xx,y+192,ww,22,B.text,"regular","left",3,27)
    local travelling=s.trip and s.trip.id==a.route
    B.small(u,xx,y+296,travelling and "PACKED FOR THE TRIP" or "SUPPLIES")
    B.cost(u,r.need,xx,y+341,ww,41,not travelling and s)
    B.line(u,mid,y+387,ww)
    B.small(u,xx,y+420,s.boons[r.boon] and "RETURN CARGO" or "RELIC   ·   "..r.relic:upper())
    B.cost(u,r.gift,xx,y+468,ww,38)
    local has=W.count(s,"camp")>0
    if s.trip then
        local current=S.routes[s.trip.id]
        u:text(current.name.."   ·   Home in "..C.units(s.trip.due-s.day,"day"),mid,y+522,22,B.light,"bold",nil,ww)
        B.progress(u,mid,y+554,ww,16,1-(s.trip.due-s.day)/current.days)
        for i,id in ipairs({s.trip.first,s.trip.second}) do
            local p=C.getperson(s,id)
            if p then
                B.button(a,"person:"..id,mid+(i-1.5)*(ww+12)*.5,y+610,(ww-12)*.5,65,
                    p.name,G.homes.portrait(s,p))
            end
        end
    else
        local ok,note,first,second=S.can_travel(s,a.route or 1)
        u:text(ok and (first.name.." and "..second.name.." are ready") or note,mid,y+535,21,
            ok and B.green or has and B.red or B.sub,"bold",nil,ww)
        B.button(a,has and "expedition" or "browse:camp",mid,y+h-76,ww,69,has and "Send a party" or "Trail camp","compass",(not has or ok) and "gold" or "muted")
    end
    B.done(a)
end
function M.journal(a)
    local u,s=a.ui,a.s
    local x,y,w,h,cx=B.start(a,"Journal",1060,669,"scroll","RECENT EVENTS")
    local first,last=B.pages(a,#s.journal,6,cx,y+h-42,253)
    for i=first,last do
        local r=s.journal[i]
        local yy=y+128+(i-first)*80
        u:icon(r.kind=="cold" and "snow" or r.kind or "bell",x+66,yy,47,r.kind=="cold" and B.aqua or "FFFFFF")
        u:text(C.date(r),x+122,yy,18,B.gold,"bold","left",201)
        u:wrap(r.text,x+335,yy-10,w-431,20,B.text,"regular","left",2,23)
        if r.person and C.getperson(s,r.person) then
            u:icon("next",x+w-57,yy,27,B.gold)
            u:hit("person:"..r.person,cx,yy,w-60,71)
        elseif r.keepsake or r.trail then
            u:icon("next",x+w-57,yy,27,B.gold)
            u:hit("entry:"..i,cx,yy,w-60,71)
        elseif r.fields then
            u:icon("next",x+w-57,yy,27,B.gold)
            u:hit("farms:"..i,cx,yy,w-60,71)
        elseif r.k then
            u:icon("target",x+w-57,yy,32,B.dull)
            u:hit("goto:"..r.k,cx,yy,w-60,71)
        end
        B.line(u,cx,yy+36,w-65)
    end
    B.done(a)
end
return M

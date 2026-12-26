local G=require("sim.game")
local D,C,W,E=G.data,G.core,G.world,G.work
local B=require("view.widgets")
local M={}
local labels={{},{}}
for i,g in ipairs(D.build_groups) do
    local list=labels[i>6 and 2 or 1]
    list[#list+1]=g.name
end
function M.build(a)
    local u,s=a.ui,a.s
    local x,y,w,h,cx=B.start(a,"Build",1134,678,"build")
    local shelf=a.group>6 and 2 or 1
    B.tabs(a,{"Village","Industry"},"shelf",shelf,x+w-338,y+39,461,59)
    local group=D.build_groups[a.group]
    local selected=a.plan or group.ids[1]
    B.tabs(a,labels[shelf],"group",shelf==1 and a.group or a.group-6,cx,y+109,w-35,61,shelf==1 and 0 or 6)
    local across=#group.ids>6 and 4 or 3
    local step=(w-36)/across
    local tall=(h-320)/2
    local icon=math.min(tall*.57,104)
    for i,id in ipairs(group.ids) do
        local d=D.building[id]
        local px=x+18+((i-1)%across+.5)*step
        local py=y+151+(math.floor((i-1)/across)+.5)*tall
        local chosen=id==selected
        local key="plan:"..id
        local locked=d.tech and not s.tech[d.tech]
        local can=E.available(s,id)
        B.card(u,px,py,step-12,tall-12,chosen and B.mid or B.base,chosen and B.gold or B.edge)
        if chosen then
            u:box("glow",px,py-23,step*.876,tall*.8,"B6B475",.25)
            u:icon("check",px+step/2-34,py-tall*.5+33,24,B.light)
        end
        u:icon(id,px,py-29,icon,locked and "ADC2BD" or "FFFFFF")
        u:text(d.name,px,py+tall*.181,24,chosen and B.light or B.text,"bold",nil,step-31)
        if locked then
            u:text(D.tech[d.tech].name,px,py+tall*.35,19,B.dull,"regular",nil,step-45)
            u:icon("book",px-step*.5+37,py-tall*.5+35,31)
        else
            B.cost(u,d.cost,px,py+tall*.343,step-40,27,s,true)
        end
        u:hit(key,px,py,step-7,tall-6)
    end
    local d=D.building[selected]
    local ok,reason=E.available(s,selected)
    local lock=d.tech and not s.tech[d.tech]
    local yy=y+h-84
    B.line(u,cx,yy-76,w-46)
    u:text(d.name,x+31,yy-43,28,B.gold,"serif","left",310)
    local meta=C.units(d.labor,"worker-day")..(d.jobs==1 and "   ·   1 worker" or d.jobs>1 and "   ·   Up to "..d.jobs.." workers" or "")
    u:text(meta,x+w-303,yy-39,19,B.dull,"bold","right",w-610)
    u:wrap(d.desc,x+31,yy-4,w-337,22,B.sub,"regular","left",3,25)
    B.button(a,lock and "study_plan" or "prepare",x+w-149,yy-3,235,69,lock and "Research" or "Choose site",lock and "book" or "next",lock and "green" or ok and "gold" or "muted")
    if not ok then u:text(reason,x+w-149,yy+50,19,lock and B.gold or B.red,"bold",nil,260) end
    B.done(a)
end
return M

local G=require("sim.game")
local D,C,W,E=G.data,G.core,G.world,G.work
local B=require("view.widgets")
local Plans=require("main.blueprint")
local Neighbours=require("view.neighbourhoods")
local M={}
local labels={{},{}}
for i,g in ipairs(D.build_groups) do
    local list=labels[i>6 and 2 or 1]
    list[#list+1]=g.name
end
function M.build(a)
    local u,s=a.ui,a.s
    local x,y,w,h,cx=B.start(a,"Build",1134,678,"tool_build")
    if s.blueprint then
        local p=s.blueprint
        local ready=E.available(s,p.id) and W.allowed(s,p.id,p.k,p.recipe)
        B.button(a,"blueprint",x+344,y+39,248,56,ready and "Site ready" or "Pinned site","flag",ready and "green" or "gold")
    end
    local shelf=a.group>6 and 2 or 1
    B.tabs(a,{"Village","Industry"},"shelf",shelf,x+w-338,y+39,461,59)
    local group=D.build_groups[a.group]
    local selected=a.plan or group.ids[1]
    B.tabs(a,labels[shelf],"group",shelf==1 and a.group or a.group-6,cx,y+109,w-35,61,shelf==1 and 0 or 6)
    local across=#group.ids>6 and 4 or 3
    local step=(w-36)/across
    local tall=(h-350)/2
    local icon=math.min(tall*.57,104)
    for i,id in ipairs(group.ids) do
        local d=D.building[id]
        local px=x+18+((i-1)%across+.5)*step
        local py=y+151+(math.floor((i-1)/across)+.5)*tall
        local chosen=id==selected
        local key="plan:"..id
        local locked=d.tech and not s.tech[d.tech]
        B.card(u,px,py,step-12,tall-12,chosen and B.mid or B.base,chosen and B.gold or B.edge)
        if chosen then
            u:box("glow",px,py-23,step*.876,tall*.8,"B6B475",.25)
            u:icon("check",px+step/2-34,py-tall*.5+33,24,B.light)
        end
        u:figure(B.source(id,a.methods.field or "roots"),px,py-25,icon,locked and "A99076" or "FFFFFF")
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
    local ok,reason,missing=E.available(s,selected)
    local lock=d.tech and not s.tech[d.tech]
    local yy=y+h-84
    local hint=Neighbours.hint(selected)
    local title=yy-(hint and 76 or 55)
    B.line(u,cx,yy-106,w-46)
    u:text(d.name,x+31,title,28,B.gold,"serif","left",310)
    local meta=C.units(d.labor,"worker-day")..(d.jobs==1 and "   ·   1 worker" or d.jobs>1 and "   ·   Up to "..d.jobs.." workers" or "")
    u:text(meta,x+w-303,title+4,19,B.dull,"bold","right",w-610)
    if hint then u:text(hint,x+31,yy-41,21,B.green,"bold","left",w-337) end
    if selected=="field" then
        local crop=a.methods.field or "roots"
        local days=G.crops.sowing_days(s,{type="field",sown=0})
        local note=days==0 and "Plant next spring" or "Sow by Summer 12"
        u:text(note,x+31,yy+9,21,B.sub,"bold","left",205)
        B.tabs(a,{"Roots","Grain","Flax"},"field_crop",crop=="flax" and 3 or crop=="grain" and 2 or 1,
            x+247+(w-551)/2,yy+9,w-551,58)
    elseif not lock and d.recipes and #d.recipes>1 then
        local n=G.supply.initial(selected,a.methods[selected])
        local names={}
        for i,r in ipairs(d.recipes) do names[i]=r.label end
        local r=E.recipe(s,{type=selected},n)
        local split=x+w-571
        local width=split-x-45
        B.tabs(a,names,"build_method",n,x+26+width/2,yy+8,width,57)
        if next(r.need) then
            B.cost(u,r.need,split+70,yy+8,145,31,s,true,true)
            u:icon("arrow",split+156,yy+8,26,B.gold)
            B.cost(u,r.out,split+222,yy+8,94,31,nil,true)
        elseif next(r.out) then
            u:text(selected=="forester" and "Per cut" or "Per batch",split+12,yy+8,21,B.sub,"bold","left")
            B.cost(u,r.out,split+129,yy+8,117,31)
        else
            u:text("Grow trees only",split+129,yy+8,21,B.sub,"bold")
        end
    else
        u:wrap(C.building_description(s,selected),x+31,yy-4,w-337,22,B.sub,"regular","left",missing and 2 or 3,25)
    end
    local find=not a.anchor and (selected=="mine" or selected=="quarry" or d.terrain=="wood")
    if missing then
        B.button(a,"prepare",x+w-149,yy-37,235,57,find and "Find site" or "Preview site","target","gold")
        B.button(a,"materials",x+w-149,yy+31,235,57,"Materials",missing,"green")
        u:text(reason,x+31,yy+51,19,B.red,"bold","left",w-337)
    else
        B.button(a,lock and "study_plan" or "prepare",x+w-149,yy-3,235,69,lock and "Research" or find and "Find site" or "Choose site",lock and "book" or find and "target" or "next",lock and "green" or ok and "gold" or "muted")
        if not ok then u:text(reason,x+w-149,yy+50,19,lock and B.gold or B.red,"bold",nil,260) end
    end
    B.done(a)
end
function M.materials(a)
    local u,s,q=a.ui,a.s,a.topic
    local d=D.building[q.id]
    local same=Plans.same(s,q)
    local label=same and (a.speed==0 and "PAUSED  ·  PINNED SITE" or "PINNED SITE") or "PLANNING"
    local x,y,w,h,cx=B.start(a,"Building materials",978,652,"tool_build",label)
    local valid,note=true,nil
    if q.k then valid,note=W.allowed(s,q.id,q.k,q.recipe) end
    local ok,why,missing=E.available(s,q.id)
    if not ok and not missing then valid=false;note=why end
    local status=not valid and note or ok and "Materials ready" or why
    u:figure(B.source(q.id,q.crop or "roots"),x+86,y+151,110)
    local title=q.id=="field" and D.item[q.crop or "roots"].name.." field" or d.name
    if d.recipes and #d.recipes>1 then
        title=title.."  ·  "..d.recipes[G.supply.initial(q.id,q.recipe)].label
    end
    u:text(title,x+174,y+125,30,B.text,"serif","left",w-431)
    u:text(status,x+174,y+169,22,valid and ok and B.green or B.red,"bold","left",w-431)
    if q.k then
        local tx,ty=W.xy(q.k)
        u:text("Site   "..tx..", "..ty,x+w-45,y+146,21,B.gold,"bold","right")
    end
    local list={}
    for _,id in ipairs(D.stock_order) do
        if (d.cost[id] or 0)>0 then list[#list+1]=id end
    end
    local step=math.min(100,312/#list)
    for i,id in ipairs(list) do
        local yy=y+358+(i-(#list+1)*.5)*step
        local n,need=math.floor(s.stock[id]+1e-6),d.cost[id]
        local ready=n>=need
        B.card(u,cx,yy,w-60,step-6,B.base,B.edge)
        u:icon(id,x+81,yy,52)
        u:text(D.item[id].name,x+123,yy,23,B.text,"bold","left",199)
        u:text(n.." / "..need,x+407,yy-10,21,ready and B.green or B.red,"bold",nil,148)
        B.progress(u,x+407,yy+15,149,11,n/need,B.green)
        if ready then u:icon("check",x+528,yy,32,B.green)
        elseif id=="log" or id=="stone" then
            B.button(a,"locate:"..id,x+w-327,yy,176,56,id=="log" and "Find tree" or "Find stone","target")
        end
        local coin=id=="coin"
        B.button(a,coin and "accounts:coin" or "supply:"..id,x+w-137,yy,171,56,coin and "Treasury" or "Supply","next",not ready and "green" or nil)
    end
    local help=q.k and "A pin remembers this location. Land and supplies stay available until you build."
        or "Preview a site to pin it while you gather supplies."
    if same and s.blueprint.pause then
        help="Time will pause once when you can build. Supplies stay available to the town."
    end
    if same and (s.blueprint.pause or valid and missing) then
        local armed=s.blueprint.pause
        B.button(a,"drop_site",cx-316,y+h-62,243,65,"Unpin","flag")
        B.button(a,"pause_site",cx-31,y+h-62,303,65,armed and "Cancel pause" or "Pause when ready","clock",armed and "select" or "green")
        B.button(a,"visit_site",cx+289,y+h-62,295,65,"View site","target","gold")
    elseif q.k then
        B.button(a,same and "drop_site" or "pin_site",cx-170,y+h-62,311,65,same and "Unpin" or "Pin site","flag",not same and not valid and "muted" or nil)
        B.button(a,"visit_site",cx+170,y+h-62,311,65,"View site","target","gold")
    else
        B.button(a,"visit_site",cx,y+h-62,311,65,"Preview site","target","gold")
    end
    u:text(help,cx,y+538,20,B.sub,"regular",nil,w-72)
    B.done(a)
end
return M

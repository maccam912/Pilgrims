-- One spread per link, with a real workshop on the right and a diagram of
-- the selected batch on the left. A tap on an ingredient turns to its spread.
local B=require("view.widgets")
local G=require("sim.game")
local D,C,E,Q,W=G.data,G.core,G.work,G.supply,G.world
local M={}
local min,max,floor=math.min,math.max,math.floor
local function recipe(a,f,x,y,w)
    local u,s=a.ui,a.s
    local n=#Q.sources[f.id]
    local mid=x+w/2
    local r=f.recipe
    if n>1 then
        B.button(a,"method:-1",x+31,y+140,62,61,false,"back","plain")
        B.button(a,"method:1",x+w-31,y+140,62,61,false,"next","plain")
    end
    local label=f.label
    local detail=r and string.format("%.2f worker-days",r.days) or "One harvest"
    if n>1 then detail=detail.."    ·    "..f.route.index.." / "..n end
    u:text(label,mid,y+119,31,B.light,"serif",nil,w-141)
    u:text(detail,mid,y+158,21,B.sub,"regular",nil,w-125)
    B.line(u,mid,y+192,w-8)
    local items=#f.inputs
    local yc=y+358
    local ox=x+w-70
    local output=f.output and "+"..f.output or "Harvest"
    if items>0 then
        local width=w-187
        local step=min(91,315/items)
        local hub=x+width+14
        if items>1 then u:rect(hub,yc,3,step*(items-1),B.brass) end
        u:icon("arrow",hub+23,yc,36,B.gold)
        for i,t in ipairs(f.inputs) do
            local row=yc+(i-(items+1)/2)*step
            local key="supply:"..t.id
            local ok=t.missing==0
            local detail,ready
            if not ok and t.home>t.keep and s.stock[t.id]>=t.need then detail="Home fuel reserved"
            elseif not ok and t.keep>0 and s.stock[t.id]>=t.need then detail=t.keep.." reserved"
            elseif not ok and t.cargo>=t.missing then detail=floor(t.cargo).." arriving";ready=true
            elseif not ok then detail,ready=Q.status(s,t.id,E)
            else detail=t.keep>0 and t.keep.." reserved" or "In store" end
            u:rect(hub-8,row,17,3,B.brass)
            B.card(u,x+width*.5,row,width,step-5,B.down(a,key) and B.mid or B.ink,ok and B.edge or B.rust)
            u:icon(t.id,x+39,row,56)
            u:text(D.item[t.id].name,x+76,row-15,22,B.text,"bold","left",width-213)
            u:text(detail,x+76,row+15,19,(ok and B.sub or ready and B.aqua or B.red),"regular","left",width-115)
            u:text(floor(t.free).." / "..t.need,x+width-32,row-14,22,ok and B.green or B.red,"bold","right",96)
            u:icon("next",x+width-16,row,18,B.gold)
            u:hit(key,x+width*.5,row,width,step-2)
        end
    else
        local kind=B.source(f.kind,f.id)
        u:figure(kind,x+w*.304,yc-39,155)
        u:icon("arrow",x+w*.623,yc-39,42,B.gold)
        local desc=f.building.desc
        local b=f.example
        if f.kind=="forester" and b and (Q.matches(b,f.route) or b.recipe==2) then
            local _,advice=Q.forester(s,b,E.block(s,b))
            if advice then desc=advice;output=f.output.." per cut" end
        end
        u:wrap(desc,mid,yc+69,w-45,21,B.sub,"regular","center",3,26)
        yc=yc-39
    end
    u:box("glow",ox,yc-14,153,158,"FFF5C1",.81)
    u:icon(f.id,ox,yc-22,94)
    u:text(output,ox,yc+53,26,B.light,"bold",nil,132)
    u:hit("stock:"..f.id,ox,yc,137,164,nil,nil,"Production target")
    local free=floor(C.spare(s,f.id))
    local reserve=C.reserve(s,f.id)
    local held=min(reserve,floor(s.stock[f.id]))
    local saved=held<reserve and held.." of "..reserve.." reserved" or reserve.." reserved"
    local line=free.." free    ·    "..saved.."    ·    "..floor(s.map.cargo[f.id] or 0).." in transit"
    local skill=s.map.patrons and s.map.patrons[f.id]
    u:text(line,mid,y+(skill and 516 or 542),20,B.sub,"regular",nil,w-5)
    if skill then
        local q=skill.offer
        local text=q.lesson.."    +"..q.extra.." every "..(skill.interval==4 and "4th" or "2nd").." batch"
        u:icon("hamlet",x+39,y+553,43)
        u:text(text,x+74,y+552,21,B.green,"bold","left",w-118)
        u:icon("next",x+w-31,y+552,21,B.green)
        u:hit("hamlet:"..skill.from.source,mid,y+553,w,52)
    end
end

local function works(a,f,x,y,w)
    local u,s=a.ui,a.s
    local mid=x+w/2
    local sites=f.sites
    u:figure(B.source(f.kind,f.id),x+48,y+138,88)
    u:text(f.building.name,x+114,y+117,29,B.text,"serif","left",w-133)
    local caption=C.units(f.staff,"worker").." here    ·    "..C.units(f.want,"post")
    if #sites>1 then caption=C.units(#sites,"site").."    ·    "..f.staff.." / "..f.want.." posts filled" end
    if f.matching==0 and f.scheduled>0 then
        caption=C.units(f.scheduled,"field").." planned for next spring"
    elseif #sites>0 and f.matching==0 then
        caption=#sites==1 and "Using another method" or "All "..#sites.." sites use other methods"
    elseif f.matching<#sites then
        caption=f.matching.." / "..#sites.." sites    ·    "..f.staff.." / "..f.want.." posts filled"
    end
    if #sites==0 then
        caption="None in town"
        if f.order then
            caption=Q.matches(f.order,f.route) and "Under construction" or
                (f.kind=="field" and "Other crop planned" or "Other method planned")
        end
    end
    u:text(caption,x+114,y+155,20,B.sub,"regular","left",w-129)
    B.line(u,mid,y+192,w)
    if #sites==0 then
        local ok,reason=E.available(s,f.kind)
        u:figure(B.source(f.kind,f.id),mid,y+321,187)
        if f.order then
            B.button(a,"look:"..f.order.k,mid,y+446,246,57,"View site","target","green")
        else
            u:text(ok and "Ready to build" or reason,mid,y+448,23,ok and B.green or B.red,"bold",nil,w-35)
        end
        B.cost(u,f.building.cost,mid,y+504,w-13,40,s,true)
    end
    local per=3
    local target=a.topic and a.topic.site
    if target and a.topic.jump then
        for i,b in ipairs(sites) do if b.k==target then a.index=math.ceil(i/per);break end end
        a.topic.jump=false
    end
    local first,last=B.pages(a,#sites,per,mid,y+547,286)
    if #sites<=per and #sites>0 then
        u:text(floor(s.stock[f.id]).." stored    ·    Target "..C.target(s,f.id),mid,y+545,21,B.sub,"regular",nil,w-20)
    end
    local shared=D.item[f.id].rot and C.food(s)>=C.foodcap(s)
    if shared and #sites>1 and last-first<2 then
        -- A food target can be far away even with every granary full.
        -- Make the shared limit visible in the space below the last site.
        if first==last then
            u:icon(f.id,x+48,y+355,57)
            u:text(D.item[f.id].name,x+92,y+341,24,B.text,"bold","left",w-225)
            u:text(floor(s.stock[f.id]).." stored",x+w-20,y+341,21,B.sub,"regular","right",123)
            u:text("Production target   "..C.target(s,f.id),x+92,y+371,20,B.sub,"regular","left",w-102)
        end
        B.card(u,mid,y+453,w,94,B.ink,B.edge)
        u:text("All foods share storage",x+19,y+435,21,B.gold,"bold","left",w-254)
        u:text(floor(C.food(s)).." / "..C.foodcap(s).." stored",x+19,y+469,21,B.sub,"regular","left",w-254)
        B.button(a,"browse:barn",x+w-119,y+453,211,63,"Granary +"..C.granary(s),"barn","green")
    elseif first==last and #sites>0 then
        local customers=Q.consumers(s,f.id)
        if #customers>0 then
            u:text("Used by",mid,y+352,23,B.gold,"bold")
            local span=min(w/#customers,117)
            for i,c in ipairs(customers) do
                local px=mid+span*(i-(#customers+1)*.5)
                local b=c.site
                local key="supply:"..c.output
                u:figure(b.type,px,y+425,min(span-5,81))
                u:text(D.building[b.type].name,px,y+487,18,B.sub,"regular",nil,span-3)
                u:hit(key,px,y+437,span,133,nil,b.k,D.building[b.type].name)
            end
        else
            local b=sites[first]
            local _,cost=W.depot(s,b.k)
            local total=b.produced and b.produced[f.id] or 0
            u:icon("cart",mid,y+378,73)
            u:text(string.format("%.1f days to storage",cost/D.ticks),mid,y+441,22,B.gold,"bold")
            u:text(total.." produced here",mid,y+481,20,B.sub)
        end
    elseif target and last-first==1 then
        if sites[first].k==target or sites[last].k==target then
            local b=s.map.build[target]
            local total=b.produced and b.produced[f.id] or 0
            u:text(total.." produced at the selected site",mid,y+456,22,B.sub,"regular",nil,w-29)
        end
    end
    for i=first,last do
        local b=sites[i]
        local yy=y+254+(i-first)*103
        local right=x+w
        local matched=Q.matches(b,f.route)
        local wait=E.block(s,b,matched and f.id or nil)
        local selected=b.k==target
        B.card(u,mid,yy,w,97,selected and B.mid or B.ink,selected and B.gold or B.edge)
        local label=wait or (b.staff>0 and C.units(b.staff,"worker") or "Needs workers")
        local col=wait and B.gold or (b.staff>0 and B.green or B.red)
        if not matched then
            label=f.kind=="field" and D.item[b.crop].name or f.building.recipes[b.recipe].label
            col=B.sub
        elseif b.type=="forester" then
            local state=Q.forester(s,b,wait)
            if state then label=state;col=B.gold end
        end
        u:text(label,x+19,yy-21,21,col,"bold","left",w-188)
        local px,py=W.xy(b.k)
        B.button(a,"look:"..b.k,right-47,yy,72,84,"View","target","plain")
        if matched then
            local f1=f.route.harvest and b.harvest or E.progress(s,b)
            u:text(px..", "..py,x+20,yy+17,18,B.dull,"regular","left",85)
            B.progress(u,x+142,yy+17,68,11,f1,B.green)
            B.button(a,"minus:"..b.k,right-302,yy+17,58,52,false,"minus",b.want==0 and "muted" or nil)
            u:text(b.want.." / "..f.building.jobs,right-238,yy+17,20,B.text,"bold")
            B.button(a,"plus:"..b.k,right-175,yy+17,58,52,false,"plus",b.want==f.building.jobs and "muted" or nil)
        else
            local queued=f.kind=="field" and b.next_crop==f.id
            B.button(a,"use_method:"..b.k,x+(w-143)*.5,yy+17,w-167,52,
                queued and "Next spring" or f.kind=="field" and "Choose crop" or "Use "..f.label,"loop",queued and "muted" or "green")
        end
        B.button(a,"star:"..b.k,right-109,yy+17,58,52,false,"star",b.priority and "gold" or nil)
    end
end
function M.supply(a)
    local u,s,id=a.ui,a.s,a.item
    local f=Q.details(s,id,a.tab,a.topic and a.topic.site)
    local produced=floor(s.totals[id] or 0).." MADE HERE"
    local x,y,w,h,cx=B.start(a,"Supply  ·  "..D.item[id].name,1134,678,id,produced)
    local left=x+31
    local width=w/2-53
    u:rect(cx,y+332,2,464,B.edge,.83)
    recipe(a,f,left,y,width)
    works(a,f,cx+22,y,width)
    B.line(u,cx,y+h-98,w-56)
    local step=(w-54)/4
    local by=y+h-56
    B.button(a,"stock:"..id,x+27+step*.5,by,step-13,68,"Target","tool_stores")
    B.button(a,"instructions:"..id,x+27+step*1.5,by,step-13,68,"Reserve","scroll",C.reserve(s,id)>0 and "select" or nil)
    local rock=f.kind=="mine" or f.kind=="quarry"
    B.button(a,(rock and "find_rock:" or "browse:")..f.kind,x+27+step*2.5,by,step-13,68,rock and "Find site" or "Build",rock and "target" or "tool_build","gold")
    local q=s.workorder
    B.button(a,"guild:"..id,x+27+step*3.5,by,step-13,68,q and D.item[q.id].name.." order" or "Guild order","cart","green")
    B.done(a)
end
return M

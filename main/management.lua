local G=require("sim.game")
local C,D,W,E,S=G.core,G.data,G.world,G.work,G.story
local F=require("view.valley")
local Map=require("view.map")
local Routes=require("main.routes")
local Guild=require("main.workorders")
local Farms=require("main.farms")
local Hamlet=require("main.hamlets")
local Books=require("main.accounts")
local Keepsakes=require("main.keepsakes")
local V=require("sim.wards")
local M={}
local function trade(a,name)
    for i,skill in ipairs(D.skills) do if name==skill then a.tab=i;return end end
end
local screens={work=true,policy=true,stores=true,calendar=true,food=true,council=true,care=true,meal=true,
    knowledge=true,mood=true,charter=true,ledger=true,map=true,journal=true,trade=true,warnings=true,trails=true}
local function tech(a,key)
    local ok,msg=C.learn(a.s,key)
    if not ok then return a:toast(msg,true) end
    -- Menus stop the town clock. Return to the live progress bar without
    -- overriding a deliberate pause.
    a:clear();a.focus=nil;a:changed()
    a:toast(a.speed==0 and "Press play to begin studying "..D.tech[key].name or msg)
end
function M.act(a,key,arg,x,y)
    local s=a.s
    local action,val=key:match("^([^:]+):?(.*)$")
    local n=tonumber(val)
    if action=="volume_guide" then a.tab=1+(n-1)*8
    elseif action=="tab" or action=="topic" then
        a.tab=n;a.index=1;a.maxpage=1;a.focus=nil
        if a.page=="work" and n==5 then a.classFilter=1 end
    elseif not s then return
    elseif key=="charter" and not S.chapter(s) then Routes.press(a,key,action,val,n)
    elseif key=="work" and arg then
        a:open("work")
        a.topic={vacancy=arg,jump=true}
    elseif screens[key] then
        if key=="trails" and s.trip then a.route=s.trip.id end
        if key=="journal" then a.lastnotice=s.notice end
        if a.stack[#a.stack] and a.stack[#a.stack].page==key then a:back() else a:open(key) end
    elseif Keepsakes.commands[action] then Keepsakes.act(a,action,n,val)
    elseif Books.commands[action] then Books.act(a,action,n,x,val)
    elseif key=="commons" or action=="office" then
        if a.page~="commons" then a:open("commons") end
        a.tab=n or 1
        Books.sync(a)
    elseif key=="budget" then a:open("budget")
    elseif action=="service" then a.service=n
    elseif action=="funding" then a.funding=n
    elseif key=="save_budget" then
        local season=G.commons.read(s,a.tab).pattern and C.season(s)%4+1 or nil
        if a:result(G.commons.set(s,a.tab,a.funding,a.service,season)) then a:changed() end
    elseif action=="path_pick" or action=="path_zoom" or action=="path_group" then
        require("view.pathmap").act(a,action,n,x,y)
    elseif key=="jump" then Map.jump(a,x,y)
    elseif Hamlet.commands[action] then Hamlet.act(a,action,n)
    elseif key=="prosperity" then a:open("prosperity");a.focus=nil
    elseif action=="tally" then
        if a.focus==n then a.focus=nil else a.focus=n end
    elseif key=="housing" then a:open("work");a.tab=3
    elseif key=="districts" then a:open("map");a.tab=3
    elseif action=="ward" then a.wardId=n;a:open("ward")
    elseif action=="program" then
        local b=s.map.build[a.wardId]
        if b.recipe~=n then
            E.cycle(s,b)
            a:changed()
            local when=b.want==0 and "Renewal off" or V.active(s,b) and "Next service" or "Selected"
            a:toast(when.."  ·  "..V.program(b,true).name)
        end
    elseif key=="improve" then
        local b=s.map.build[a.wardId]
        local ok,why=V.upgrade(s,b,C,W,true)
        if ok then
            if a.sel==b.k then a.radius=V.radius(b) end
            a:changed();a:toast("District enlarged")
        else a:toast(why,true) end
    elseif action=="site" then a.siteType=n
    elseif key=="next_site" then
        local site=D.building[a.tool].site
        local list=s.map.lodes[site]
        local start=0
        for i,k in ipairs(list) do if k==a.sel then start=i end end
        for j=1,#list do
            local k=list[(start+j-1)%#list+1]
            if not s.map.build[k] then
                a.sel=k;F.center(a,k)
                return
            end
        end
        a:toast("All known sites are occupied",true)
    elseif key=="thinner" then a.thin=not a.thin
    elseif action=="outlook" then
        if a.page~="outlook" then a:open("outlook") end
        a.tab=n or 1;a.focus=nil;a.provisions=nil
    elseif key=="read_projection" then
        local plot=a.projection
        a.focus=C.clamp(math.floor((x-plot.x)/plot.step)+1,1,plot.count)
    elseif key=="buy_meal" or key=="extra_meal" then
        local r=G.outlook.meal(s)
        if r.id then
            local count=r.count+(key=="extra_meal" and r.extra or 0)
            local cost=count*r.price
            local note="Pay "..cost.." silver for "..C.amount(r.id,count)..". Your stores would cover "..r.after.."% of tomorrow’s meal."
            if count>r.count then note=note.." Includes "..r.extra.." extra for later." end
            a:ask("Buy food?",note,"Buy for "..cost,r.id,function()
                a:back()
                if a:result(S.trade(s,r.id,count,true)) then a:changed() end
            end)
            a.confirm.positive=true
        end
    elseif action=="warm" then
        local p,cost,short=G.life.hearth(s)
        if p and p.id==n and short==0 then
            local left=math.floor(s.stock.firewood-cost)
            local note="Use "..cost.." firewood to warm "..p.name.." now. This ends exposure. Lost health takes time to recover. "..left.." firewood will remain."
            if left<C.reserve(s,"firewood") then note=note.." This uses reserved stock." end
            a:ask("Light an extra fire?",note,"Use "..cost.." firewood","firewood",function()
                a:back()
                if a:result(G.life.warm(s,n)) then a:changed() end
            end)
            a.confirm.positive=true
        end
    elseif key=="buy_herbs" then
        local count,cost=S.herb_offer(s,G.life.care(s).short)
        if count then
            a:ask("Buy herbs?", "Pay "..cost.." silver for "..C.units(count,"herb")..". Residents take medicine from stores at dawn.", "Buy for "..cost,"herbs",function()
                a:back()
                if a:result(S.trade(s,"herbs",count,true)) then a:changed() end
            end)
            a.confirm.positive=true
        end
    elseif key=="buy_ore" then
        local count,cost=G.outlook.quote(s)
        if count then
            a:ask("Buy iron ore?", "Pay "..cost.." silver to bring "..count.." ore into storage. Smiths need two ore per batch.", "Buy for "..cost,"ore",function()
                a:back()
                if a:result(S.trade(s,"ore",count,true)) then a:changed() end
            end)
            a.confirm.positive=true
        end
    elseif Farms.commands[action] then Farms.act(a,action,n,arg)
    elseif action=="guild" or action=="guild_amount" or action=="hire_guild" or action=="stop_guild" then
        Guild.act(a,action,val,arg)
    elseif action=="stock" or action=="supply" then
        if action=="supply" then
            for i=#a.stack,1,-1 do
                local parent=a.stack[i]
                if parent.page=="supply" and parent.item==val then
                    while #a.stack>=i do a:back() end
                    return
                end
            end
        end
        local top=a.stack[#a.stack]
        if top and top.page==action and top.item==val then a:back();return end
        a:open(action);a.item=val
        if action=="supply" then
            a.topic=arg and {site=arg,jump=true}
            a.tab=G.supply.browse(s,val,arg).index
        end
    elseif action=="tool_sets" then
        a:open("supply");a.item="tools";a.tab=n;a.topic={site=arg,jump=true}
    elseif action=="method" then
        a.tab=(a.tab+n-1)%#G.supply.sources[a.item]+1;a.topic=nil;a.index=1
    elseif action=="use_method" then
        if a:result(G.supply.use(s,n,a.item,a.tab)) then a:changed();a.index=1 end
    elseif action=="surplus" then
        local rule=G.projects.sale(s,a.topic.n,val)
        if not rule then a:toast("Review your stock instructions first",true);return end
        a:open("instructions");a.item=val;a.rule=rule
    elseif action=="instructions" then a:open("instructions");a.item=val;a.rule=G.orders.read(s,val)
    elseif action=="keep" or action=="threshold" then
        local k=action=="keep" and "keep" or "line"
        a.rule[k]=C.clamp(a.rule[k]+n,0,10000000)
    elseif action=="ordermode" then a.rule.mode=n
    elseif action=="volume" then a.rule.volume=n
    elseif key=="auto_offer" then a.rule.requests=not a.rule.requests
    elseif key=="receipts" then
        a:open("receipts")
        local last=G.orders.receipt(s)
        if last and #last.list==0 and last.missed and #last.missed>0 then a.tab=2 end
    elseif key=="clear_order" then a.rule={keep=0,line=0,mode=1,volume=2,requests=false}
    elseif key=="save_order" then
        if a:result(G.orders.set(s,a.item,a.rule)) then a:changed();a:back() end
    elseif action=="almanac" then
        if a.page~="almanac" then a:open("almanac");a.preparation=1 end
        a.tab=n;a.index=1
    elseif action=="preparation" then a.preparation=n
    elseif action=="prepare_turn" then
        if a:result(G.almanac.choose(s,n)) then a:changed() end
    elseif action=="custom" then
        if a:result(G.almanac.keep(s,n)) then G.life.morale(s,true);a:changed() end
    elseif action=="members" then a:open("members");a.focus=n
    elseif key=="family" then a:open("family");a.focus=G.homes.relatives(s,C.getperson(s,a.person))
    elseif action=="kin_town" then a:open("roads");a.placeId=n
    elseif key=="move_home" then
        local p=C.getperson(s,a.person)
        local K=G.keepsakes
        local skill=K.place(s,p.id)
        local r=K.get(s,skill)
        local path=skill and (r and r.path or s.promise and s.promise.path)
        if a.page=="keepsake" then skill=a.focus;path=a.tab end
        local list,group=K.addresses(s,p,skill,path)
        a:open("move_home")
        a.topic={list=list,group=group,skill=skill,path=path}
    elseif action=="address" then
        local choices=a.topic
        if a.page~="address" then
            a:open("address")
            choices.original=a.camera
            a.camera=F.origin()
            a.camera.skytime=choices.original.skytime
        end
        a.index=(n-1)%#choices.list+1
        local k=choices.list[a.index].home.k
        local xx,yy=W.xy(k)
        a.camera.z=choices.path==2 and .84 or 1.12
        a.camera.x=(xx-yy)*72;a.camera.y=(xx+yy)*36-13
        a.camera.goal=nil
    elseif key=="pin_home" or key=="unpin_home" then
        if a:result(G.homes.pin(s,C.getperson(s,a.person),key=="pin_home")) then a:changed() end
    elseif action=="relocate" then
        local p=C.getperson(s,a.person)
        if a:result(G.homes.move(s,p,n)) then
            C.log(s,p.name.." moved to a new home.","home",n)
            G.life.morale(s,true);a:changed()
            if a.page=="address" then a:back() end
            a:back()
        end
    elseif action=="training" then
        a:open("work");a.tab=5;a.classFilter=1;a.focus=val
    elseif action=="specialty" then a.focus=val;a.index=1
    elseif action=="class" then a.classFilter=n;a.index=1
    elseif key=="class_list" then
        local previous=a.stack[#a.stack]
        if previous and previous.page=="work" and previous.tab==5 then a:back()
        else a:open("work");a.tab=5;a.focus=nil end
        a.classFilter=2;a.index=1
    elseif action=="pupil" then
        local p=C.getperson(s,n)
        local skill=a.page=="work" and (a.focus or D.skills[1]) or p.calling or p.skill
        if p.course and (a.page~="work" or a.classFilter==2) then skill=p.course.skill end
        a:open("pupil");a.person=n;trade(a,skill)
    elseif key=="class_now" then trade(a,C.getperson(s,a.person).course.skill)
    elseif key=="preference" or key=="enrol" or key=="withdraw" then
        local p=C.getperson(s,a.person)
        local skill=D.skills[a.tab]
        if key=="preference" then
            if p.calling==skill then skill=nil end
            if a:result(G.training.prefer(s,p,skill)) then a:changed() end
        elseif key=="enrol" then
            if a:result(G.training.enrol(s,p,skill)) then a:changed() end
        else
            a:ask("Leave the course?",p.name.." will keep all practice earned. The school keeps the tuition.","Leave course","school",function()
                a:back()
                if a:result(G.training.withdraw(s,p)) then a:changed() end
            end)
        end
    elseif action=="entry" then
        local row=s.journal[n]
        if row.keepsake then a:action("keepsake:"..row.keepsake)
        elseif row.trail then a:open("trails");a.route=row.trail end
    elseif action=="person" then a:open("person");a.person=n
    elseif action=="cap" then
        if val=="auto" then s.limits[a.item]=nil
        else
            local step=(a.item=="tools" or a.item=="coat") and 2 or 10
            s.limits[a.item]=C.clamp(C.target(s,a.item)+(val=="less" and -step or step),0,C.limit(s,a.item))
        end
        s.reassign=true;a:changed()
    elseif key=="return_village" then a:clear()
    elseif action=="locate" then
        local k=G.outlook.nearest(s,val=="log" and "tree" or val)
        if k then a:inspect(k) else a:toast("No unmarked source in reach",true) end
    elseif key=="requests" then a:open("trade");a.tab=2
    elseif key=="far_bank" then
        a:open("build");a:pick_plan("shed")
        a.anchor=S.charter.far_site(s)
        local bridge=s.map.bytype.bridge and s.map.bytype.bridge[1]
        if not a.anchor and bridge then F.center(a,W.span(s,bridge.k).far) end
    elseif action=="browse" then
        local firstBridge=val=="bridge" and not s.map.far and (a.page=="charter" or a.page=="objective")
        local route=a.page=="supply" and G.supply.sources[a.item][a.tab]
        a:open("build");a.anchor=nil;a:pick_plan(val)
        if route and route.kind==val then
            if val=="field" then a.methods.field=route.id
            elseif not route.harvest then a.methods[val]=route.number end
        end
        if firstBridge then a.anchor=S.charter.first_span(s) end
    elseif action=="at_site" then
        a.anchor=a.sel
        a:open("build");a:pick_plan(val)
    elseif action=="quantity" then a.qty=({1,5,10})[n]
    elseif action=="buy" or action=="sell" then
        if a:result(S.trade(s,val,a.qty or 1,action=="buy")) then a:changed() end
    elseif action=="fulfill" then
        if a:result(S.fulfill(s,n)) then s.reassign=true;a:changed() end
    elseif action=="plus" or action=="minus" or action=="star" then
        local b=s.map.build[n]
        if not b then return end
        if action=="star" then b.priority=not b.priority; s.reassign=true
        else E.staff(s,b,action=="plus" and 1 or -1) end
        a:changed()
    elseif action=="look" then a:inspect(n)
    elseif action=="goto" then
        a:clear();F.center(a,n)
    elseif key=="study_plan" then
        local id=D.building[a.plan].tech
        a:open("discovery");a.focus=id
    elseif action=="examine" then a:open("discovery");a.focus=val
    elseif action=="learn" then tech(a,val)
    elseif key=="resume_study" then
        a:clear();a.focus=nil
        if a.speed==0 then a:timeAction("pause") end
    elseif action=="policyset" then
        if val=="arrivals" then
            if s.policy.arrivals=="safe" then s.policy.arrivals=false
            elseif s.policy.arrivals then s.policy.arrivals="safe"
            else s.policy.arrivals=true end
        else s.policy[val]=not s.policy[val] end
        a:changed()
    elseif action:sub(1,7)=="policy_" then
        local k=action:sub(8)
        s.policy[k]=k=="reserve" and (n-1)*30 or n
        s.reassign=true;a:changed()
    elseif action=="route" then a.route=n
    elseif key=="expedition" then
        if a:result(S.travel(s,a.route or 1)) then a:changed() end
    else Routes.press(a,key,action,val,n)
    end
end
return M

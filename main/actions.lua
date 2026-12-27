local G=require("sim.game")
local D,C,W,E,S=G.data,G.core,G.world,G.work,G.story
local Valley=require("view.valley")
local M={}
local floor,min,max=math.floor,math.min,math.max
local function settings(a,key)
    a.settings[key]=not a.settings[key]
    if key=="music" then require("main.audio").skip(a) end
    require("main.storage").settings(a.settings)
end
local function begin(a,slot)
    if a.replace and a.slots[slot] then
        local old=a.slots[slot]
        a:ask("Replace "..old.name.."?", "This starts a new settlement in slot "..slot.." and replaces the previous settlement. This cannot be undone.","Replace","alert",function() a:found(slot) end)
    elseif a.slots[slot] then a:load(slot)
    else a.replace=false;a:open("new");a.topic={slot=slot} end
end
local function rock_site(a,id)
    local s=a.s
    local k,reason,mark=W.find_rock(s,id)
    if k then return k end
    if mark then
        a:inspect(mark)
        a:toast("Cancel gathering to keep this outcrop")
        return
    end
    local name=id=="mine" and "iron" or "stone"
    if reason=="bridge" then
        for _,b in ipairs(s.buildings) do
            if b.type=="bridge" then
                a:inspect(b.k)
                a:toast("Finish the bridge to reach "..name)
                return
            end
        end
        a:ask("Across the river","The remaining "..name.." lies on the far bank. A bridge will let builders reach it.","Preview bridge","bridge",function()
            a:back();a:pick_plan("bridge");a.anchor=S.charter.first_span(s)
            M.press(a,"prepare")
        end)
    else
        local item=id=="mine" and "ore" or "stone"
        local note=reason=="blocked" and "No space remains beside a usable outcrop." or "No "..name.." outcrops remain in this valley."
        a:ask("No site found",note.." Check the caravan for "..D.item[item].name:lower()..".","View trade","tool_trade",function()
            a:back();a:open("trade")
            for i,v in ipairs(S.wares(s)) do
                if v==item then a.index=math.ceil(i/5);break end
            end
        end)
    end
    a.confirm.positive=true
end
function M.press(a,key,arg)
    if not key or key=="noop" then return end
    local s=a.s
    local action,val=key:match("^([^:]+):?(.*)$")
    local n=tonumber(val)
    if key=="back" or key=="cancel" or key=="outside" then a:back()
    elseif key=="new" then
        a.replace=false;a:open("new");a.topic={}
    elseif key=="roll" then a.seed=(a.seed*48271+floor(a.time*10)+2981)%999983
    elseif action=="climate" then a.region=n
    elseif action=="difficulty" then a.mode=n
    elseif key=="found" then a:found(a.topic and a.topic.slot)
    elseif key=="continue" then a:load(a.latest.slot)
    elseif key=="slots" then a.replace=false;a:open("slots")
    elseif key=="confirm" then a.confirm.fn()
    elseif action=="slot" then begin(a,n)
    elseif key=="title" then
        if a:save(false) then a:clear();a.s=nil;a.slot=nil;a.flash=0 end
    elseif key=="retry" then
        local home=G.realm.town(s,1)
        local count=s.realm.founded
        local what=count==1 and "the town" or count==2 and "both towns" or "all "..count.." towns"
        local note="Begin again in "..home.name.." with twelve settlers. This replaces "..what.." in save slot "..a.slot.."."
        a:ask("A fresh start?",note,"Start again","loop",function()
            a.seed=home.seed;a.region=home.region;a.mode=home.mode;a:found(a.slot)
        end)
    elseif key=="save" then a:save(true)
    elseif key=="guide" or key=="settings" or key=="credits" then a:open(key)
    elseif action=="toggle" then settings(a,val)
    elseif action=="light" then
        a.settings.light=n
        require("main.storage").settings(a.settings)
    elseif key=="another" then require("main.audio").skip(a)
    elseif action=="listen" then
        local name,level=val:match("^(%a+):([1-5])$")
        if name=="music" or name=="sounds" or name=="ambience" then
            a.settings[name.."_level"]=tonumber(level)
            if name=="music" and not a.song then require("main.audio").skip(a) end
            a.settings[name]=true
            require("main.storage").settings(a.settings)
        end
    elseif key=="next" or key=="prev" then a.index=C.clamp(a.index+(key=="prev" and -1 or 1),1,a.maxpage or 1)
    elseif not s then return false
    elseif key=="speed" or key=="pause" or key=="one" or key=="two" or key=="three" then a:timeAction(key)
    elseif key=="menu" then a:open("menu")
    elseif key=="cutaway" then
        a.cutaway=not a.cutaway
        if a.cutaway then a.follow=nil;a.tracking=nil end
        a:toast(a.cutaway and "Street view  ·  Tap any footprint" or "Roofs restored")
    elseif action=="nav" then
        if val=="home" then a.tracking=nil;a.follow=nil;Valley.center(a,W.center) else Valley.zoom(a,a.camera.z*(val=="plus" and 1.21 or 1/1.21)) end
    elseif key=="build" or key=="build_here" then
        a.anchor=key=="build_here" and a.sel or nil
        a:open("build")
        if a.anchor then
            if s.map.tiles[a.anchor].wet then a:pick_plan("bridge")
            elseif not W.allowed(s,a.plan,a.anchor) then a:pick_plan("cabin") end
        end
    elseif action=="group" or action=="shelf" then
        a.group=action=="shelf" and (n==1 and 1 or 7) or n
        a.plan=D.build_groups[a.group].ids[1]
    elseif action=="plan" then a.plan=val
    elseif action=="field_crop" then a.methods.field=G.crops.ids[n]
    elseif action=="build_method" then a.methods[a.plan]=G.supply.initial(a.plan,n)
    elseif key=="prepare" or action=="find_rock" then
        if action=="find_rock" then a:pick_plan(val);a.anchor=nil end
        local ok,msg,missing=E.available(s,a.plan)
        if not ok and not missing then a:toast(msg,true); return end
        local k=a.anchor
        if not k and (a.plan=="mine" or a.plan=="quarry") then
            k=rock_site(a,a.plan)
            if not k then return end
        elseif not k and D.building[a.plan].terrain=="wood" then
            k=W.find_wood(s,a.plan,a.methods[a.plan])
        end
        if a.plan=="hamlet" and (not k or not W.allowed(s,"hamlet",k)) then
            a:open("map");a.tab=4
            return
        end
        local site=D.building[a.plan].site
        if site and (not k or not s.map.tiles[k] or s.map.tiles[k].site~=site) then
            k=W.land.closest(s,W,site,Valley.tile(a,a.ui.w*.5,a.ui.h*.5),true)
            if not k then return a:toast("All known sites are occupied",true) end
        end
        a:clear();a.tool=a.plan;a.sel=k;a.radius=D.building[a.tool].radius
        if k and a.tool=="bridge" then require("view.bridge").frame(a,k)
        elseif k then Valley.center(a,k) end
        a.repeatBuild=false
    elseif key=="materials" or key=="blueprint" or key=="pin_site" or key=="drop_site" or key=="visit_site" or key=="pause_site" then
        require("main.blueprint").act(a,key)
    elseif key=="repeat" then a.repeatBuild=not a.repeatBuild
    elseif key=="frame_site" then
        if a.tool=="bridge" then require("view.bridge").frame(a,a.sel)
        else Valley.center(a,a.sel) end
    elseif key=="place" then
        if not a.sel then a:toast("Tap a site on the map first",true);return end
        local ok,msg,b=E.place(s,a.tool,a.sel,false,a.methods[a.tool])
        if not ok then a:toast(msg,true);return end
        local id=a.tool
        if a.repeatBuild and not D.building[a.tool].unique then a.sel=nil else a:clear() end
        a:toast(D.building[id].name.." ordered"..(a.speed==0 and "  ·  Press play to work" or ""))
        a:changed()
        if id=="hamlet" then
            a.outsite=b.source
            a:open("hamlet");a.focus=b.source
        end
    elseif key=="lift_path" then
        a:result(E.road(s,a.sel,false));a:changed()
    elseif key=="toggle_track" then
        if s.tracks[a.sel]==-1 then s.tracks[a.sel]=nil
        else s.tracks[a.sel]=-1 end
        a:dirty()
    elseif key=="mark" or key=="road" then a:clear();a.tool=key
    elseif key=="pathbook" or key=="path_map" then
        a:open("pathbook")
        a.topic=require("sim.pathbook").report(s)
        if key=="path_map" then a.tab=4;a.topic.highlight=a.sel end
    elseif action=="survey_route" then
        a.survey=n and a.topic.routes[n] and a.topic.routes[n].plan
        a.origin=W.center
        a:open("survey_map")
    elseif key=="survey" or key=="survey_to" then
        local dest=key=="survey_to" and (arg or a.sel)
        local bridge=dest and a.sel and s.map.bridges[a.sel] and s.map.build[a.sel]
        a:clear();a.tool="survey";a.origin=W.center
        if dest then a:plan_path(dest,bridge and bridge.k);Valley.center(a,dest) end
    elseif key=="survey_start" then
        a.origin=nil;a.survey=nil;a.flash=0
    elseif key=="survey_home" then
        a.origin=W.center;a.survey=nil;a.flash=0
    elseif key=="survey_map" then a:open("survey_map")
    elseif key=="survey_zoom" then
        local k=a.survey and a.survey.to or a.origin
        local origin,p=a.origin,a.survey
        a:clear();a.tool="survey";a.origin=origin;a.survey=p
        if k then Valley.center(a,k) end
    elseif key=="survey_lay" then
        local ok,msg,preview=G.paths.lay(s,a.survey)
        if a:result(ok,msg) then
            local k=a.survey.to
            local chart=a.page=="survey_map"
            a:clear();a.tool="road";a:changed()
            if chart then Valley.center(a,k) end
        elseif preview then a.survey=preview end
    elseif key=="brush_undo" and a.strokes then
        local stroke=table.remove(a.strokes)
        if #a.strokes==0 then a.strokes=nil end
        if a:result(require("sim.brush").undo(s,stroke)) then a:changed() end
    elseif key=="survey_undo" then
        a:ask("Lift the last path?", "This removes its new path tiles and cancels unfinished clearances. Earlier orders stay. Gathered resources and tools used on finished steps cannot be restored.","Lift path","path",function()
            a:result(G.paths.undo(s));a:back();a:changed()
        end)
    elseif key=="finish" then a:clear();a:changed()
    elseif key=="mark_one" then
        if a:result(E.mark(s,a.sel)) then a:clear();a:changed() end
    elseif key=="less" or key=="more" or key=="priority" or key=="recipe" or key=="remove" then
        local b=s.map.build[a.sel]
        if not b then return end
        if key=="priority" then b.priority=not b.priority;s.reassign=true;a:toast(b.priority and "High priority" or "Normal priority")
        elseif key=="recipe" then a:result(E.cycle(s,b))
        elseif key=="remove" then
            local note=b.done and "Half the materials will be reclaimed." or "All reserved materials will be returned."
            if b.residents and b.residents>0 then note=note.." "..b.residents.." people live here." end
            a:ask(D.building[b.type].name,note,b.done and "Dismantle" or "Cancel build",b.type,function()
                a:result(E.remove(s,b.k));a:clear();a:changed()
            end)
        else E.staff(s,b,key=="less" and -1 or 1) end
        a:changed()
    elseif action=="visitor" and a.gate and s.event==a.gate.event then
        if n>=1 and n<=s.event.choices[1].guests and n~=(s.event.pick or 1) then
            s.event.pick=n;a:dirty()
            a.gate[1]=S.gate(s,1,n)
        end
    elseif action=="choice" then
        if a:result(S.choose(s,n)) then a.page=nil;a.gate=nil;a:changed() end
    else return false end
    return true
end
return M

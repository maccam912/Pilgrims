local Audio=require("main.audio")
local G=require("sim.game")
local D,C,W,E,S=G.data,G.core,G.world,G.work,G.story
local Storage=require("main.storage")
local Valley=require("view.valley")
local Draw=require("view.draw")
local V=require("sim.wards")
local Brush=require("sim.brush")
local Plans=require("main.blueprint")
local App={}
App.__index=App
function App.new()
    local self=setmetatable({},App)
    self.ui=Draw.new(); self.settings=Storage.settings()
    self.ambient=0; self.time=0; self.part=0
    self.page=nil; self.stack={}; self.flash=0; self.speed=1;self.before=1
    self.camera=Valley.origin(); self.flashes={}
    self.seed=7346;self.mode=2;self.region=1;self.group=1;self.tab=1;self.index=1
    self.slots,self.latest=Storage.list()
    self.android=sys.get_sys_info().system_name=="Android"
    self.savein=0; self.savedAt=0;self.hulls={};self.signs={}
    return self
end
function App:dirty()
    if self.s then self.savein=self.savein>0 and self.savein or 1.1 end
end
function App:save(manual)
    if not self.s or not self.slot then return false end
    local cam=self.page=="address" and self.topic.original or self.camera
    -- Preserve the fraction shown on the study bar between simulation ticks.
    self.s.tick_part=self.part
    local record=Storage.save(self.slot,self.s,cam,self.savedAt)
    if not record then
        self:toast("Save failed. Check free space.",true);self.savein=15;return false
    end
    self.savedAt=record.stamp;self.latest=record;self.slots[self.slot]=record
    self.savein=0
    if manual then self:toast("Saved "..self.s.name) end
    return true
end
function App:open(name,replace)
    if name=="food" then self.pantry=nil end
    if self.page and not replace then
        self.stack[#self.stack+1]={page=self.page,index=self.index,tab=self.tab,group=self.group,
            plan=self.plan,methods=self.methods,item=self.item,person=self.person,topic=self.topic,focus=self.focus,anchor=self.anchor}
    end
    if name=="build" then self.methods={} end
    if name=="event" then self.preparation=1 end
    -- The previous page may use focus for its selected account period.
    if name=="work" or name=="knowledge" then self.focus=nil end
    self.page=name;self.index=1;self.tab=1;self.maxpage=1;self.openTime=0
    self.camera.dx=0;self.camera.dy=0
end
function App:clear(keep)
    self.bridgePath=nil
    self.page=nil; self.stack={}; self.maxpage=1; self.tracking=nil; self.follow=nil
    if not keep then
        self.sel=nil;self.radius=nil;self.tool=nil;self.anchor=nil;self.survey=nil;self.origin=nil
        self.strokes=nil
    end
end
function App:back()
    if self.page=="event" or self.page=="over" then return end
    if self.page then
        if self.page=="address" then
            self.camera=self.topic.original
            self.topic.original=nil
        end
        self.openTime=.25
        local old=table.remove(self.stack)
        self.page=old and old.page or nil
        if old then
            self.tab=old.tab;self.index=old.index;self.group=old.group;self.plan=old.plan;self.methods=old.methods
            self.item=old.item;self.person=old.person;self.topic=old.topic;self.focus=old.focus;self.anchor=old.anchor
            if old.page=="commons" then require("main.accounts").sync(self) end
        end
        self.maxpage=1
        return
    end
    if self.tool or self.sel or self.follow or self.tracking then self:clear();self.camera.goal=nil;return end
    if self.s then self:open("menu") end
end
function App:toast(text,bad)
    if not text then return end
    self.bulletin=nil
    self.message=text;self.flash=bad and 3.1 or 2.35;self.bad=bad
end
local function news(a,s)
    local queue=s.map.news
    if a.tool=="bridge" then
        -- A two-line bulletin can hide the far flag. Requeue any notice
        -- that was still on screen when the player opened the preview.
        if a.bulletin and a.flash>0 and queue then
            for i=#a.bulletin,1,-1 do
                if #queue<6 then table.insert(queue,1,a.bulletin[i]) end
            end
            a.bulletin=nil;a.flash=0
        end
        return
    end
    if a.page or a.flash>0 or not queue or #queue==0 then return end
    local first=table.remove(queue,1)
    local second=#queue>0 and table.remove(queue,1)
    a:toast(first.text)
    a.bulletin={first,second or nil}
    if second then a.flash=3.5 end
    if first.chime or second and second.chime then Audio.effect(a,"chime") end
end
function App:result(ok,message)
    self:toast(message,not ok)
    if ok then self:dirty() end
    return ok
end
function App:ask(name,summary,action,icon,fn)
    self.confirm={name=name,note=summary,action=action,icon=icon,fn=fn}
    self:open("confirm")
end
function App:start(s,slot,camera,stamp)
    self:clear()
    self.pantry=nil;self.provisions=nil
    self.peek=nil
    self.s=s; self.slot=slot; self.flashes={}; self.savedAt=stamp or 0
    self.camera=camera or Valley.origin()
    self.part=s.tick_part or 0;self.group=1;self.plan="cabin";self.methods={};self.warnings=G.warnings(s)
    self.route=1;self.qty=1;self.miniVersion=nil
    self.placeId=s.province;self.cutaway=false;self.pack=1
    self.flash=0;self.bulletin=nil;self.speed=stamp and 0 or 1;self.before=1
    self.repeatBuild=false;self.nextwarn=1;self.lastnotice=s.notice
    self.pulse=0;self.savein=0
    if not stamp then self:save(false) end
    if s.over then self:open("over") elseif s.event then self:open("event") end
end
function App:load(slot)
    local s,cam,stamp,notice=Storage.load(slot)
    if not s then return self:toast("Could not read this settlement",true) end
    self:start(s,slot,cam,stamp)
    if notice then self:toast(notice,true) end
end
function App:found(slot)
    if not slot then
        for i=1,Storage.size do if not self.slots[i] then slot=i;break end end
    end
    if not slot then self.replace=true;self:open("slots");return end
    local s=G.new(self.seed,self.region,self.mode)
    self:start(s,slot)
end
function App:inspect(k)
    self:clear()
    local s=self.s
    local b=s.map.build[k]
    self.sel=b and b.k or k
    if b then self.radius=D.building[b.type].ward and V.radius(b) or D.building[b.type].radius end
    Valley.center(self,self.sel,math.min(224,self.ui.w*.18))
end
function App:pick_plan(id)
    for i,g in ipairs(D.build_groups) do for _,key in ipairs(g.ids) do
        if key==id then self.group=i;self.plan=id;return end
    end end
end
function App:changed()
    self.provisions=nil;self.pantry=nil
    self.book=nil;self.yearQuote=nil
    local s=self.s
    if s.reassign then E.assign(s) end
    self.warnings=G.warnings(s)
    self:dirty()
end
function App:plan_path(k,crossing)
    if not self.origin then
        if G.paths.kept(self.s,k) then return self:toast("Ground kept clear. Choose another start.",true) end
        local ok,note=G.paths.endpoint(self.s,k)
        if not ok then return self:toast(note,true) end
        self.origin=k;self.survey=nil
        self.flash=0
        return true
    end
    if k==self.origin then self.survey=nil;self.flash=0;return true end
    local plan,note=G.paths.plan(self.s,self.origin,k,true,crossing)
    self.survey=plan
    if not plan then return self:toast(note,true) end
    self.flash=0
    return true
end
function App:mapTap(x,y)
    if not self.s or self.page then return end
    local s=self.s
    local k=Valley.pick(self,x,y,self.tool=="mark")
    if k==0 then return end
    if self.tool=="survey" then self:plan_path(k)
    elseif self.tool=="mark" then self:result(E.mark(s,k));self:changed()
    elseif self.tool=="road" then self:paint(Brush.visit(s,nil,k))
    elseif self.tool then
        self.sel=k
        if self.tool=="bridge" then require("view.bridge").frame(self,k) end
    elseif self.sel then
        if self.sel==k or not s.map.build[k] then self:clear()
        else self:inspect(k) end
    else self:inspect(k) end
end
function App:paint(preview)
    local ok,note,stroke=Brush.apply(self.s,preview)
    if self:result(ok,note) then
        local undo=self.strokes or {}
        if #undo>=16 then table.remove(undo,1) end
        undo[#undo+1]=stroke;self.strokes=undo
        self:changed()
    end
end
function App:brush(k)
    if not self.tool or k==0 or not self.touch then return end
    local t=self.touch
    if self.tool=="road" then t.stroke=Brush.visit(self.s,t.stroke,k)
    elseif self.tool=="mark" then t.harvest=Brush.gather(self.s,t.harvest,k) end
end
function App:gather(preview)
    if self:result(Brush.apply_gather(self.s,preview)) then self:changed() end
end
function App:timeAction(key)
    if not self.s or self.page then return end
    if key=="pause" then
        if self.speed>0 then self.before=self.speed; self.speed=0 else self.speed=self.before end
    elseif key=="speed" then
        local current=self.speed>0 and self.speed or self.before
        self.speed=current==1 and 3 or current==3 and 8 or 1;self.before=self.speed
    elseif key=="one" then self.speed=1
    elseif key=="two" then self.speed=3
    elseif key=="three" then self.speed=8 end
end
function App:update(dt)
    self.time=self.time+dt;self.ambient=self.ambient+dt
    if not (self.page and self.bulletin) then self.flash=math.max(0,self.flash-dt) end
    self.openTime=(self.openTime or 0)+dt
    if not self.s then return end
    local s=self.s
    local wasPaused=self.page or self.speed==0
    if not wasPaused then
        self.part=self.part+dt*self.speed*D.ticks/D.day_seconds
        if not self.settings.still then self.scenery=(self.scenery or 0)+dt*(self.speed>1 and 1.38 or 1) end
        while not self.page do
            if s.blueprint and s.blueprint.pause and Plans.pause(self) then
                Audio.effect(self,"chime")
                break
            end
            if self.part<1 then break end
            self.part=self.part-1
            local research,clinic,built,tools=s.research,s.buff.clinic,s.built,s.stock.tools
            G.step(s)
            -- The infirmary can finish treatment mid-day. Refresh for
            -- completed housing and the first delivery of tools too.
            if s.tick==0 or s.buff.clinic~=clinic or s.built~=built or (tools<1 and s.stock.tools>=1) then
                self.warnings=G.warnings(s)
                if s.tick==0 and s.day%3==0 then self:dirty() end
            end
            if research and not s.research then
                self:changed()
                C.announce(s,"Learned "..D.tech[research.id].name,"book",true)
            end
            if s.over or s.event then
                self.touch=nil; self.part=0
                Audio.effect(self,"chime")
                self:open(s.over and "over" or "event"); self:save(false)
            end
        end
    end
    -- Follow the walker or cart at this frame's position, even at 8x.
    Valley.update(self,dt)
    news(self,s)
    for i=#self.flashes,1,-1 do
        local f=self.flashes[i];f.life=f.life-dt*.759
        if f.life<=0 then table.remove(self.flashes,i) end
    end
    local fx=s.map.effects
    if #fx>0 then
        if not self.settings.still then
            for _,e in ipairs(fx) do
                if #self.flashes<11 and (e.n>0 or e.id=="build") then e.life=1; self.flashes[#self.flashes+1]=e end
            end
        end
        s.map.effects={}
    end
    if self.savein>0 then self.savein=self.savein-dt; if self.savein<=0 then self:save(false) end end
end
return App

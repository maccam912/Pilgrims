-- Drive the real Defold GUI script from LuaJIT, with only the native engine calls
-- stubbed. Android device tests still validate the renderer, font layout and saves.
local G=require("sim.game")
local C,D,W,E,S=G.core,G.data,G.world,G.work,G.story
local function noop() end
local ww,hh=2400,1080
local function vec(x,y,z,w) return {x=x or 0,y=y or 0,z=z or 0,w=w or 0} end
hash=function(k) return k end
vmath={vector3=vec,vector4=vec}
local known={}
for line in io.lines('assets/world.atlas') do
    local id=line:match('/([^/]+)%.png')
    if id then known[id]=true end
end
for line in io.lines('assets/faces.atlas') do
    local id=line:match('/([^/]+)%.png')
    if id then known[id]=true end
end
for id in pairs(require("view.bindings")) do known[id]=true end
local count,hi=0,0
local mapdata
local function node()
    count=count+1
    assert(count<=6144,"GUI pool exhausted")
    return {}
end
gui=setmetatable({
    PIVOT_CENTER=1,PIVOT_W=2,PIVOT_E=3,
    get_font_resource=hash,
    new_box_node=node,new_text_node=node,
    play_flipbook=function(_,id) assert(known[id],"Unknown atlas animation "..id) end,
    new_texture=function(_,w,h,_,pixels) assert(#pixels==w*h*4);mapdata=pixels;return true end,
    set_texture_data=function(_,w,h,_,pixels) assert(#pixels==w*h*4);mapdata=pixels end,
    set_position=function(_,p) assert(p.x==p.x and p.y==p.y) end,
    set_scale=function(_,p) assert(p.x==p.x and p.y>=0) end
},{__index=function() return noop end})
resource={get_text_metrics=function(f,label)
    local _,n=label:gsub("[^\128-\191]","")
    return {width=n*(f=="serif" and 42 or 23)}
end}
window={get_size=function() return ww,hh end,get_safe_area=function()
    return {inset_left=ww/hh>1.8 and 136 or 0} end,set_listener=noop}
sys={get_sys_info=function() return {system_name="Android"} end,
    get_engine_info=function() return {is_debug=false} end,
    get_config_string=function(_,v) return v end,get_save_file=function() return ".tools/no-file" end}
msg={post=noop}
sound=setmetatable({},{__index=function() return noop end})
local Storage=require("main.storage")
Storage.save=function(slot,s,cam,stamp) return {slot=slot,stamp=(stamp or 0)+1,people=#s.people,name=s.name,region=s.region,date=C.date(s),mode=s.mode,seed=s.seed} end
dofile("main/village.gui_script")
local self={}
init(self)
local a=self.a
local frames=0
local function draw()
    frames=frames+1
    update(self,0)
    local u=a.ui
    assert(not u.capped,"Landscape exhausted its GUI budget")
    hi=math.max(u.n,hi)
    for _,hit in ipairs(u.hits) do
        assert(hit.x>=0 and hit.y>=0 and hit.x<=u.w and hit.y<=u.h,
            (a.page or "map").." control out of bounds "..hit.key)
    end
end
local function tap(id)
    local u=a.ui
    for i=#u.hits,1,-1 do
        local hit=u.hits[i]
        if hit.key==id then
            assert(u:pick(hit.x,hit.y).key==hit.key,"Masked hit target "..hit.key)
            local x,y=hit.x*u.sx,720-hit.y*u.sy
            on_input(self,"touches",{touch={{x=x,y=y,id=1,pressed=true}}})
            on_input(self,"touches",{touch={{x=x,y=y,id=1,released=true}}})
            return draw()
        end
    end
    error("Missing "..id.." on "..tostring(a.page))
end
local function page(id,tab)
    a:clear();a:open(id);a.tab=tab or 1;a.openTime=.25
    draw()
end
draw()
tap("settings");assert(a.settings.music and a.settings.ambience)
for _,n in ipairs({3,2,1}) do tap("light:"..n);assert(a.settings.light==n) end
local first=a.song;tap("another");assert(a.song and a.song~=first)
for _,id in ipairs({"music","ambience","sounds"}) do
    tap("toggle:"..id);assert(not a.settings[id])
    for j=1,5 do
        tap("listen:"..id..":"..j)
        assert(a.settings[id] and a.settings[id.."_level"]==j)
    end
end
tap("back")
tap("guide");tap("topic:2");assert(a.tab==2)
tap("volume_guide:2");for i=9,16 do tap("topic:"..i) end;tap("volume_guide:3");tap("topic:17");tap("topic:18");tap("topic:19");tap("topic:20");tap("topic:21");tap("back")
tap("guide");tap("volume_guide:3");for n=22,24 do tap("topic:"..n) end;tap("back")
tap("guide");tap("volume_guide:4");for n=25,32 do tap("topic:"..n) end;tap("back")
tap("new");tap("found");assert(a.slot==1)
tap("menu");tap("title");tap("slots");tap("slot:3")
tap("climate:2");tap("found");assert(a.slot==3 and not a.slots[2])
tap("menu");tap("title");tap("slots");tap("slot:2");tap("back");tap("back")
tap("new");tap("climate:3");tap("difficulty:2");tap("found")
assert(a.slot==2 and a.slots[1] and a.slots[3])
assert(a.s.region==3)
tap("pause")
local s=a.s
do
    local u=a.ui
    local function finger(key,pressed,released)
        for _,hit in ipairs(u.hits) do
            if hit.key==key then
                local pt={x=hit.x*u.sx,y=720-hit.y*u.sy,id=1,pressed=pressed,released=released}
                on_input(self,"touches",{touch={pt}})
                return
            end
        end
        error(key)
    end
    for _,key in ipairs({"build","mark","road","work","stores","council","trade","map","pause"}) do
        finger(key,true)
        a.time=a.time+.51;draw()
        assert(a.touch.hinted,key)
        finger("map");draw();assert(a.touch.key=="map")
        finger("map",false,true);draw()
        assert(not a.page and not a.tool and a.speed==0,"Long press triggered "..key)
    end
end
tap("cutaway");assert(a.cutaway);tap("cutaway");assert(not a.cutaway)
local F=require("view.valley")
for _,h in ipairs(a.hulls) do if h.building then
    assert(h.mask and #h.mask==128)
    if h.k==W.center then
        assert(F.pick(a,h.x,h.y-h.h*.14)==h.k,"Roof did not select hall")
    end
end end
-- A status symbol is above its roof. The terrain below the icon is
-- still available to the road brush and to footprint mode.
do
    local hut=s.map.bytype.gather[1]
    assert(E.staff(s,hut,-1));a:changed()
    local z=a.camera.z
    for _,zoom in ipairs({.75,1.11,1.87}) do
        a.camera.z=zoom;draw()
        local marker
        for _,r in ipairs(a.signs) do if r[5]==hut.k then marker=r end end
        assert(marker and marker[4]=="pause")
        local x,y=marker[1],marker[2]
        assert(F.pick(a,x,y)==hut.k)
        local k=F.tile(a,x,y)
        a.tool="road";assert(F.pick(a,x,y)==k);a.tool=nil
        a.cutaway=true;assert(F.pick(a,x,y)==k);a.cutaway=false
    end
    a.camera.z=z
    assert(E.staff(s,hut,1));a:changed();draw()
end
local function pinch(factor,released)
    local touches={}
    for i=1,2 do
        touches[i]={id=i,x=640+(i*2-3)*factor*132,y=360,released=released}
    end
    on_input(self,"touches",{touch=touches})
end
F.center(a,W.key(4,2))
tap("pause");tap("pause");assert(a.camera.goal and a.speed==0)
a.camera.dx,a.camera.dy=123,456
pinch(1);assert(not a.camera.goal and a.camera.dx==0 and a.camera.dy==0)
pinch(1.5);pinch(2,true);assert(a.camera.z>1.6 and not a.pinch)
tap("map")
-- Minimap UVs start on the bottom row in Defold. A river tile must be in
-- the same place as the corresponding terrain, site and survey hit targets.
for _,t in ipairs(s.map.tiles) do
    local i=(W.key(t.x,-t.y)-1)*4+1
    assert((mapdata:sub(i,i+2)==string.char(59,150,177))==t.wet)
end
tap("jump");assert(not a.page and math.abs(a.camera.x)<1)
tap("road");tap("survey");tap("survey_map");tap("survey_start");tap("jump")
assert(a.origin==W.center and a.page=="survey_map")
a:plan_path(W.key(-4,0));draw()
assert(a.survey and a.survey.clear>=1)
tap("survey_zoom");tap("survey_lay")
assert(a.tool=="road" and s.map.queue[W.key(-4,0)].pave)
tap("survey_undo");tap("confirm");assert(#s.orders==0);tap("finish")
a.camera.goal=nil
tap("build");tap("plan:cabin");tap("prepare");a.sel=W.key(2,1);draw()
tap("place");assert(s.map.build[W.key(2,1)])
tap("charter");tap("guide");tap("look:"..W.key(2,1))
assert(not a.page and a.sel==W.key(2,1))
tap("cancel");tap("charter");tap("goal:1")
assert(not a.page and a.sel==W.key(2,1) and a.speed==0)
tap("cancel");tap("warnings");tap("look:"..W.key(2,1))
tap("remove");tap("confirm")
assert(not s.map.build[W.key(2,1)])
tap("warnings");tap("browse:cabin");assert(a.page=="build" and a.plan=="cabin")
tap("back");tap("back")
tap("charter");tap("guide")
tap("browse:smith");assert(a.plan=="smith")
tap("back");assert(a.page=="guide" and a.tab==1)
tap("browse:cabin");assert(a.page=="build" and a.plan=="cabin")
tap("back");tap("back")
tap("goal:1");assert(a.page=="build" and a.plan=="cabin")
tap("back");tap("back")
s.chapter=2
tap("charter");tap("goal:2");assert(a.page=="build" and a.plan=="hunt")
tap("back");tap("back")
s.chapter=6
tap("charter");tap("goal:2");assert(a.page=="supply" and a.item=="coat")
tap("back");tap("back")
s.chapter=14
tap("charter");tap("goal:2");assert(a.page=="trade" and a.tab==2)
tap("back");tap("back")
s.chapter=1
tap("work");tap("tab:2");tap("person:1");tap("family");tap("person:11")
tap("family");tap("move_home");tap("pin_home")
assert(s.people[1].pinned==s.people[11].home and s.people[11].pinned==s.people[1].pinned)
tap("unpin_home");assert(not s.people[1].pinned and not s.people[11].pinned)
tap("back");tap("back");tap("members:"..s.people[11].home)
tap("person:2");tap("back");tap("back");tap("back");assert(a.page=="family" and a.person==1)
tap("back");tap("back");assert(a.tab==2 and a.page=="work")
tap("back");tap("council");tap("policy");tap("policy_heat:1");assert(s.policy.heat==1)
tap("back");tap("back");tap("stores");tap("stock:tools");tap("cap:more");assert(s.limits.tools);tap("cap:auto");assert(not s.limits.tools)
tap("supply:tools");assert(a.tab==3);tap("method:-1");tap("supply:coal");tap("supply:log")
assert(a.item=="log" and a.page=="supply")
tap("back");tap("back");assert(a.tab==2 and a.item=="tools")
tap("stock:tools");assert(a.page=="stock")
tap("back");assert(a.page=="stores")
tap("tab:2");tap("stock:chart");tap("supply:chart");tap("supply:ink");tap("supply:honey")
tap("instructions:honey");tap("keep:10");tap("save_order");assert(a.page=="supply" and C.reserve(s,"honey")==10)
tap("instructions:honey");tap("clear_order");tap("save_order")
tap("back");tap("back");assert(a.item=="chart")
tap("guild:chart");tap("guild_amount:100");tap("guild_amount:-10")
tap("next");tap("prev");tap("supply:ink");tap("back");tap("examine:guilds");tap("back")
assert(a.page=="guild" and a.item=="chart" and a.topic==96)
a:clear();a.speed=8
for i=1,100 do update(self,.125); if s.event then break end end
assert(s.event);tap("choice:0");assert(not s.event and not a.page);a.speed=0
-- Preview a real visitor and reopen that decision before admitting her.
-- Journal links must still reach the correct resident after a save.
do
    local v=G.new(607844,1)
    local P=require("tests.play")
    for _,id in ipairs({"cabin","house"}) do assert(E.place(v,id,P.site(v,id),true)) end
    C.house(v)
    v.day=9*96+61;v.policy.arrivals=true
    S.day(v)
    local rng=v.rng
    a:start(v,1,nil,22);draw()
    local expected=a.gate[5].people[5]
    for i=1,5 do tap("visitor:"..i) end
    assert(a.gate[1].people[1].name==expected.name and rng==v.rng)
    v=G.restore(G.pack(v));a:start(v,1,nil,23);draw()
    assert(a.gate[1].people[1].name==expected.name)
    tap("choice:2");assert(not v.event and not a.page and not a.gate)
    local p=v.people[#v.people]
    assert(p.face==expected.face and p.name==expected.name)
    v=G.restore(G.pack(v));a:start(v,1,nil,24);draw()
    tap("council");tap("journal");tap("person:"..p.id)
    assert(a.page=="person" and a.person==p.id)
    v.day=v.day+96;v.mood=25;S.day(v)
    a:start(v,1,nil,25);draw()
    assert(a.gate[1] and not a.gate[2])
    tap("choice:3")
    a:start(s,1,nil,26);draw()
end
for _,size in ipairs({{2400,1080},{1280,720},{1024,768},{2160,1080}}) do
    ww,hh=unpack(size)
    for _,id in ipairs({"guide","menu","settings","credits","charter","policy","work","stores","map","calendar","mood","food","warnings","journal","trails","trade","ledger","council","slots"}) do
        page(id)
    end
    page("ledger");tap("accounts:coin");tap("period:2");tap("point");tap("period:1")
    assert(a.focus==0)
    tap("budget");tap("office:2");assert(a.tab==2 and a.page=="commons")
    tap("back");tap("accounts:coin");assert(a.page=="accounts");tap("back")
    page("work");tap("tab:5");tap("specialty:Food")
    tap("class:2");tap("class:3");tap("class:1")
    local pupil=G.training.roster(s,"Food",1)[1].p
    tap("pupil:"..pupil.id);assert(a.tab==7);tap("preference");assert(pupil.calling=="Food")
    tap("preference");assert(not pupil.calling);tap("browse:school");assert(a.plan=="school" and not pupil.course)
    tap("back");assert(a.page=="pupil")
    tap("back");assert(a.page=="work" and a.tab==5 and a.focus=="Food")
    tap("tab:2");tap("person:1");tap("pupil:1");tap("back");assert(a.page=="person")
    page("council");tap("roads");tap("roadguide");tap("back")
    tap("projects");tap("objective:1");tap("back")
    tap("tab:4");tap("objective:2");tap("landmark");tap("back");tap("back")
    tap("back");assert(a.page=="roads")
    for i=2,#G.realm.lands do tap("land:"..i);tap("party");tap("back") end
    page("trade",3);tap("receipts");tap("back");tap("stores")
    tap("stock:tools");tap("instructions:tools");tap("keep:10");tap("save_order")
    assert(s.rules.tools.keep>=10)
    local stage=s.chapterwork.stage
    s.chapterwork.stage=1
    tap("instructions:tools");tap("clear_order");tap("keep:1");tap("ordermode:3")
    tap("threshold:10");tap("volume:4");tap("auto_offer");tap("save_order")
    assert(s.rules.tools.keep==1 and s.rules.tools.line==10 and s.rules.tools.requests)
    tap("trade");tap("tab:3");tap("instructions:tools");tap("clear_order");tap("save_order")
    assert(not s.rules)
    page("council");tap("commons");tap("funding:2");tap("service:2");tap("save_budget")
    assert(s.commons[1].plan==2 and s.commons[1].mode==2)
    tap("service_year");tap("cell:4");tap("crew:3");tap("annual");tap("back")
    assert(G.commons.mode(s,1,4)==2 and a.funding==2)
    tap("budget");tap("service_year");tap("cell:4");tap("crew:3");tap("adopt")
    assert(G.commons.mode(s,1,4)==3 and G.commons.mode(s,1,1)==2)
    tap("back")
    tap("budget");tap("instructions:coin");tap("back");tap("back");tap("office:3")
    tap("funding:3");tap("projects");tap("back")
    s.commons=nil
    s.chapterwork.stage=stage
    page("roads")
    tap("tab:2");tap("tab:3");tap("tab:1")
    for id,n in pairs({work=4,knowledge=#D.branches,trade=3,ledger=5,stores=2,map=3}) do
        for i=1,n do
            page(id,i)
            for j=2,a.maxpage do a.index=j;draw() end
        end
    end
    for _,g in ipairs(D.build_groups) do
        for _,id in ipairs(g.ids) do
            a:pick_plan(id);page("build")
        end
    end
    for _,id in ipairs(D.stock_order) do
        a.item=id;page("stock");tap("accounts:"..id);tap("back");assert(a.item==id)
    end
    for id in pairs(D.tech) do a.focus=id;page("discovery") end
    for i,kind in ipairs(W.land.types) do
        a.siteType=i;page("map",2)
        a:inspect(s.map.lodes[kind][1]);draw()
    end
    for id,book in ipairs(G.projects.stories) do
        s.province=id
        page("landmark")
        for n,t in ipairs(book) do
            page("projects",n)
            for j=1,#G.projects.conditions(s,n) do tap("objective:"..j);tap("back") end
        end
    end
    s.province=1
    for i=1,#S.chapters+1 do s.chapter=i;page("charter") end
    for _,p in ipairs(s.people) do a.person=p.id;page("person") end
    a:clear();a.camera.z=.56
    for _,y in ipairs({-63,-13,0,35,62}) do
        for _,x in ipairs({-63,-10,0,11,63}) do
            a.camera.x=(x-y)*72;a.camera.y=(x+y)*36;draw()
        end
    end
    for _,b in ipairs(s.buildings) do a:inspect(b.k);draw() end
end
-- Following a research grant used to erase the selected Treasury period,
-- crashing on Back. Exercise two real grants, a second page and nested Back.
do
    local v=G.new(7346)
    v.tech.smelting=true;v.winters=1;v.ideas=20;v.stock.coin=1000
    v.totals.firewood=120;v.totals.clay=42
    for i=5,8 do
        v.day=i*D.season_length;v.tick_count=v.day*D.ticks
        C.finish_research(v)
        G.life.close_season(v)
        if i==7 then assert(C.learn(v,"earth")) end
    end
    assert(C.learn(v,"glaze"))
    for _,source in ipairs({"build","guild","projects","trails","visitors"}) do
        C.adjust(v,"coin",-100,source)
    end
    a:start(G.restore(G.pack(v)),1,nil,20)
    page("stores");tap("accounts:coin")
    for _,period in ipairs({0,-1,1}) do
        tap(period==0 and "period:1" or period<0 and "period:2" or "earlier")
        if period==0 then tap("next") end
        assert(a.focus==period)
        tap(period==0 and "source_line:6" or "source_line:1")
        assert(a.page=="knowledge" and not a.focus)
        tap("tab:4");tap("examine:glaze");assert(a.focus=="glaze")
        tap("back");assert(a.page=="knowledge" and a.tab==4)
        tap("back");assert(a.page=="accounts" and a.item=="coin")
        assert(a.focus==period and a.book.offset==period and a.index==(period==0 and 2 or 1))
    end
    tap("back");assert(a.page=="stores")
end
-- Expense links lead to a working control for an existing site, including
-- unique services, districts and recipes with more than one producer.
do
    local v=G.new(7346)
    local college,hall,furnace=W.key(1,0),W.key(2,0),W.key(2,1)
    assert(E.place(v,"college",college,true))
    assert(E.place(v,"lyceum",hall,true))
    assert(E.place(v,"smith",W.key(2,2),true))
    assert(E.place(v,"steelworks",furnace,true))
    assert(E.cycle(v,v.map.build[furnace]))
    v.stock.folio=12;v.stock.plank=2
    C.adjust(v,"folio",-4,"works:college")
    C.adjust(v,"folio",-2,"works:lyceum")
    C.adjust(v,"plank",-1,"works:steelworks")
    v.stock.herbs=12
    C.adjust(v,"herbs",-5,"training")
    C.adjust(v,"herbs",-3,"request:herbs")
    C.adjust(v,"herbs",-1,"treatment")
    a:start(v,1,nil,20)
    page("stores",2);tap("stock:folio");tap("accounts:folio")
    tap("source_line:1");assert(a.page=="work" and a.topic.vacancy==college)
    tap("minus:"..college);assert(v.map.build[college].want==0)
    tap("back");assert(a.page=="accounts" and a.item=="folio" and a.focus==0)
    tap("source_line:2");assert(a.page=="ward" and a.wardId==hall)
    tap("back");assert(a.page=="accounts" and a.item=="folio")
    tap("back");tap("back");tap("tab:1");tap("stock:plank");tap("accounts:plank")
    tap("source_line:1");assert(a.page=="supply" and a.item=="tools" and a.topic.site==furnace)
    assert(G.supply.sources.tools[a.tab].kind=="steelworks")
    tap("back");assert(a.page=="accounts" and a.item=="plank")
    tap("back");tap("back");tap("stock:herbs");tap("accounts:herbs")
    tap("source_line:1");assert(a.page=="work" and a.tab==5 and a.classFilter==2)
    tap("back");tap("source_line:2");assert(a.page=="trade" and a.tab==2)
    tap("back");tap("source_line:3");assert(a.page=="care")
    tap("back");assert(a.page=="accounts" and a.item=="herbs")
end
-- Start from a missing prerequisite, inspect the live study, then return
-- to town and finish it with the clock running at 8x.
for _,size in ipairs({{2400,1080},{1024,768},{1280,720}}) do
    ww,hh=unpack(size)
    local v=G.new(7346)
    v.ideas=9
    a:start(v,1,nil,15)
    draw();tap("council");tap("knowledge");tap("examine:feasts")
    tap("examine:milling");tap("learn:milling")
    assert(not a.page and a.speed==0 and v.research.id=="milling" and v.ideas==6)
    update(self,.125);assert(v.tick_count==0)
    tap("examine:milling");tap("resume_study");assert(a.speed==1 and not a.page)
    tap("speed");tap("speed");assert(a.speed==8)
    for i=1,6 do update(self,.125) end
    local progress=C.research_progress(v,a.part)
    assert(progress>.4 and progress<.5 and not v.tech.milling)
    tap("council");tap("knowledge");tap("tab:2");tap("examine:stonework")
    tap("examine:milling");assert(a.focus=="milling" and v.ideas==6)
    update(self,.125);assert(C.research_progress(v,a.part)==progress)
    assert(a:save(false))
    a:start(v,1,nil,16)
    assert(a.speed==0 and C.research_progress(v,a.part)==progress)
    draw();tap("examine:milling");tap("resume_study")
    tap("speed");tap("speed")
    for i=1,8 do update(self,.125) end
    assert(v.tech.milling and not v.research and a.message=="Learned Millstones")
    tap("council");tap("knowledge");tap("examine:feasts");tap("learn:feasts")
    assert(not a.page and a.speed==8 and v.research.id=="feasts" and v.ideas==0)
end
-- Paused redraws reuse the same forecast. Back from Policies must
-- reflect new rations and household heating without passing a day.
do
    local v=G.new()
    v.day=68
    a:start(v,1,nil,20);draw();tap("food")
    local f=a.pantry
    draw();assert(f and f==a.pantry)
    tap("policy");tap("policy_ration:1");tap("policy_heat:1");tap("back")
    assert(a.page=="food" and f~=a.pantry and a.pantry.use<f.use)
    local fuel={}
    C.forecast(v,48,fuel)
    assert(a.pantry.fuel[48]==fuel[48] and fuel[48]<f.fuel[48])
    assert(a.pantry.meals.demand==G.outlook.report(v,"food").demand)
    f=a.pantry
    tap("back");tap("food");assert(f~=a.pantry)
end
-- The actual cost and coverage change with the ration. A new job
-- must stay available immediately after a confirmed food purchase.
for _,r in ipairs({{27033,3,20,"buy_meal",7,28},{13562,2,44,"extra_meal",10,30}}) do
    local P=require("tests.play")
    local v=G.new(r[1],1,r[2])
    assert(P.place(v,"cabin"))
    P.run(v,r[3]);if v.event then assert(S.choose(v,0)) end
    local money=v.stock.coin
    a:start(v,1,nil,20);draw()
    tap("warnings");tap("outlook:1");tap("meal")
    tap(r[4]);tap("back")
    assert(a.page=="meal" and v.policy.ration==2 and v.stock.coin==money and C.food(v)==0)
    tap("policy_ration:1");tap(r[4]);tap("confirm")
    assert(v.stock.coin==money-r[6] and C.food(v)==r[5] and G.outlook.meal(v).now==100)
    local hut=v.map.bytype.gather[1]
    tap("plus:"..hut.k);tap("plus:"..hut.k)
    assert(hut.staff==3 and v.policy.ration==1)
    tap("browse:fish");assert(a.page=="build" and a.plan=="fish")
    tap("back");tap("back")
    assert(a.page=="outlook" and a.provisions.t.stock==r[5])
    P.run(v,1);assert(v.fed==1)
end
-- Even after the bed opens, a heated house can have a cold resident.
do
    local P=require("tests.play")
    local v=G.new(7346,2,2)
    local p=C.getperson(v,12)
    p.cold=1;p.health=25
    local k=P.site(v,"cabin")
    local ok,_,b=E.place(v,"cabin",k)
    assert(ok and b.staff==0 and G.warnings(v)[1].text=="Home needs crew")
    a:start(v,1,nil,21);draw();tap("warnings");tap("care");tap("look:"..k)
    assert(not a.page and a.sel==k)
    tap("priority");assert(b.staff>0 and b.priority)
    tap("policy");tap("back");assert(a.sel==k)
    P.run(v,5)
    assert(b.done and p.home>0)
    p.cold=.75;p.health=5
    v.warm=1;v.stock.firewood=90
    a:start(v,1,nil,22);draw();tap("warnings");tap("care")
    tap("warm:12");tap("back");assert(v.stock.firewood==90 and p.cold==.75)
    tap("warm:12");tap("confirm")
    assert(v.stock.firewood==87 and p.cold==0 and p.health==5)
    page("journal");tap("person:12")
    assert(a.person==12)
end
-- Follow the health alert, check a patient and review a dose from
-- the caravan. The disclosure and its price must survive Back.
do
    local P=require("tests.play")
    local v=G.new(14,2,2)
    assert(S.trade(v,"herbs",v.stock.herbs,false))
    P.run(v,103,P.basic)
    local money=v.stock.coin
    local price=S.market(v,"herbs")
    a:start(v,1,nil,20);draw()
    tap("warnings");tap("care")
    tap("person:1");tap("care");assert(a.page=="care")
    tap("buy_herbs");tap("back")
    assert(a.page=="care" and v.stock.herbs==0 and v.stock.coin==money)
    tap("buy_herbs");tap("confirm")
    assert(a.page=="care" and v.stock.herbs==1 and v.stock.coin==money-price)
    tap("supply:herbs");tap("back");assert(a.page=="care")
    v=G.new(2,1,1)
    P.run(v,17,P.basic)
    v.tech.medicine=true
    assert(E.place(v,"clinic",P.site(v,"clinic"),true));E.assign(v)
    a:start(v,1,nil,20);draw()
    assert(#a.warnings==1 and a.warnings[1].action=="care")
    a.speed=1
    for _=1,36 do
        if v.people[3].sick==0 then break end
        a:update(D.day_seconds/D.ticks+.001)
    end
    assert(v.tick>0 and v.day<20 and #G.warnings(v)==0 and #a.warnings==0)
    page("work",2);tap("care");assert(a.page=="care")
end
-- A vacant fishing pier on page two can recover without another building.
do
    local v=G.new()
    for _,row in ipairs({{"forester",2,1},{"quarry",2,2},{"cutter",1,0},
            {"smith",0,2},{"field",1,2},{"fish",2,0}}) do
        local ok,why,b=E.place(v,row[1],W.key(row[2],row[3]),true)
        assert(ok,why)
        b.want=D.building[b.type].jobs;b.priority=b.type~="fish"
    end
    E.assign(v)
    local pier=v.map.bytype.fish[1]
    assert(pier.staff==0 and C.summary(v).idle==0)
    a:start(v,1,nil,20);draw()
    tap("food");tap("outlook:1");tap("work")
    assert(a.index==2 and a.topic.vacancy==pier.k)
    tap("prev");assert(a.index==1);tap("next")
    tap("star:"..pier.k)
    assert(pier.staff==2 and pier.want==3)
    tap("back");assert(a.provisions.text:find("Already a priority"))
    tap("work");tap("prev")
    local forester=v.map.bytype.forester[1]
    tap("minus:"..forester.k);tap("minus:"..forester.k)
    assert(pier.staff==pier.want)
    tap("back");assert(a.page=="outlook")
    local hut=v.map.bytype.gather[1]
    assert(a.provisions.site==hut.k and hut.staff==0)
    v.day=72
    local _,action=G.outlook.advice(v,"food")
    assert(action=="browse:hunt")
end
-- Try both stories, inspect a maker, meet an heir, change their mind,
-- then give the object in person. Use every button on mobile and tablet.
for _,size in ipairs({{2400,1080},{1024,768},{1280,720}}) do
    ww,hh=unpack(size)
    local valley=G.new(7346)
    a:start(valley,1,nil,15)
    draw();tap("work");tap("tab:6");tap("book_help");tap("back")
    for _,skill in ipairs(G.keepsakes.order) do
        tap("keepsake:"..skill);tap("hearth:2");tap("hearth:1");tap("back")
    end
    tap("keepsake:Wild");tap("show_work");assert(a.focus=="Wild")
    tap("tab:1");assert(not a.focus);tap("back")
    tap("hearth:2");tap("nominees")
    local id=a.topic[1].p.id
    tap("person:"..id);tap("back");tap("nominate:"..id)
    assert(a.tab==2 and a.person==id)
    tap("promise");assert(valley.promise.path==2)
    tap("guild:smoked");assert(a.topic==44);tap("back")
    tap("release_maker");tap("confirm");assert(not valley.promise)
    tap("back");tap("tab:2");tap("person:1");tap("my_keepsake:1")
    assert(a.page=="keepsake" and a.person==1 and a.focus=="Wild")
    tap("promise");tap("move_home");tap("back")
    tap("watch:1");assert(a.follow==1 and not a.page)
    tap("unwatch");assert(not a.follow)
    valley.promise.ticks=120;valley.promise.days=24
    tap("keepsake:Wild");tap("seal");tap("back");assert(valley.promise)
    tap("seal");tap("confirm")
    local r=G.keepsakes.get(valley,"Wild")
    assert(r.holder==1)
    E.place(valley,"house",W.key(2,0),true)
    E.place(valley,"house",W.key(-12,0),true)
    C.house(valley);E.assign(valley)
    local camera=a.camera
    tap("move_home");tap("address:1");assert(a.camera~=camera and a.page=="address")
    tap("address:2");tap("back");assert(a.camera==camera and a.page=="move_home")
    tap("address:1")
    local dest=a.topic.list[1].home.k
    tap("relocate:"..dest)
    assert(a.camera==camera and a.page=="keepsake" and valley.people[11].home==dest)
    tap("nominees");tap("nominate:11");tap("confirm")
    assert(r.heir==11)
    tap("withdraw_heir");tap("confirm");assert(not r.heir)
    tap("nominees");tap("nominate:11");tap("confirm")
    tap("pass_on");assert(r.heir==11)
    valley.day=valley.day+192
    valley.trip={id=6,due=valley.day+14,first=11,second=2}
    valley.people[11].away=true;valley.people[2].away=true
    draw();tap("trails");assert(a.route==6)
    tap("person:2");tap("trails");assert(a.page=="trails")
    tap("person:11");tap("back");tap("back")
    assert(a.page=="keepsake" and a.focus=="Wild" and a.person==1)
    valley.day=valley.trip.due
    S.home(valley);E.assign(valley);draw()
    tap("pass_on");tap("confirm");assert(r.holder==11)
    tap("inscription");tap("person:11");tap("my_keepsake:11");assert(a.page=="keepsake" and #a.stack==0)
    tap("watch:11");tap("nav:plus");assert(a.follow==11);tap("nav:home");assert(not a.follow)
    page("work",6);tap("keepsake:Wild");tap("inscription");tap("back")
    page("journal")
    tap("entry:1");assert(a.page=="keepsake" and a.focus=="Wild" and a.person==11)
    tap("back");tap("entry:2");assert(a.page=="trails" and a.route==6)
    tap("back");assert(a.page=="journal")
end
-- Several events can land on the same dawn. Preserve the pair while a
-- menu covers the valley and leave further notices queued for their turn.
do
    local v=G.new(7346)
    a:start(v,1,nil,1)
    C.announce(v,"First","book")
    C.announce(v,"Second","cart",true)
    C.announce(v,"Third","compass")
    draw()
    assert(a.bulletin[1].text=="First" and a.bulletin[2].text=="Second")
    local remaining=a.flash
    tap("work");update(self,.125);tap("back")
    assert(a.flash==remaining and #v.map.news==1)
    a:inspect(W.center);draw()
    local cx,w=require("view.hud").banner_space(a)
    for _,hit in ipairs(a.ui.hits) do
        if hit.key=="inspector" then assert(cx+w/2<hit.x-hit.w/2) end
    end
    for i=1,29 do update(self,.125) end
    assert(a.message=="Third" and #a.bulletin==1 and #v.map.news==0)
    a:toast("Site pinned")
    assert(not a.bulletin)
    for i=1,10 do C.announce(v,i,"book") end
    assert(#v.map.news==6 and v.map.news[1].text==5)
    a:start(G.new(1777),1,nil,1);draw()
    assert(not a.bulletin and a.flash==0)
end
-- Every long season has a forecast, a response and a corresponding record.
local winter=G.new(899)
a:start(winter,1,nil,1)
local A=G.almanac
for _,size in ipairs({{2400,1080},{1024,768}}) do
    ww,hh=unpack(size)
    page("calendar");tap("almanac:1");tap("almanac:2");tap("almanac:3")
    for i,v in ipairs(A.turns.list) do
        for k in pairs(winter.stock) do winter.stock[k]=2000 end
        assert(A.forecast(winter,v.id));A.day(winter)
        local q=winter.almanac.front
        page("event");tap("preparation:2");tap("choice:0")
        tap("almanac:1");tap("preparation:2");tap("preparation:1")
        tap("prepare_turn:1");assert(q.plan==1,v.id)
        tap("almanac:2");tap("almanac:3");tap("almanac:1")
        q.steady=999;winter.day=q.finish;A.dawn(winter)
        tap("almanac:3");tap("almanac:1")
    end
    tap("almanac:2");tap("custom:1");tap("custom:1");tap("back")
end
-- Inspect a smithy almost hidden behind another roof. The visible
-- workshop must also receive taps through that roof until we move on.
do
    local v=G.new()
    local k,front=W.key(1,0),W.key(2,1)
    assert(E.place(v,"smith",k,true))
    assert(E.place(v,"house",front,true))
    E.assign(v)
    a:start(v,1,nil,20);draw()
    local function roof()
        for _,h in ipairs(a.hulls) do if h.k==front then return h end end
    end
    local still=a.settings.still
    a.settings.still=false
    assert(not roof().faded)
    a:inspect(k);F.update(a,.25);draw()
    assert(roof().faded)
    local x,y=F.view(a,W.xy(k))
    assert(F.pick(a,x,y-12)==k)
    a:clear();F.update(a,.25);draw()
    assert(not roof().faded and F.pick(a,x,y-12)==front)
    a.settings.still=true
    a:inspect(k);draw();assert(roof().faded)
    a:clear();draw();assert(not roof().faded)
    a.settings.still=still
end
-- A direct link to Supply or Jobs should reveal the requested
-- workplace once and still allow deliberate paging.
do
    local v=G.new(7346)
    local last
    for i=1,7 do
        local ok,_,b=E.place(v,"smith",W.key(-i,3),true)
        assert(ok);last=b
    end
    local _,_,clinic=E.place(v,"clinic",W.key(0,3),true)
    v.stock.ore=0
    E.assign(v)
    a:start(v,1,nil,20)
    a:inspect(last.k);draw();tap("supply:ore")
    assert(a.item=="ore" and a.page=="supply")
    tap("back");tap("supply:tools")
    assert(a.index==3 and a.topic.site==last.k)
    tap("prev");draw();assert(a.index==2)
    tap("next");tap("star:"..last.k);assert(last.priority and a.index==3)
    tap("look:"..last.k);assert(a.sel==last.k)
    a:inspect(clinic.k);draw();tap("work")
    assert(a.index==2 and a.topic.vacancy==clinic.k)
    tap("look:"..clinic.k);assert(a.sel==clinic.k)
    local lastPier
    for i=1,4 do
        local k=W.span(v,W.key(0,-i),true).near
        local ok,_,b=E.place(v,"fish",k,true)
        assert(ok);lastPier=b
    end
    v.stock.roots=C.foodcap(v);E.assign(v)
    a:inspect(lastPier.k);draw();tap("food")
    assert(a.page=="food");tap("back");tap("supply:fish")
    assert(a.index==2);tap("browse:barn");assert(a.plan=="barn")
    tap("back");assert(a.page=="supply" and a.index==2)
    v.stock.roots=0;v.limits.fish=0;E.assign(v)
    tap("look:"..lastPier.k);tap("stock:fish");assert(a.item=="fish")
    a:start(winter,1,nil,20);draw()
end
-- Check every manufacturing route in both orientations of the book.
for _,size in ipairs({{2400,1080},{1024,768}}) do
    ww,hh=unpack(size)
    for _,id in ipairs(D.stock_order) do
        if G.supply.sources[id] then
            a.item=id;a.topic=nil
            for i=1,#G.supply.sources[id] do page("supply",i) end
        end
    end
end
local smith
for i=1,5 do local _,_,site=E.place(winter,"smith",W.key(i,2),true);smith=site end
E.assign(winter)
a.item="tools";page("supply",2);tap("next");tap("use_method:"..smith.k)
assert(smith.recipe==2 and a.index==1)
tap("minus:"..smith.k);tap("plus:"..smith.k);tap("star:"..smith.k)
assert(smith.want==1 and smith.priority)
tap("look:"..smith.k);tap("supply:tools")
assert(a.tab==2 and a.page=="supply");tap("back");assert(a.sel==smith.k)
winter.tech.guilds=true;winter.stock.coin=500
tap("supply:tools");tap("guild:tools");tap("guild_amount:10");local qty=a.topic
tap("hire_guild");tap("back");assert(not winter.workorder)
tap("hire_guild");tap("confirm")
assert(winter.workorder and winter.workorder.amount==qty and a.page=="guild")
tap("supply:tools");tap("guild:tools");assert(a.page=="guild")
page("stores");tap("guild:tools");tap("stop_guild");tap("confirm")
assert(not winter.workorder and a.page=="stores")
do
    local v=G.new()
    a:start(v,1,nil,20)
    draw();tap("food");tap("outlook:1")
    for i=1,4 do tap("outlook:"..i);tap("read_projection");assert(a.focus and a.focus>1) end
    tap("back");tap("farms");tap("browse:field");assert(a.plan=="field")
    local fields={}
    for i=1,7 do
        local _,_,b=E.place(v,"field",W.key(i,1),true)
        fields[i]=b
    end
    E.assign(v)
    local k=fields[7].k
    for _,b in ipairs(fields) do G.crops.note(v,b,"ready") end
    page("journal")
    tap("farms:1");tap("next");tap("plot:"..k);tap("all_plots")
    assert(a.focus==k and a.index==2)
    tap("schedule:"..k);tap("cycle_crop:1");tap("plant")
    assert(fields[7].crop=="grain" and not fields[7].rotation)
    v.tech.rotation=true
    tap("schedule:"..k);tap("cycle_crop:2");tap("cycle_crop:3");tap("cycle_crop:3")
    tap("stagger");tap("confirm")
    assert(a.focus==k and a.page=="farms" and fields[7].crop=="grain" and fields[6].crop=="roots")
    tap("supply:grain");tap("back");tap("look:"..k);tap("farms");assert(a.focus==k)
    v.day=71;fields[1].sown=1
    page("warnings")
    tap("farms");assert(a.focus==fields[1].k)
    local coast=G.new(538931,4)
    E.place(coast,"smith",W.key(1,0),true)
    for _,tile in ipairs(coast.map.tiles) do if tile.kind=="ore" then tile.far=true end end
    coast.stock.ore=1;coast.stock.coin=120
    local n,cost=G.outlook.quote(coast)
    a:start(coast,1,nil,20)
    draw();tap("food");tap("outlook:1");tap("outlook:3")
    tap("buy_ore");tap("back");assert(coast.stock.ore==1)
    tap("buy_ore");tap("confirm");assert(coast.stock.ore==1+n and coast.stock.coin==120-cost)
end
-- One empty bed is not enough to complete Welcome 18 settlers. After
-- ordering sufficient housing, follow the crew before tuning visitor policy.
do
    local v=G.new(607844,3,2)
    v.chapter=9
    for i=1,3 do C.add_person(v,24) end
    assert(E.place(v,"market",W.key(-2,2),true))
    assert(E.place(v,"cabin",W.key(0,2),true))
    assert(E.place(v,"cabin",W.key(2,0),true))
    C.house(v)
    assert(#v.people==15 and C.beds(v)==16)
    a:start(v,1,nil,20);draw();tap("charter");tap("goal:2")
    assert(a.page=="build" and a.plan=="cabin")
    tap("prepare");local k=W.key(1,0);a.sel=k;draw();tap("place")
    tap("charter");tap("goal:2");assert(a.sel==k and not a.page)
    local b=v.map.build[k]
    b.done=true;b.remaining=0;W.index(v);C.house(v,b)
    tap("cancel");tap("charter");tap("goal:2");assert(a.page=="policy")
end
-- Choose a first crop before builders leave, even when the site is
-- pinned through a shortage and revisited after a save.
for _,size in ipairs({{2400,1080},{1024,768},{1280,720}}) do
    ww,hh=unpack(size)
    local v=G.new(607844,3,2)
    local k=W.key(1,0)
    v.stock.log=0
    a:start(v,1,nil,20)
    a.item="grain";page("supply");tap("browse:field")
    assert(a.methods.field=="grain")
    tap("field_crop:3");tap("materials");tap("back")
    assert(a.methods.field=="flax")
    tap("prepare");a.sel=k;draw();tap("materials");tap("pin_site")
    assert(v.blueprint.crop=="flax")
    v=G.restore(G.pack(v));v.stock.log=20
    a:start(v,1,nil,20);draw()
    tap("build");tap("blueprint");tap("visit_site");tap("place")
    local b=v.map.build[k]
    assert(b.crop=="flax" and b.next_crop=="flax" and not v.blueprint)
    tap("build");tap("group:3");assert(not a.methods.field)
    tap("field_crop:2");tap("prepare")
    a.sel=W.key(2,0);draw();tap("place")
    local other=v.map.build[W.key(2,0)]
    assert(other.crop=="grain" and other.next_crop=="grain")
end
-- The fourth source of tools is the steelworks' second recipe. Exercise
-- every catalogue link with real orders, including rock and woodland sites.
do
    local Q,P=G.supply,require("tests.play")
    local count=0
    for _,id in ipairs(D.stock_order) do
        for n,r in ipairs(Q.sources[id] or {}) do
            local v=G.new(1,1,2)
            assert(E.place(v,"bridge",W.center,true))
            for tech in pairs(D.tech) do v.tech[tech]=true end
            for item,cost in pairs(D.building[r.kind].cost) do v.stock[item]=v.stock[item]+cost end
            a:start(v,1,nil,20);a:action("supply:"..id);draw()
            for _=1,#Q.sources[id] do if a.tab==n then break end;tap("method:1") end
            assert(a.tab==n)
            if r.kind=="mine" or r.kind=="quarry" then tap("find_rock:"..r.kind)
            else tap("browse:"..r.kind);tap("prepare") end
            if not a.sel then a.sel=assert(P.site(v,r.kind));draw() end
            local k=a.sel
            tap("place")
            assert(Q.matches(v.map.build[k],r),id.." / "..r.kind)
            count=count+1
        end
    end
    assert(count>=66)
end
-- The first method survives a saved pin and repeat placement. An
-- unfinished workshop can switch methods without cancelling the build.
do
    local v=G.new(1,1,2)
    v.tech.spinning=true;v.stock.plank=0
    local k=W.key(1,0)
    a:start(v,1,nil,20);a:action("supply:cloth");draw()
    tap("method:1");tap("browse:weave");tap("prepare")
    a.sel=k;draw();tap("materials");tap("pin_site")
    assert(v.blueprint.recipe==2)
    v=G.restore(G.pack(v))
    v.stock.log=50;v.stock.plank=50;v.stock.stone=50
    a:start(v,1,nil,20);draw()
    tap("build");tap("blueprint");tap("visit_site");tap("repeat");tap("place")
    assert(v.map.build[k].recipe==2)
    a.sel=W.key(2,0);draw();tap("place")
    assert(v.map.build[W.key(2,0)].recipe==2)
    tap("cancel")
    a:action("supply:cloth");draw()
    assert(a.tab==2 and G.supply.status(v,"cloth",E)=="Under construction")
    tap("look:"..k);tap("recipe");tap("priority")
    assert(v.map.build[k].recipe==1 and v.map.build[k].priority)
    tap("cancel");tap("build");tap("group:4");tap("plan:smith")
    tap("build_method:2");tap("plan:weave");tap("plan:smith")
    tap("prepare");a.sel=W.key(0,2);draw();tap("place")
    assert(v.map.build[W.key(0,2)].recipe==2)
end
-- Comparing a woodland site or bridge after a long pan must not buy a
-- building off screen. Return to the original preview with one tap.
for _,size in ipairs({{2400,1080},{1024,768},{1280,720}}) do
    ww,hh=unpack(size)
    local v=G.new(607844,3,2)
    local n,logs=#v.buildings,v.stock.log
    v.stock.plank=5
    a:start(v,1,nil,20)
    draw();tap("build");tap("group:2");tap("plan:forester");tap("prepare")
    local k=W.find_wood(v,"forester")
    assert(k and a.sel==k)
    local function away()
        a.camera.x=1200;a.camera.y=900;a.camera.goal=nil
        draw();tap("frame_site")
        for _=1,20 do update(self,.05) end
        draw()
        assert(#v.buildings==n and v.stock.log==logs)
    end
    away()
    assert(a.sel==k and require("view.valley").site_visible(a))
    tap("cancel")
    local span=W.span(v,W.center,true)
    a:inspect(span.center);draw();tap("build_here");tap("prepare")
    away()
    assert(require("view.valley").site_visible(a))
    tap("place");assert(v.map.build[span.center])
end
-- Guide the player across the river without placing anything until confirmed.
do
    local v=G.new(45670,4,2)
    local n=#v.buildings
    a:start(v,1,nil,20)
    draw();tap("build");tap("group:2");tap("plan:mine");tap("prepare")
    assert(a.page=="confirm")
    tap("confirm")
    assert(a.tool=="bridge" and a.sel==S.charter.first_span(v) and #v.buildings==n)
    a:clear();draw();tap("build");tap("group:2");tap("plan:quarry");tap("prepare")
    assert(a.tool=="quarry" and a.sel==W.find_rock(v,"quarry") and #v.buildings==n)
    for _,t in ipairs(v.map.tiles) do if t.kind=="ore" then W.change(v,t.k,0) end end
    assert(E.place(v,"mine",W.key(2,2),true))
    E.assign(v)
    a:inspect(W.key(2,2));draw();tap("find_rock:mine");tap("confirm")
    assert(a.page=="trade" and a.index==2)
    tap("stock:ore");tap("supply:ore");tap("find_rock:mine");tap("back")
    assert(a.page=="supply" and a.item=="ore")
    local ok,_,f=E.place(v,"steelworks",W.key(2,1),true)
    assert(ok)
    v.stock.tools=0;v.stock.steel=2;v.stock.plank=1
    a:start(v,1,nil,20)
    draw();tap("food");tap("outlook:1");tap("outlook:3")
    local _,key=G.outlook.advice(v,"tools")
    tap(key)
    assert(a.page=="supply" and a.item=="tools" and f.recipe==1)
    tap("use_method:"..f.k);assert(f.recipe==2)
end
-- The first river charter respects a pinned crossing.
do
    local v=G.new(7346)
    v.chapter=10;v.stock.plank=10
    local span=W.span(v,W.key(4,3),true)
    v.blueprint={id="bridge",k=span.center}
    a:start(v,1,nil,20)
    page("charter");tap("goal:1");tap("prepare")
    assert(a.tool=="bridge" and a.sel==span.center and not v.map.far)
    tap("place");page("charter");tap("goal:1")
    assert(a.sel==span.center and not a.page and not v.map.far)
    v.map.build[span.center].done=true;W.index(v)
    page("charter");tap("far_bank");tap("prepare")
    local site=a.sel
    assert(a.tool=="shed" and site~=span.far and v.map.tiles[site].far and not v.map.build[site])
    tap("place");page("charter");tap("goal:1");assert(a.sel==site)
end
-- Use existing buildings for service, treatment and recipe goals.
do
    local v=G.new(7346)
    a:start(v,1,nil,20)
    page("projects",5);tap("objective:3");tap("browse:cabin");assert(a.plan=="cabin")
    v.policy.family=false
    page("projects",5);tap("objective:3");tap("policy");assert(a.page=="policy")
    page("projects",5);tap("objective:5");tap("supply:herbs");assert(a.item=="herbs")
    local k=W.key(1,0)
    assert(E.place(v,"hearthcourt",k,true))
    local hall=v.map.build[k]
    hall.cycle=9
    for _,id in ipairs({"coin","brick","cart","plank"}) do v.stock[id]=500 end
    page("projects",5);tap("objective:2");tap("ward:"..k)
    assert(a.page=="ward" and a.wardId==k)
    tap("minus:"..k);assert(hall.want==0)
    tap("star:"..k);tap("plus:"..k);assert(hall.want==1 and hall.priority)
    tap("improve");assert(hall.level==2)
    tap("back");assert(a.page=="objective" and a.topic.n==5 and a.topic.i==2)
    v=G.new(7346,1,2,5);a:start(v,1,nil,20)
    assert(E.place(v,"brewery",k,true))
    page("projects",3);tap("objective:2");tap("look:"..k);tap("recipe")
    assert(G.projects.metrics.mead[3](v)==1)
    page("projects",6);tap("objective:3");tap("stores");assert(a.page=="stores")
end
-- Teaching alone cannot advance a course. Provide a way to fix staffing.
do
    local v=G.new(27033,2,2)
    local k=W.key(1,0)
    assert(E.place(v,"school",k,true))
    local p=v.people[1]
    for _,person in ipairs(v.people) do person.away=person~=p end
    v.map.build[k].priority=true;v.stock.herbs=6;v.ideas=10
    E.assign(v)
    assert(G.training.enrol(v,p,"Care"))
    a:start(v,1,nil,20)
    page("work",5);tap("class:2");tap("pupil:1")
    tap("look:"..k);assert(not a.page and a.sel==k)
end
-- Full classes include the scouts. Reach the expedition and get back to
-- the same class, both from a candidate and from the school itself.
for _,size in ipairs({{2400,1080},{1280,720},{1024,768}}) do
    ww,hh=unpack(size)
    local v=G.new(239,2)
    local k=W.key(1,0)
    assert(E.place(v,"school",k,true))
    assert(E.place(v,"camp",W.key(2,0),true))
    v.stock.coin=120;v.ideas=12;v.stock.plank=40
    E.assign(v)
    local ok,_,one,two=S.can_travel(v,1)
    assert(ok and G.training.enrol(v,one,"Wood") and G.training.enrol(v,two,"Wood"))
    assert(S.travel(v,1));E.assign(v)
    a:start(v,1,nil,20)
    page("work");tap("tab:5");tap("specialty:Wood")
    tap("pupil:"..G.training.roster(v,"Wood",1)[1].p.id)
    tap("class_list");assert(a.page=="work" and a.tab==5 and a.classFilter==2)
    tap("pupil:"..one.id);tap("trails");assert(a.route==1)
    tap("back");tap("back");assert(a.page=="work" and a.classFilter==2)
    tap("look:"..k);tap("class_list");tap("pupil:"..two.id)
    tap("trails");assert(a.route==1)
end
-- Objective details keep their identity through nested menus and suggest
-- the correct good and outstanding quantity, including a partial shipment.
do
    local v=G.new(7346)
    v.archives[2]=G.localstate(G.new(6872,1,2,2));v.realm.founded=2
    v.stock.clock=40;v.stock.coin=500
    v.totals.chart=3
    assert(E.place(v,"station",W.key(1,0),true))
    a:start(v,1,nil,20)
    page("projects",2);tap("objective:3");tap("guild:chart");assert(a.topic==19)
    tap("back");assert(a.topic.n==2 and a.topic.i==3)
    page("projects",4);tap("objective:5");tap("roads");tap("projects");tap("objective:1")
    tap("back");tap("back");tap("back")
    assert(a.page=="objective" and a.topic.n==4 and a.topic.i==5)
    tap("roads");tap("land:2");tap("wagon")
    assert(a.tab==2 and a.cargo=="clock" and a.freightQty==10)
    tap("load:10");tap("load:1");tap("dispatch")
    assert(v.chapterwork.sent.clock==1)
    tap("tab:1");tap("wagon");assert(a.freightQty==9)
    tap("load:9");tap("dispatch");assert(v.chapterwork.sent.clock==10)
    tap("back");assert(a.topic.n==4 and a.topic.i==5)
    page("council");tap("roads");tap("land:2");tap("wagon")
    assert(a.tab==1 and a.cargo=="firewood" and a.freightQty==20)
    tap("trade_load");assert(a.freightQty==80)
    tap("adjust_load:-1");assert(a.freightQty==79)
    tap("adjust_load:1");assert(a.freightQty==80)
    tap("cargo:coin");tap("load:875");tap("adjust_load:1");assert(a.freightQty==875)
    tap("cargo:log");assert(a.freightQty==175)
    tap("load:1");tap("adjust_load:-1");assert(a.freightQty==1)
end
-- A stalled production goal drafts a seasonal sale. Preserve the grant
-- and any stricter reserve, and honour existing instructions on return.
do
    local v=G.new(7346,1,2,11)
    v.chapterwork.stage=5;v.stock.bread=860
    assert(E.place(v,"bakery",W.key(1,0),true))
    assert(E.place(v,"trade",W.key(2,0),true))
    a:start(v,1,nil,20)
    page("projects",6);tap("objective:3");tap("surplus:bread")
    assert(a.page=="instructions" and a.rule.mode==3 and a.rule.line==450 and not v.rules)
    tap("back");assert(a.page=="objective" and not v.rules)
    v.limits.bread=50;draw();tap("stock:bread");tap("cap:auto");tap("back")
    assert(G.orders.set(v,"bread",{keep=525,mode=1,line=0,volume=2,requests=true}))
    draw();tap("surplus:bread")
    assert(a.rule.line==525 and a.rule.keep==525 and a.rule.requests)
    tap("threshold:100");tap("save_order")
    assert(a.page=="objective" and v.rules.bread.line==625 and not G.projects.sale(v,6,"bread"))
    tap("instructions:bread");assert(a.rule.line==625)
    tap("back");tap("guild:bread");assert(a.topic==G.workorders.max)
    v.purse=40;v.offers={}
    G.orders.season(v,S)
    page("trade",3);tap("receipts")
    assert(a.tab==1 and #v.trades.list==1 and #v.trades.missed==1)
    tap("tab:2");tap("instructions:bread");assert(a.rule.keep==525)
    tap("back");assert(a.page=="receipts" and a.tab==2)
    tap("tab:1");tap("instructions:bread");tap("back");tap("back")
    v.purse=0
    G.orders.season(v,S)
    tap("receipts");assert(a.tab==2 and #v.trades.list==0)
    tap("instructions:bread");tap("clear_order");tap("save_order")
    assert(not v.rules and #G.orders.receipt(v).missed==1)
    v.day=v.day+24
    assert(not G.orders.receipt(v))
    G.orders.season(v,S)
    assert(not v.trades)
end
-- The partner goal measures the receiving town. Review a different town's
-- wagon without spending anything, then follow the delivery back home.
do
    local v=G.new(7346)
    a:start(v,1,nil,20)
    page("projects",3);tap("objective:5");tap("partners")
    assert(a.topic.goal==2 and #a.topic.list==0)
    tap("partner_map:1");tap("back");assert(a.page=="objective" and a.topic.i==5)
    v.archives[2]=G.localstate(G.new(6872,1,2,2));v.realm.founded=2
    v.archives[2].stock.cloth=90
    tap("partners");tap("partner:2")
    assert(v.province==2 and a.placeId==1 and a.page=="wagon" and a.speed==0)
    assert(a.cargo=="cloth" and a.freightQty==8 and #v.realm.freight==0 and v.stock.cloth==90)
    tap("dispatch");assert(v.stock.cloth==82 and a.tab==2 and a.page=="roads" and a.flash==0)
    tap("logland:1");tap("visit")
    assert(v.province==1 and a.speed==0 and not a.page)
    page("council");tap("roads");tap("partners")
    assert(a.topic.count==0 and a.topic.list[1].due)
    tap("partner_map:1");tap("back");assert(a.page=="council")
    require("tests.play").run(v,v.realm.freight[1].due)
    page("projects",3);tap("objective:5");tap("partners")
    assert(a.topic.count==1 and a.topic.list[1].loads==1 and not a.topic.list[1].due)
end
-- A fallen town can look for help, never run its empty workshops or
-- escape to the village through a chapter or a relay shortcut.
do
    local v=G.new(7346,4,3)
    local lost=G.new(107,1,3,2)
    local donor=G.new(363,1,3,3)
    for i=1,24 do C.add_person(donor,22) end
    local fare=G.realm.fare(donor,2,2)
    for key,n in pairs(fare) do donor.stock[key]=n end
    donor.stock.grain=0
    donor.rules={firewood={keep=30}} -- confirmed grants can spend reserved stock
    local money=donor.stock.coin
    v.realm.founded=3
    v.realm.returned={name="Alder Falls"}
    v.archives[2]=G.localstate(lost)
    v.archives[3]=G.localstate(donor)
    assert(G.realm.visit(v,2))
    v.people={};v.over="No adults remain to tend the hearths."
    a:start(v,1,nil,20);draw()
    local function safe()
        assert(a.page=="roads")
        for _,hit in ipairs(a.ui.hits) do
            local key=hit.key
            assert(key~="projects" and key~="party" and key~="partners" and key~="tab:4" and key~="resume_relay")
        end
    end
    tap("roads");safe();assert(a.placeId==3 and a.relief[3].ready and a.relief[3].pack==2)
    tap("land:2");safe();tap("land:13");safe();tap("tab:2");safe();tap("tab:3");safe()
    tap("back");assert(a.page=="over")
    tap("roads");tap("plan_relief")
    assert(a.page=="party" and a.placeId==2 and v.province==3 and a.pack==2 and a.speed==0)
    tap("depart");tap("back");assert(v.stock.coin==money)
    tap("depart");tap("confirm")
    assert(not a.page and v.province==2 and not v.over and #v.people==10 and v.archives[3].stock.coin==0)
    v.archives[1].over="Lost";v.archives[3].over="Lost";v.over="Lost"
    a:start(v,1,nil,20);draw()
    tap("retry");assert(a.confirm.note:find("all 3 towns") and a.confirm.note:find(G.name(7346)))
    tap("back");assert(a.page=="over" and a.s.realm.founded==3)
    tap("retry");tap("confirm")
    assert(a.s.province==1 and a.s.seed==7346 and a.s.mode==3 and a.s.region==4 and a.s.realm.founded==1)
end
-- Cover the trip state machine, including leaving the page at a host.
local before=s
s=G.new(7346)
s.chapterwork.stage=6;s.chapterwork.dates={}
s.chapter=#S.chapters+1;s.chartered=true
s.realm.founded=13
for id=2,13 do
    s.archives[id]={name=G.realm.lands[id].name,chapterwork={stage=6,years=124,loads=0},people={},winters=124}
end
for k in pairs(s.stock) do s.stock[k]=100000 end
a:start(s,1,nil,20)
a.placeId=1
for _,size in ipairs({{2400,1080},{1280,720},{1024,768},{2160,1080}}) do
    ww,hh=unpack(size)
    a:clear();draw();tap("high");assert(a.tab==4)
    tap("seat:13")
    for i=1,4 do tap("journey:"..i);tap("relay_help");tap("back");tap("back") end
    tap("journey:1");tap("launch");tap("confirm")
    tap("stop:2")
    for _,i in ipairs({2,3,4,1}) do tap("pace:"..i);assert(a.pace==i) end
    tap("advance_relay")
    tap("back");tap("back");assert(not a.page)
    tap("resume_relay");assert(a.page=="relay")
    tap("back");tap("tab:1");tap("land:1")
    tap("resume_relay");tap("back")
    assert(a.page=="roads" and a.tab==1 and a.placeId==1)
    tap("resume_relay")
    tap("gift:2");tap("advance_relay");tap("gift:1");tap("advance_relay")
    assert(a.page=="relay_result");tap("high")
    assert(a.page=="roads" and a.tab==4 and a.placeId==s.province and #a.stack==0)
    tap("journey:3");tap("launch");tap("confirm");tap("rest_relay");tap("retire_relay");tap("confirm")
    assert(not s.realm.journey and a.tab==4)
    s.realm.returned={days=113,people=1556,age=1724}
    draw();tap("homecoming");tap("leave_relay");assert(not a.page)
    s.realm.returned=nil
end
-- Reach a remote site from the two different maps, without changing
-- the selected province in the travelling council.
for _,size in ipairs({{2400,1080},{1024,768},{1648,720},{1365,768}}) do
    ww,hh=unpack(size)
    local v=G.new(7346)
    a:start(v,1,nil,20)
    page("map")
    tap("tab:4")
    for i,id in ipairs(W.land.types) do
        tap("hamlet_type:"..i)
        local k=a.outsite
        assert(v.map.tiles[k].site==id)
        tap("hamlet:"..k);tap("pick_patron:2")
        assert(a.tab==2 and a.focus==k)
        tap("pick_patron:1");tap("back")
    end
    v.tech.freight=true;v.tech.roads=true;v.tech.earth=true
    for k,n in pairs(D.building.hamlet.cost) do v.stock[k]=n+10 end
    page("build")
    tap("group:6");tap("plan:hamlet");tap("prepare")
    assert(a.page=="map" and a.tab==4)
    tap("hamlet_type:1")
    local k=a.outsite
    tap("hamlet:"..k);tap("stake:"..k)
    local site=a.sel
    tap("place")
    local b=v.map.claimed[k]
    assert(b and b.k==site and a.page=="hamlet" and a.focus==k)
    tap("local_road")
    assert(a.page=="survey_map")
    tap("survey_lay");tap("finish")
    b.done=true
    W.index(v);E.assign(v)
    a:inspect(site);draw()
    tap("hamlet:"..k);tap("pick_patron:2");tap("patron:2");tap("confirm")
    assert(b.patron==2 and a.page=="hamlet" and a.focus==k)
    tap("settlers:"..k);tap("back")
    assert(a.tab==2 and a.focus==k)
    tap("pick_patron:1");tap("patron:1");tap("confirm")
    assert(b.patron==1)
    tap("supply:brick");tap("back")
    tap("patron:0");tap("confirm");assert(not b.patron)
    local _,_,h1=E.place(v,"rowhouse",G.hamlets.spot(v,b,"rowhouse"),true)
    C.house(v)
    assert(h1)
    tap("settlers:"..k)
    tap("move_family")
    tap("members:"..h1.k);tap("back");tap("back")
    tap("hamlet_map");tap("hamlet:"..k)
    tap("local_make:1");assert(a.tool=="claypit" and a.sel==k)
    -- Complete the earlier survey and follow an in-flight order using
    -- only the inspector. Street view must not hide the selected wagon.
    for _,o in ipairs(v.orders) do
        if o.pave then W.change(v,o.k,0);W.set_road(v,o.k,true) end
    end
    v.orders={};W.index(v);E.assign(v)
    assert(v.map.roadsHome[site])
    b.journey=.35;b.patron=1
    a:start(v,1,nil,20);a.cutaway=true;a:inspect(site);draw()
    tap("cart_view:"..k)
    assert(a.tracking==site and not a.cutaway and not a.sel)
    tap("hamlet:"..k);tap("cart_view");tap("unwatch")
    assert(not a.tracking and not a.camera.goal)
end
-- Same horizontal swipe in both directions. Crossing four diamond corners
-- must connect the endpoints on foot. A second finger cancels the preview.
do
    local v=G.new(7355)
    local left,right=W.key(-10,1),W.key(-6,-3)
    local function point(k,pressed,released,offset)
        local x,y=F.view(a,W.xy(k))
        x=x+(offset or 0)
        on_input(self,"touches",{touch={{x=x*a.ui.sx,y=720-y*a.ui.sy,id=1,pressed=pressed,released=released}}})
    end
    local function slow(k)
        -- Move off the marked tile while still inside tap tolerance.
        for step=0,16,2 do point(k,step==0,false,72*a.camera.z-5+step) end
        local t=a.touch.stroke or a.touch.harvest
        assert(t.cells[k]==-1 and t.count==1)
        pinch(1);pinch(1,true);draw()
    end
    local function count()
        local n=0
        for x=-10,-6 do for y=-3,1 do if v.roads[W.key(x,y)] then n=n+1 end end end
        return n
    end
    for _,size in ipairs({{2400,1080},{1024,768},{1280,720}}) do
        ww,hh=unpack(size)
        a:start(v,1,{x=-7*72,y=-9*36,z=1.25,dx=0,dy=0},20);draw();tap("road")
        point(left,true);point(right);draw()
        assert(a.touch.stroke.count==9 and count()==0)
        pinch(1);pinch(1,true);draw()
        assert(count()==0 and not a.touch and not a.strokes)
        point(left,true);point(right,false,true);draw()
        local _,cost=W.path(v,left,right)
        assert(count()==9 and math.abs(cost-8*W.road_cost(v))<1e-6)
        point(right,true);point(left,false,true);draw()
        assert(count()==0)
        tap("brush_undo");assert(count()==9)
        tap("brush_undo");assert(count()==0 and not next(v.tracks))
        point(left,true);point(left,false,true);draw()
        assert(count()==1);slow(left);tap("brush_undo");assert(count()==0)
        tap("finish")
        local first,last=W.key(-11,-8),W.key(-6,-8)
        a:start(v,1,{x=-.5*72,y=-16.5*36,z=1.25,dx=0,dy=0},20);draw();tap("mark")
        point(first,true);point(last);draw()
        assert(a.touch.harvest.count==6 and #v.orders==0)
        pinch(1);pinch(1,true);draw();assert(#v.orders==0)
        point(first,true);point(last,false,true);draw();assert(#v.orders==6)
        slow(first)
        point(last,true);point(first);draw()
        assert(a.touch.harvest.count==6 and #v.orders==6)
        pinch(1);pinch(1,true);draw();assert(#v.orders==6)
        point(last,true);point(first,false,true);draw();assert(#v.orders==0)
        tap("finish")
    end
end
-- A tall tree's axe can be above an entirely different diamond.
do
    local v=G.new(873281,1)
    local k=W.key(-4,0)
    assert(E.mark(v,k,true));E.assign(v)
    a:start(v,1,{x=-288,y=-144,z=1.11,dx=0,dy=0},20);draw();tap("mark")
    local sign
    for _,r in ipairs(a.signs) do if r[5]==k then sign=r end end
    assert(sign and sign[4]=="axe")
    local x,y=sign[1],sign[2]
    assert(F.tile(a,x,y)~=k and F.pick(a,x,y,true)==k)
    local function swipe(dx,press,release)
        local point={x=(x+dx)*a.ui.sx,y=720-y*a.ui.sy,id=1,pressed=press,released=release}
        on_input(self,"touches",{touch={point}})
    end
    swipe(0,true);swipe(90);draw()
    assert(a.touch.harvest.cells[k]==-1 and #v.orders==1)
    swipe(90,false,true);draw()
    assert(#v.orders==0);tap("finish")
    local under=W.key(-4,-1)
    for _,z in ipairs({1.11,.8,.7,1.3}) do
        assert(E.mark(v,k,true) and E.mark(v,under,true));E.assign(v)
        a:start(v,1,{x=-288,y=-144,z=z,dx=0,dy=0},20);draw();tap("mark")
        for _,r in ipairs(a.signs) do if r[5]==k then x,y=r[1],r[2] end end
        assert(F.tile(a,x,y)==under and F.pick(a,x,y,true)==k)
        swipe(0,true);swipe(15);draw()
        local h=a.touch.harvest
        assert(h.count==1 and h.cells[k]==-1 and not h.cells[under])
        swipe(15,false,true);draw()
        assert(not v.map.queue[k] and v.map.queue[under])
        assert(E.mark(v,under,false))
    end
end
-- Loam, far bank. One swipe through the visible crowns spans four
-- trees. Most of the ground beneath this gesture is river or grass.
do
    local v=G.new(607844,3,2)
    assert(E.place(v,"bridge",W.span(v,W.key(0,1),true).center,true))
    local function swipe(t)
        local x,y=(267+213*t)/.8,(374-12*t)/.8
        local p={x=x*a.ui.sx,y=720-y*a.ui.sy,id=1,pressed=t==0,released=t==1}
        on_input(self,"touches",{touch={p}})
    end
    ww,hh=2400,1080
    a:start(v,1,{x=613,y=180,z=1.11,dx=0,dy=0},20);draw();tap("mark")
    swipe(0);swipe(.85);pinch(1);pinch(1,true);draw()
    assert(#v.orders==0)
    for i=0,24 do swipe(i/24) end
    draw();tap("finish")
    assert(#v.orders==4)
    for _,k in ipairs({W.key(6,3),W.key(7,3),W.key(7,2),W.key(7,1)}) do
        assert(v.map.queue[k])
    end
    local k=W.key(6,3)
    local worker
    for _,p in ipairs(v.people) do if p.job==-k then worker=p end end
    a:inspect(k);draw();tap("watch:"..worker.id)
    assert(a.follow==worker.id)
    tap("look:"..k);assert(a.sel==k)
    tap("mark_one");assert(#v.orders==3 and not v.map.queue[k])
end
-- Revisiting a route while crews are clearing its last tree should
-- lead to that order on both the map and the ground.
do
    local v=G.new(873281,1)
    local k=W.key(-4,0)
    assert(G.paths.lay(v,assert(G.paths.plan(v,W.center,k))))
    E.assign(v)
    for _,chart in ipairs({true,false}) do
        a:start(v,1,nil,20);a:inspect(k);a:action("survey_to");draw()
        if chart then tap("survey_map") end
        local ok,why,waiting=G.paths.ready(v,a.survey)
        assert(not ok and why:find("unfinished") and waiting==k)
        tap("look:"..k)
        assert(a.sel==k and not a.tool and not a.page and v.map.queue[k].pave)
    end
end
-- Inspect a prior year's missed targets and keep the selected season
-- through the food, heating, morale, arrivals and housing pages.
for _,size in ipairs({{2400,1080},{1024,768},{1280,720}}) do
    ww,hh=unpack(size)
    local v=G.new(7346)
    for i=1,139 do v.day=i;G.realm.day(v) end
    a:start(v,1,nil,1);draw()
    tap("calendar");tap("prosperity");tap("tab:2");tap("tally:3")
    for _,key in ipairs({"policy","outlook:1","outlook:2","mood","browse:cabin"}) do
        tap(key);tap("back")
        assert(a.page=="prosperity" and a.tab==2 and a.focus==3)
    end
    tap("tally:3");assert(not a.focus)
    tap("back");assert(a.page=="calendar")
    assert(E.place(v,"cabin",W.key(2,1),true))
    C.house(v);E.assign(v)
    page("projects",4);tap("objective:1")
    tap("tab:2");tap("tally:4")
    tap("housing");assert(a.page=="work" and a.tab==3)
    tap("back");assert(a.page=="objective" and a.focus==4 and a.topic.n==4)
    tap("tab:1");assert(not a.focus)
    tap("back");assert(a.page=="projects" and a.tab==4)
end
-- Look up a missing grant payment and resume at the same chapter.
for _,size in ipairs({{2400,1080},{1024,768},{1365,768}}) do
    ww,hh=unpack(size)
    local v=G.new(7346)
    assert(E.place(v,"trade",W.key(3,2),true))
    for i=1,4 do
        v.day=i*D.season_length;v.tick_count=v.day*D.ticks
        G.life.close_season(v)
    end
    v.chartered=true;v.relics=3;v.chapterwork.years=2
    for id,n in pairs(G.projects.stories[1][1].goods) do v.stock[id]=n end
    v.stock.coin=84
    a:start(v,1,nil,20)
    page("projects");tap("accounts:coin")
    assert(a.page=="accounts" and a.focus==0 and a.book.offset==0)
    tap("trade");tap("back");tap("back");assert(a.page=="projects" and a.tab==1)
    tap("knowledge");tap("back")
    v.stock.bread=51;draw()
    tap("supply:bread");assert(a.page=="supply" and a.item=="bread")
    tap("back");v.stock.bread=52;v.stock.coin=85;draw()
    tap("ratify");assert(a.confirm.positive);tap("confirm")
    assert(v.chapterwork.stage==1 and a.tab==2 and v.stock.coin==0)
end
-- Survey from the path objective as well as from the freehand brush.
for _,size in ipairs({{2400,1080},{1024,768},{1365,768}}) do
    ww,hh=unpack(size)
    local v=G.new(7346,1,2,7)
    v.chapterwork.stage=3
    a:start(v,1,nil,20)
    page("projects",4);tap("objective:5");tap("pathbook")
    assert(a.topic.goal==166 and a.topic.need==156)
    tap("survey_route:1");assert(a.page=="survey_map" and a.survey.add>0)
    local p=a.survey
    tap("back");assert(a.page=="pathbook" and #v.orders==0)
    tap("survey_route:1");tap("survey_zoom")
    assert(a.tool=="survey" and not a.page and a.survey.to==p.to)
    tap("survey_lay");tap("pathbook")
    assert(a.topic.laid+a.topic.queued==10+p.add)
    tap("tab:2");tap("back");tap("survey_undo");tap("confirm")
    local k=W.key(1,0)
    v.tracks[k]=W.path_marks/2
    tap("pathbook");tap("survey_route");assert(not a.survey and a.origin==W.center)
    tap("back");tap("tab:2");tap("look:"..k);assert(not a.page and a.sel==k)
    tap("toggle_track");assert(v.tracks[k]==-1)
    -- Once paths are the first outstanding condition, open the book
    -- directly from the chapter. Keep the other chapters separate.
    v.chapterwork.years=130;v.chapterwork.sent.canvas=200
    for i=1,5 do
        assert(E.place(v,i==1 and D.monuments[7] or "market",W.key(-i,-7),true))
    end
    page("projects",4);tap("pathbook")
    assert(a.topic.need==156)
    tap("back")
    W.set_road(v,k,true,1);W.index(v)
    tap("pathbook");tap("tab:2")
    assert(#a.topic.formed==1 and #a.topic.tracks==0)
    tap("survey_route:1");assert(a.page=="survey_map" and a.survey.add>0)
    tap("back");assert(a.page=="pathbook" and a.tab==2)
    tap("back");assert(a.page=="projects" and a.tab==4)
    tap("tab:5")
    for _,hit in ipairs(a.ui.hits) do assert(hit.key~="pathbook") end
end
-- Tap the same lane as it develops, then lift it and allow it again.
do
    local v=G.new()
    local k=W.key(1,0)
    v.tracks[k]=W.path_marks/2
    a:start(v,1,nil,20);draw()
    a:inspect(k);draw();tap("toggle_track");assert(v.tracks[k]==-1)
    tap("toggle_track");assert(not v.tracks[k])
    v.tracks[k]=W.path_marks
    W.paths_at_dawn(v);draw();assert(v.roads[k])
    a:clear();draw();tap("road");tap("pathbook");tap("tab:3")
    assert(a.topic.formed[1].k==k)
    tap("look:"..k);assert(a.sel==k)
    tap("lift_path");assert(not v.roads[k] and v.tracks[k]==-1)
    tap("build_here");assert(a.anchor==k)
end
-- Pick individual tiles at both scales. The chart must keep the two
-- banks in the same orientation as the valley map and respect railings.
for _,size in ipairs({{2400,1080},{1024,768},{1280,720}}) do
    ww,hh=unpack(size)
    local v=G.new(32935,3,2,5)
    assert(E.place(v,"bridge",W.key(6,0),true))
    local deck,side=W.key(7,0),W.key(7,1)
    assert(W.railing(v.map,deck,side) and E.road(v,side,true))
    local worn,clear,formed=W.key(1,0),W.key(2,0),W.key(0,2)
    v.tracks[worn]=W.path_marks+6;v.tracks[clear]=-1
    W.set_road(v,formed,true,0);W.index(v)
    a:start(v,1,nil,20);draw();tap("road");tap("pathbook");tap("tab:4")
    local p=a.topic.network
    assert(#p.groups[1]+#p.groups[2]==a.topic.laid)
    assert(p.cells[formed]==1 and p.cells[side]==2 and p.cells[worn]==3 and p.cells[clear]==4)
    local step=384/p.width
    local function pixel(x,y)
        local pos=(y*384+x)*4+1
        return mapdata:sub(pos,pos+2)
    end
    local px=(7-p.left+.5)*step
    local py=384-(1-p.top)*step
    assert(pixel(px,py)~=pixel(px,py+step/2) and pixel(px,py-1)~=pixel(px,py-step/2))
    local function pick(k)
        local x,y=W.xy(k)
        a:action("path_pick",nil,p.mx+(x-p.left+.5)*p.step,p.my+(y-p.top+.5)*p.step)
        draw();assert(p.selected==k)
    end
    pick(side);tap("path_group:3");assert(p.selected==worn)
    tap("path_zoom");assert(p.width==12)
    pick(clear);tap("look:"..clear);assert(a.sel==clear)
    tap("path_map");assert(a.tab==4 and a.topic.network.selected==clear)
    tap("back");tap("toggle_track");assert(not v.tracks[clear])
end
-- A shortage can pause payment without losing the chosen crossing.
do
    local v=G.new(7346,4)
    local span=assert(W.span(v,W.key(5,-2)))
    v.stock.plank=0
    local logs=v.stock.log
    a:start(v,1,nil,20);draw()
    a:inspect(span.tiles[1]);draw();tap("build_here")
    tap("materials");tap("supply:plank");tap("back");tap("back")
    assert(a.anchor==span.tiles[1] and a.plan=="bridge")
    tap("prepare");tap("materials");tap("pin_site")
    assert(v.blueprint.k==span.center and v.blueprint.id=="bridge")
    assert(not E.place(v,"bridge",span.tiles[1]) and v.stock.log==logs)
    tap("supply:plank");tap("browse:sawyer");assert(not a.anchor)
    tap("prepare");assert(not a.sel)
    a.sel=W.key(4,0);draw();tap("place")
    for i=1,D.ticks*13 do
        if v.event then G.story.choose(v,0) end
        assert(G.step(v))
    end
    v=G.restore(G.pack(v))
    assert(v.stock.plank>=5 and v.blueprint.k==span.center)
    local n=v.stock.plank
    a:start(v,1,nil,20);draw()
    tap("build");tap("blueprint");tap("visit_site")
    assert(a.sel==span.center and a.tool=="bridge")
    tap("place")
    assert(not v.blueprint and v.stock.plank==n-5 and v.map.build[span.center])
    assert(not E.place(v,"bridge",span.tiles[1]) and v.stock.plank==n-5)
    v.stock.log=0
    for i,k in ipairs({W.key(1,0),W.key(2,0)}) do
        a:inspect(k);draw();tap("build_here");tap("prepare")
        tap("materials");tap("pin_site")
        if i==2 then assert(v.blueprint.k~=k);tap("confirm") end
        assert(v.blueprint.k==k and v.blueprint.id=="cabin")
    end
    tap("drop_site");assert(not v.blueprint)
    tap("materials");tap("locate:log");assert(v.map.tiles[a.sel].kind=="tree")
    assert(not select(3,E.available(v,"camp")))
end
-- A pin may pause once, even when a fast frame would spend its logs.
-- It does not reserve stock, interrupt a stroke, or place the order.
do
    local P=require("tests.play")
    local v=G.new(7417,1,2)
    for _,id in ipairs({"cabin","fish","cutter","sawyer"}) do assert(P.place(v,id)) end
    local k=W.span(v,W.center,true).center
    v.blueprint={k=k,id="bridge"}
    a:start(v,1,nil,31);draw()
    tap("build");tap("blueprint")
    tap("pause_site");assert(v.blueprint.pause)
    tap("pause_site");assert(not v.blueprint.pause)
    tap("pause_site")
    v=G.restore(G.pack(v))
    assert(v.blueprint.pause and C.reserve(v,"log")==0)
    a:start(v,1,nil,32);a:timeAction("three")
    for i=1,100 do
        if a.page then break end
        a:update(.125)
    end
    draw()
    assert(a.page=="materials" and a.topic==v.blueprint and not v.blueprint.pause)
    assert(a.speed==0 and a.before==8 and a.part<1 and E.available(v,"bridge") and not v.map.build[k])
    tap("visit_site");assert(a.tool=="bridge" and a.sel==k)
    local queued=#v.map.news
    assert(queued>0 and not a.bulletin)
    local now=v.tick_count
    a:update(.125);assert(now==v.tick_count and #v.map.news==queued)
    tap("place");assert(not v.blueprint and v.map.build[k])
    a:timeAction("pause");assert(a.speed==8)

    -- An occupied site cannot be built. A ready one leaves touch intact.
    v.stock.log=40
    v.blueprint={k=W.center,id="cabin",pause=true}
    a:update(.01);assert(a.speed==8 and v.blueprint.pause)
    v.blueprint.k=assert(P.site(v,"cabin"))
    local touch={dragged=true}
    a.tool="road";a.touch=touch
    a:update(.125)
    assert(a.speed==0 and a.touch==touch and not a.page and a.tool=="road" and not v.blueprint.pause)
    a.touch=nil;a:clear()
    a:timeAction("pause");a:update(.125)
    assert(a.speed==8 and not a.page)
end
-- Clamping the camera at either end of the valley must leave room for
-- the flags above the construction bar, even after selecting an outer tile.
do
    local Bridge=require("view.bridge")
    local u=a.ui
    for _,size in ipairs({{2400,1080},{1024,768},{1280,720}}) do
        ww,hh=unpack(size);draw()
        for seed=1,15 do
            local probe={s=G.new(seed*7346,4),ui=u,settings={still=true}}
            for _,row in ipairs({-63,63,-62,62,-61,61,-60,60}) do
                local span=W.span(probe.s,W.key(1,row),true)
                for _,k in ipairs({span.tiles[1],span.tiles[#span.tiles]}) do
                    local x,y=W.xy(k)
                    for _,z in ipairs({.56,1,1.68,2.38}) do
                        for _,px in ipairs({-.3,0,.3}) do for _,py in ipairs({-.23,0,.23}) do
                            local c={x=(x-y)*72+px*u.w/z,y=(x+y)*36+py*u.h/z,z=z,dx=10,dy=10}
                            probe.camera=c
                            F.clamp(c);Bridge.frame(probe,k);F.clamp(c)
                            assert(c.dx==0 and c.dy==0 and not c.goal)
                            for _,q in ipairs({span.near,span.far}) do
                                local xx,yy=F.view(probe,W.xy(q))
                                assert(xx>u.pad+80 and xx<u.w-u.pad-40 and yy>u.top+95 and yy<u.h-u.bottom-120)
                            end
                        end end
                    end
                end
            end
        end
    end
end
-- Tap the opposite edges of a wide channel. The preview and the construction
-- site must cover exactly the same four tiles, including in winter.
do
    local v=G.new(7346,4)
    local span=assert(W.span(v,W.key(5,-2)))
    assert(#span.tiles==4)
    v.stock.plank=5
    local u=a.ui
    local box=u.box
    local decks={}
    function u:box(id,x,y,...)
        if self.underlay and (id=="bridge" or id=="bridge_snow") then decks[#decks+1]={x,y} end
        return box(self,id,x,y,...)
    end
    local function touch(k)
        local x,y=F.view(a,W.xy(k))
        assert(F.tile(a,x,y)==k)
        local t={x=x*u.sx,y=720-y*u.sy,id=1,pressed=true}
        on_input(self,"touches",{touch={t}})
        t.pressed=nil;t.released=true
        on_input(self,"touches",{touch={t}})
    end
    for _,size in ipairs({{2400,1080},{1024,768},{1280,720}}) do
        ww,hh=unpack(size)
        a:start(v,1,nil,20);draw()
        a:inspect(span.tiles[1]);draw();tap("build_here");assert(a.plan=="bridge")
        tap("prepare")
        for _,i in ipairs({1,4}) do
            local k=span.tiles[i]
            local x,y=W.xy(k)
            a.camera={x=(x-y)*72,y=(x+y)*36,z=2.38,dx=0,dy=0}
            v.snowpack=i==1 and 1 or 0
            draw();touch(k)
            for _=1,10 do a:update(.1) end
            decks={};draw()
            assert(#decks==4 and a.sel==k)
            for j,p in ipairs(decks) do
                local sx,sy=F.view(a,W.xy(span.tiles[j]))
                local dim=require("view.sprites")[i==1 and "bridge_snow" or "bridge"]
                assert(math.abs(p[1]-sx-dim[3]*a.camera.z)+math.abs(p[2]-sy-dim[4]*a.camera.z)<.01)
            end
            for _,key in ipairs({span.near,span.far}) do
                local xx,yy=F.view(a,W.xy(key))
                assert(xx>u.pad+80 and xx<u.w-u.pad-40 and yy>u.top+95 and yy<u.h-u.bottom-120)
            end
        end
    end
    u.box=nil
    tap("place")
    local b=assert(v.map.build[span.center])
    local function sections()
        local result={}
        for _,hit in ipairs(a.hulls) do if hit.k==b.k then result[#result+1]=hit.mask end end
        assert(#result==#span.tiles)
        return unpack(result)
    end
    local mask=require("view.shapes")
    local first,second=sections()
    assert(first==mask.bridgeworks and second==mask.trestle)
    b.remaining=b.work*.49;v.snowpack=1;draw()
    local i,j,k,l=sections()
    assert(i==mask.bridge_snow and j==i and k==mask.bridgeworks_snow and l==mask.trestle_snow)
    b.done=true;b.remaining=0;W.index(v);draw()
    touch(span.tiles[4]);draw();assert(a.sel==span.center)
    tap("look:"..span.far);assert(a.sel==span.far)
    tap("build_here");assert(a.plan=="cabin");tap("back")
    a:inspect(span.center);draw();tap("survey_to")
    assert(a.tool=="survey" and a.survey.to==span.far and a.survey.from==W.center)
    assert(a.survey.crossing==span.center)
    for _,key in ipairs(span.tiles) do assert(a.survey.marks[key]=="reuse") end
end
-- A connection worn in entirely by walkers is inspectable without a
-- redundant construction action. Lifting a tile must refresh that report.
do
    local v=G.new(607844,3,2)
    local span=W.span(v,S.charter.first_span(v))
    assert(E.place(v,"bridge",span.center,true))
    a:start(v,1,nil,20);draw();a:inspect(span.center);draw()
    local p=a.bridgePath.plan
    assert(p.add==4 and p.new==4)
    for k,mark in pairs(p.marks) do if mark=="new" then v.tracks[k]=W.path_marks end end
    assert(W.paths_at_dawn(v));draw()
    assert(a.bridgePath.plan.add==0)
    tap("survey_to")
    local walked,paths,deck,yards=G.paths.existing(v,a.survey)
    assert(walked==4 and paths==4 and deck==2 and yards==1)
    tap("survey_map");tap("finish")
    assert(not a.tool and not a.page)
    a:inspect(span.center);draw()
    local k=span.near
    assert(E.road(v,k,false));draw();tap("look:"..k);tap("toggle_track")
    a:inspect(span.center);draw();assert(a.bridgePath.plan.add==1)
end
-- A protected landing offers a way to allow paths again. A protected
-- meadow along the approach must be bypassed even after confirmation.
do
    local v=G.new(27033,2,2)
    local span=W.span(v,S.charter.first_span(v))
    local k=W.key(2,-2)
    assert(E.place(v,"bridge",span.center,true))
    assert(E.road(v,k,true) and E.road(v,k,false))
    assert(E.road(v,span.near,true) and E.road(v,span.near,false))
    a:start(v,1,nil,20);draw();a:inspect(span.center);draw()
    tap("look:"..span.near);tap("toggle_track")
    assert(not v.tracks[span.near] and v.tracks[k]==-1)
    a:inspect(span.center);draw();tap("survey_to")
    assert(a.survey.avoidClear and not a.survey.marks[k])
    tap("survey_lay")
    assert(not v.roads[k] and v.tracks[k]==-1)
    tap("finish");tap("road")
    a:paint(require("sim.brush").visit(v,nil,k));draw()
    assert(v.roads[k] and not v.tracks[k])
    tap("brush_undo");assert(v.tracks[k]==-1 and not v.roads[k])
end
-- A ruin can block either landing. Find the obstruction before surveying.
for _,layout in ipairs({{1,1,-28,"near"},{12,4,31,"far"}}) do
    local v=G.new(layout[1],layout[2])
    local span=W.span(v,W.key(0,layout[3]),true)
    local k=span[layout[4]]
    assert(v.map.tiles[k].kind=="ruin")
    assert(E.place(v,"bridge",span.center,true))
    a:start(v,1,nil,20)
    a:inspect(span.center);draw();tap("look:"..k)
    assert(a.sel==k and not a.page)
end
-- Follow a builder to the near landing, then trace a fast crossing
-- and inspect the delivery point. Decks must never hide the walker.
for _,size in ipairs({{2400,1080},{1024,768},{1280,720}}) do
    ww,hh=unpack(size)
    local v=G.new(7346,4)
    local span=assert(W.span(v,W.key(5,-2)))
    v.stock.plank=5
    local ok,_,b=E.place(v,"bridge",span.center)
    assert(ok)
    local p=v.people[1]
    a:start(v,1,nil,20)
    p.job=b.k;p.stepFrom=p.k;p.px,p.py=W.xy(p.k)
    assert(not W.walk(v,p,span.near))
    a:action("watch:1");draw()
    assert(a.destination.count==#p.path and a.destination.k==span.near)
    local current=require("view.occupations").current
    assert(current(v,p):find("Heading"))
    tap("look:"..b.k);assert(a.sel==b.k and not a.follow)
    for _=1,20 do if W.walk(v,p,span.near) then break end end
    assert(p.k==span.near)
    assert(current(v,p):find("Building"))
    b.done=true;b.remaining=0;W.index(v)
    p.job=nil;p.stepFrom=p.k;p.px,p.py=W.xy(p.k)
    p.drop=span.far;p.freight=true;p.load={log=3}
    W.walk(v,p,p.drop)
    a:action("watch:1")
    local u=a.ui
    local box=u.box
    local boards,walker
    function u:box(id,...)
        if self.underlay then
            if id=="bridge" or id=="bridge_snow" then boards=self.n end
            if id:find("^walker") then walker=walker or self.n end
        end
        return box(self,id,...)
    end
    for i=0,12 do
        boards=nil;walker=nil
        a.part=i/13
        v.snowpack=i%2
        draw()
        assert(boards and walker and boards<walker)
        assert(a.destination and a.destination.count<=#span.tiles+1)
    end
    u.box=nil
    tap("look:"..span.far);assert(a.sel==span.far and not a.follow)
end
s=before;a:start(s,1,nil,20)
-- Extreme city scenes at a wide phone aspect. Keep an eye on retained nodes
-- as the camera crosses dense scenery, open terrain and modal interfaces.
ww,hh=2640,1080
a:clear()
a.camera.x=0;a.camera.y=0;a.camera.goal=nil
a.air=nil;s.weather=9;s.snowpack=1
local buildings={}
for _,t in ipairs(s.map.tiles) do
    if math.abs(t.x)<=24 and math.abs(t.y)<=24 and not t.wet then
        local b={type="cabin",k=t.k,done=true,staff=0,residents=2}
        buildings[#buildings+1]=b
    end
end
for i=1,350 do C.add_person(s,19) end
for _,id in ipairs({"roads","cabin","hunt","site"}) do
    s.buildings={};s.roads={}
    for _,b in ipairs(buildings) do
        if id=="roads" then s.roads[b.k]=true
        else
            b.type=id=="site" and "hunt" or id
            b.done=id~="site";b.work=5;b.remaining=2
            s.buildings[#s.buildings+1]=b
        end
    end
    W.index(s)
    a.tool="cabin"
    for _,lighting in ipairs({1,3}) do
        a.settings.light=lighting
        for _,scale in ipairs({.56,.64,.72,.81,.95,1.02,1.05,1.15,1.25,1.6,2.3}) do
            a.camera.z=scale;draw();assert(not a.ui.daylight)
        end
    end
    a:clear()
end
print(string.format("%d frames, %d live nodes at peak, %d pooled nodes",frames,hi,count))

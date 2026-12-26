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
local count,hi=0,0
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
    new_texture=function(_,w,h,_,pixels) assert(#pixels==w*h*4);return true end,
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
tap("guide");tap("topic:2");assert(a.tab==2);tap("back")
tap("new");tap("climate:3");tap("difficulty:2");tap("found")
assert(a.s.region==3)
tap("pause")
local s=a.s
local function pinch(factor,released)
    local touches={}
    for i=1,2 do
        touches[i]={id=i,x=640+(i*2-3)*factor*132,y=360,released=released}
    end
    on_input(self,"touches",{touch=touches})
end
pinch(1);pinch(1.5);pinch(2,true);assert(a.camera.z>1.6 and not a.pinch)
tap("map");tap("jump");assert(not a.page and math.abs(a.camera.x)<1)
tap("build");tap("plan:cabin");tap("prepare");a.sel=W.key(2,1);draw()
tap("place");assert(s.map.build[W.key(2,1)])
a:inspect(W.key(2,1));draw();tap("remove");tap("confirm")
assert(not s.map.build[W.key(2,1)])
tap("work");tap("tab:2");tap("person:1");tap("back");assert(a.tab==2 and a.page=="work")
tap("back");tap("council");tap("policy");tap("policy_heat:1");assert(s.policy.heat==1)
tap("back");tap("back");tap("stores");tap("stock:tools");tap("cap:more");assert(s.limits.tools);tap("cap:auto");assert(not s.limits.tools)
a:clear();a.speed=8
for i=1,100 do update(self,.125); if s.event then break end end
assert(s.event);tap("choice:0");assert(not s.event and not a.page);a.speed=0
for _,size in ipairs({{2400,1080},{1280,720},{1024,768},{2160,1080}}) do
    ww,hh=unpack(size)
    for _,id in ipairs({"guide","menu","settings","credits","charter","policy","work","stores","map","calendar","mood","food","warnings","journal","trails","trade","ledger","council","slots"}) do
        page(id)
    end
    for id,n in pairs({work=4,knowledge=#D.branches,trade=2,ledger=5,stores=2,map=2}) do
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
    for _,id in ipairs(D.stock_order) do a.item=id;page("stock") end
    for id in pairs(D.tech) do a.focus=id;page("discovery") end
    for i,kind in ipairs(W.land.types) do
        a.siteType=i;page("map",2)
        a:inspect(s.map.lodes[kind][1]);draw()
    end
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
print(string.format("%d frames, %d live nodes at peak, %d pooled nodes",frames,hi,count))

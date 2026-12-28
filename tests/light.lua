local G=require("sim.game")
local W,E=G.world,G.work
local M=require("view.light")
local Air=require("view.air")
local s=G.new(4373)
local rng=s.rng
local a={settings={light=1},s=s,camera={},speed=1,ambient=0}
local roofs,pictures={},0
local sprites=require("view.sprites")
for id,light in pairs(require("view.windows")) do
    assert(sprites[id] and sprites[light],id)
    roofs[light]=true;pictures=pictures+1
end
local count=0
for id in pairs(roofs) do count=count+1 end
assert(count>65 and pictures>138)
assert(M.sky(a).shade==0)
for _,speed in ipairs({1,3,8}) do
    a.camera.skytime=0
    a.speed=speed
    local prev=0
    for i=1,1560 do
        M.advance(a,.1)
        local l=M.sky(a)
        assert(math.abs(l.shade-prev)<.02)
        assert(l.g>.47 and l.b>.54 and l.r>.39)
        prev=l.shade
        if i==1090 then assert(l.shade==1) end
    end
    assert(prev==0)
end
a.speed=0;a.camera.skytime=109
M.advance(a,26);assert(a.camera.skytime==109)
a.speed=8;a.page="guide";M.advance(a,34);assert(a.camera.skytime==109)
a.page=nil;a.tool="mark";assert(M.sky(a).shade<.5)
a.tool=nil;a.settings.still=true
M.advance(a,1);assert(M.sky(a).shade==0 and a.camera.skytime==109)
a.settings.light=3;assert(M.sky(a).shade==1)
a.settings.light=2;assert(M.sky(a).shade==0)
Air.advance(a,.1);assert(not a.air)
a.settings.still=false
s.weather=7;Air.advance(a,.1);assert(a.air.rain==1 and a.air.gale==1)
s.weather=8;Air.advance(a,.1);assert(a.air.rain>0 and a.air.rain<1 and a.air.snow>0)
Air.advance(a,2);assert(a.air.snow==.62 and a.air.rain==0)
for _,b in ipairs(s.buildings) do
    if G.data.building[b.type].beds then
        assert(M.strength(s,b)==1)
        s.warm=0;assert(M.strength(s,b)==0)
        s.warm=1;b.residents=0;assert(M.strength(s,b)==0)
    end
end
local smith={type="smith",staff=0}
assert(M.strength(s,smith)==0)
smith.staff=1
local regular=M.strength(s,smith)
smith.lit=true;assert(M.strength(s,smith)>regular and regular>0)
smith.wait="Stock target met";assert(M.strength(s,smith)==0)
local k=W.key(2,0)
local _,_,lamp=E.place(s,"lamp",k,true)
local t=s.map.tiles[W.key(2,-1)]
for _=1,30 do W.tread(s,t.k-1,t.k) end
W.paths_at_dawn(s)
assert(s.roads[t.k])
assert(M.strength(s,lamp)==0 and M.onroad(s,t)==false)
lamp.until_day=24
s.day=23;assert(M.strength(s,lamp)==1 and M.onroad(s,t))
s.day=24;assert(M.strength(s,lamp)==0 and M.onroad(s,t)==false)
for _=1,45 do W.paths_at_dawn(s) end
assert(M.onroad(s,t)==nil)
assert(s.rng==rng)
-- Walk the same route as a tap on Visit. Each town should keep its own
-- lighting clock, including when a fixed lighting mode is selected abroad.
package.loaded["view.valley"]={origin=function() return {x=0,y=0,z=1} end}
local Routes=require("main.routes")
local visit={s=G.new(7346),camera={x=47,y=-21,z=1.3,skytime=109},settings={light=1}}
visit.s.archives[2]=G.localstate(G.new(6001,2,2,2))
visit.s.realm.founded=2
function visit:save() return true end
function visit:toast() end
function visit:start(_,_,camera) self.camera=camera end
local function travel(id)
    visit.placeId=id
    Routes.press(visit,"visit")
    assert(visit.s.province==id)
end
assert(M.sky(visit).shade==1)
travel(2)
assert(M.sky(visit).shade==0)
visit.camera.skytime=40
visit.settings.light=2
travel(1)
assert(M.sky(visit).shade==0 and visit.camera.x==47)
visit.settings.light=1
assert(visit.camera.skytime==109 and M.sky(visit).shade==1,"Lost lamplight on return")
visit.settings.light=3
travel(2)
assert(M.sky(visit).shade==1 and visit.camera.skytime==40)
visit.settings.light=1
assert(M.sky(visit).shade==0)
print(pictures.." lit views, "..count.." lamp sprites, 3 clock speeds, weather fades and energy checks passed")

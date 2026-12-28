-- Stub only the engine sources, drive listener positions on real terrain.
local G=require("sim.game")
local W=G.world
local M=require("main.acoustics")
local A=require("main.audio")
local Storage=require("main.storage")
local prefs={sounds=false,music=false,sounds_level=-99,ambience_level=12}
sys={get_save_file=function() return "preferences" end,
    load=function() return prefs end,save=function(_,t) prefs=t;return true end}
local old=Storage.settings()
assert(not old.ambience and not old.music and not old.sounds)
assert(old.ambience_level==4 and old.sounds_level==4)
prefs={}
local s=G.new(7346)
local a={time=0,part=0,s=s,camera={z=1.6},ui={w=1260,h=720},settings=Storage.settings(),speed=1}
local rng=s.rng
local function move(x,y,z)
    a.camera.x=(x-y)*72;a.camera.y=(x+y)*36;a.camera.z=z or 1.6
    local f=M.field(a)
    local n=0
    for _,v in pairs(f) do n=n+1;assert(v>0 and v<=1) end
    assert(n<=4)
    return f
end
s.day=24;s.temp=14;s.weather=2
assert(move(W.river(s,0),0).river>.29)
assert(not move(-17,0).river)
s.weather=7
assert(move(-1,0).wind and move(-1,0).rainfall)
s.weather=9;s.day=80;s.temp=-6;s.fuel=14;s.warm=1
local hot=move(-2,0)
assert(hot.hearth==.52 and hot.wind and not hot.grove and not hot.rainfall)
assert(move(-2,0,.7).hearth<hot.hearth)
s.warm=0;assert(not move(-2,0).hearth)
s.warm=1
for _,b in ipairs(s.buildings) do b.residents=0 end
assert(not move(-2,0).hearth)
local k=W.key(2,1)
local b={type="cabin",k=k,staff=2}
s.map.build[k]=b
assert(move(2,1).carpenter)
b.done=true;assert(not move(2,1).carpenter)
b.type="sawyer";assert(move(2,1).carpenter)
b.wait="Stock target met";assert(not move(2,1).carpenter)
b.wait=nil
a.page="stores";assert(not move(2,1).carpenter)
a.page=nil
local hamlet={journey=.5,k=W.key(-35,0)}
s.map.hamlets[1]=hamlet
local road={times={},cost=35}
for i=-35,0 do road[#road+1]=W.key(i,0);road.times[#road]=i+35 end
s.map.roadsHome[hamlet.k]=road
assert(move(-17,0).hooves and not move(-32,0).hooves)
a.speed=0;assert(not move(-17,0).hooves and not move(2,1).carpenter)
a.speed=8;assert(move(-17,0).hooves)
s.map.roadsHome[hamlet.k]=nil;assert(not move(-17,0).hooves)
for i=-64,64,4 do for j=-64,64,4 do move(i,j,.75) end end
local seen,after={},{}
for n=1,6000 do
    local id=M.select(a)
    assert(not after[id] or n-after[id]>3 and n-after[id]<13)
    seen[id]=(seen[id] or 0)+1
    after[id]=n
end
for _,id in ipairs(M.score) do assert(seen[id]>650) end
assert(seen.snow>seen.kiln and seen.vigil>seen.thaw)
local gains,playing,done,events={},{},{},0
sound={
    play=function(id,params,cb)
        if params and params.speed then events=events+1;return end
        assert(not playing[id],id)
        playing[id]=true;done[id]=cb
    end,
    stop=function(id) playing[id]=nil end,
    set_gain=function(id,g) assert(g>=0 and g<=1);gains[id]=g end
}
local function frame(t)
    a.time=a.time+t
    A.update(a,t)
end
move(2,1)
for _=1,60 do frame(.04) end
assert(gains["#carpenter"]==.38 and playing["#wind"])
local original=a.song;local cb=done["#"..original]
a.settings.music_level=2;frame(.04);assert(gains["#"..original]==.18)
A.skip(a);frame(.04);assert(a.song~=original)
cb();assert(a.song)
for i=1,20 do A.skip(a);frame(.04);cb();assert(a.song) end
local id="#"..a.song
playing[id]=nil;done[id]();frame(.2);assert(not a.song)
frame(101);assert(a.song)
a.settings.music=false;frame(.04);assert(not a.song)
a.settings.ambience=false;frame(.04);assert(not next(playing))
A.effect(a,"tick");A.effect(a,"tick");assert(events==1)
a.settings.sounds=false;frame(.5);A.effect(a,"tick");assert(events==1)
assert(s.rng==rng)
local starts={}
for stamp=1,200 do
    s.stamp=stamp
    local cue=M.select({latest=s});starts[cue]=true
end
for _,key in ipairs(M.score) do assert(starts[key]) end
print("1089 camera positions, 6000 winter cues, 200 restarts, mixer controls and callbacks passed")

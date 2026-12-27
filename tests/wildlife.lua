-- Exercise continuous coordinates and the same animation lookup as the game.
local G=require("sim.game")
local W,E=G.world,G.work
local M=require("view.wildlife")
local River=require("view.riverfront")
local ridge=require("view.ridges")
local sprites=require("view.sprites")
local floor,abs=math.floor,math.abs
local maps=tonumber(arg[1]) or 13
local n,boats,ducks,peaks=0,0,0,{}
local moves={}
local function raw(_,x,y) return x+80,y+80 end
local function make(s,id,y)
    local x,w=W.river(s,y)
    local k=W.key(floor(x-w),y)
    local ok,_,b=E.place(s,id,k,true)
    assert(ok)
    b.staff=1
    return b
end
-- The bow and stern are .425 tiles from the origin at normal scale.
local boards={jettyshort=6,jetty=10,jettylong=15}
local function check_hull(s,x,y,scale)
    local length=.425*scale
    for side=-1,1,2 do
        local center,width=W.river(s,y+side*length)
        assert(abs(x-center)+.03*scale<width,"Hull on the bank")
    end
    for _,b in ipairs(s.map.bytype.fish or {}) do
        local t=s.map.tiles[b.k]
        if abs(y-t.y)<length+.18 then
            local id=River.jetty(s,t)
            if id then
                local tip=t.x+(t.far and -1 or 1)*(.35+boards[id]*.38/6)
                assert((t.far and tip-x or x-tip)>.155*scale,"Hull on the jetty")
            end
        end
    end
end
for i=1,maps do
    local s=G.new(i*239,1+((i+1)%4),2,1+((i-1)%13))
    local a={s=s,ui={w=1600,h=720},camera={x=0,y=0,z=1}}
    make(s,"bridge",0)
    make(s,"fish",1)
    make(s,"fish",4)
    make(s,"port",-6).until_day=67
    local seed=s.rng
    for _,t in ipairs(s.map.tiles) do
        if t.kind=="ridge" then
            local id,scale=ridge(s,t)
            assert(sprites[id] and sprites[id.."_snow"] and scale<=1.82)
            peaks[id]=1
        end
    end
    for j=1,96 do
        local x,y=j%4==0 and 0 or j%3==0 and -48 or 14,j%2==0 and 9 or -37
        a.camera.x=(x-y)*72;a.camera.y=(x+y)*36
        a.scenery=j*.517
        s.day=j-1;s.temp=10
        local rows={}
        for k=-128,128 do rows[k]={} end
        M.draw(a,rows,raw)
        for _,row in pairs(rows) do
            for _,v in ipairs(row) do
                local x,y,id=v[1]-80,v[2]-80,v[3]
                assert(sprites[id],id)
                if id:find("herd") then
                    local k=W.key(floor(x+.5),floor(y+.5))
                    local t=s.map.tiles[k]
                    assert(t and not t.kind and not t.wet and not s.map.build[k] and not t.site and not s.roads[k])
                    n=n+1;moves[id]=true
                else
                    local center,width=W.river(s,y)
                    assert(abs(x-center)<width)
                    assert(abs(y)>.55)
                    if id:find("duck") then
                        assert(s.day%96<72)
                        ducks=ducks+1
                    elseif id:find("skiff") then
                        assert(s.day%96<72 and (abs(y-4)<1 or y>1.1 and y<1.9))
                        check_hull(s,x,y,v[4])
                        boats=boats+1
                    else
                        assert(id=="lighter" and s.day<67 and abs(y)>.78)
                        check_hull(s,x,y,v[4])
                    end
                end
            end
        end
        if j==20 then
            for _,r in pairs(s.map.runs) do
                if r.t then W.change(s,r.t.k,-1) end
            end
        end
        assert(seed==s.rng)
    end
end
-- Reproduce a first crossing just one row from the fishing pier. A skiff
-- should still work this bank, wait between shifts and yield to freight.
do
    local s=G.new(239,3)
    local a={s=s,ui={w=1600,h=720},camera={x=0,y=0,z=1}}
    local b=make(s,"fish",0)
    local port=make(s,"port",-5)
    local rows={}
    for k=-128,128 do rows[k]={} end
    local function frame(time)
        a.scenery=time
        M.draw(a,rows,raw)
        local skiff,freight
        for _,row in pairs(rows) do
            for i,v in ipairs(row) do
                if v[3]:find("skiff") then skiff=v end
                if v[3]=="lighter" and abs(v[2]-80)<3 then freight=v end
                row[i]=nil
            end
        end
        return skiff,freight
    end
    local initial=assert(frame(0))
    b.wait="Stock target met"
    local still=assert(frame(.1))
    assert(initial[1]==still[1] and initial[2]==still[2])
    b.wait=nil
    make(s,"bridge",1)
    port.until_day=67
    s.temp=15
    local passes=0
    local prev
    for j=1,650 do
        local skiff,freight=frame(j*.1)
        if j>30 then
            assert(skiff and skiff[2]-80<=-.11 and skiff[2]-80>=-.89)
            if prev then
                assert(abs(skiff[1]-prev[1])<.2 and abs(skiff[2]-prev[2])<.05,"Skiff jumped")
            end
            prev=skiff
            check_hull(s,skiff[1]-80,skiff[2]-80,skiff[4])
            if freight then
                check_hull(s,freight[1]-80,freight[2]-80,freight[4])
                if abs(freight[2]-skiff[2])<.25 then
                    passes=passes+1
                    assert(skiff[1]-freight[1]>.34,"Barge and skiff collided")
                end
            end
        end
    end
    assert(passes>0)
    b.want=0
    assert(not frame(66))
end
-- A barge once cut across dry ground on this sharp bend. The final
-- buildable row also needs a berth that turns back before the mist.
do
    local s=G.new(8604,1,2,10)
    local a={s=s,ui={w=1600,h=1200},camera={x=(10-52)*72,y=(10+52)*36,z=1}}
    make(s,"port",38).until_day=67
    make(s,"fish",W.R-1)
    s.temp=5
    local bend,edge=0,0
    for j=0,249 do
        a.scenery=((41-s.seed)%37+j*.01)/.617
        local rows={}
        for k=-128,128 do rows[k]={} end
        M.draw(a,rows,raw)
        for _,row in pairs(rows) do
            for _,v in ipairs(row) do
                local x,y,id=v[1]-80,v[2]-80,v[3]
                if id=="lighter" and abs(y-42)<.5 then
                    check_hull(s,x,y,v[4])
                    bend=bend+1
                elseif id:find("skiff") then
                    check_hull(s,x,y,v[4])
                    assert(y<W.R-1)
                    edge=edge+1
                end
            end
        end
    end
    assert(bend>85 and edge>0)
end
local count,frames=0,0
for _ in pairs(peaks) do count=count+1 end
for _ in pairs(moves) do frames=frames+1 end
assert(count==11 and n>0 and boats>0 and ducks>0)
print(maps.." maps",count.." mountain profiles",frames.." deer poses",n.." on clear ground",boats.." skiffs",ducks.." ducks")

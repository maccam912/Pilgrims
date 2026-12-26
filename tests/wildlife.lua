-- Exercise continuous coordinates and the same animation lookup as the game.
local G=require("sim.game")
local W,E=G.world,G.work
local M=require("view.wildlife")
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
                        assert(s.day%96<72 and abs(y-4)<1)
                        boats=boats+1
                    else assert(id=="lighter" and s.day<67) end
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
local count,frames=0,0
for _ in pairs(peaks) do count=count+1 end
for _ in pairs(moves) do frames=frames+1 end
assert(count==11 and n>0 and boats>0 and ducks>0)
print(maps.." maps",count.." mountain profiles",frames.." deer poses",n.." on clear ground",boats.." skiffs",ducks.." ducks")

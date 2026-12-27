local G=require("sim.game")
local W,E=G.world,G.work
local River=require("view.riverfront")
local Bridge=require("view.bridge")
local sprites=require("view.sprites")
local abs=math.abs
local function machinery(s,id,k,count)
    local _,_,b=E.place(s,id,k,true)
    local time=0
    assert(River.frame(s,b,time)==id)
    local seen=0
    local images={}
    b.staff=1
    for i=1,100 do
        time=time+.023
        local name=River.frame(s,b,time)
        if not images[name] then seen=seen+1;images[name]=true end
        assert(sprites[name] and sprites[name.."_snow"])
        assert(River.frame(s,b,time)==name)
    end
    assert(seen==count)
    local last=River.frame(s,b,time)
    b.wait="Stock target met"
    assert(River.frame(s,b,time+1)==last)
    b.staff=0;b.wait=nil
    assert(River.frame(s,b,time+20)==last)
    b.staff=1
    assert(River.frame(s,b,time+20)==last)
    assert(River.frame(s,b,time+20.1)~=last)
end

local banks=0
local length={jettyshort=6,jetty=10,jettylong=15}
for i=1,tonumber(arg[1]) or 13 do
    local s=G.new(i*7321,i%4+1,2)
    machinery(s,"sawyer",W.span(s,W.center,true).near,8)
    machinery(s,"mill",W.key(-5,3),12)
    for y=1-W.R,W.R-1 do
        local r=W.span(s,W.key(0,y),true)
        local ends={[-1]=.5,[1]=.5}
        local function board(_,id,x,h,z)
            assert(sprites[id] and id=="apron_snow" and z==1 and abs(x-2*h)<1e-7)
            local dir=x<0 and -1 or 1
            assert(abs(abs(x/72)-ends[dir]-1.5/14)<1e-6)
            ends[dir]=ends[dir]+3/14
        end
        for _,k in ipairs(r.tiles) do Bridge.apron(nil,s,k,0,0,1,true,board) end
        for dir=-1,1,2 do
            local t=s.map.tiles[dir<0 and r.near or r.far]
            assert(ends[dir]+t.shore>=1.125-1e-7)
            local id,offset=River.jetty(s,t,false)
            assert(sprites[id] and River.jetty(s,t,true)==id.."_snow" and sprites[id.."_snow"])
            local half=length[id]*.38/12
            assert(abs(-dir*offset-half-.35)<1e-7)
            local water=t.x+offset-dir*half
            local center,width=W.river(s,y)
            assert(abs(water-center)<width)
            s.map.build[t.k-dir]={type="bridge"}
            assert(not River.jetty(s,t,false))
            s.map.build[t.k-dir]=nil
            banks=banks+1
        end
    end
end
print(banks.." pier and bridge landings, 20 working mill poses with pause and stock checks")

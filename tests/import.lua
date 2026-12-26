-- Read the object-only JSON written by tests/export.lua. Never evaluate a save
-- as source code. Android previews use the native Defold decoder instead.
local G=require("sim.game")
return function(file)
    local f=assert(io.open(file,"rb"))
    local src=f:read("*a");f:close()
    local i=1
    local function str()
        assert(src:byte(i)==34,i)
        local j=i+1
        repeat
            j=assert(src:find('["\\]',j))
            if src:byte(j)==34 then break end
            j=j+2
        until false
        local val=src:sub(i+1,j-1):gsub('\\([ntr"\\])',{n="\n",t="\t",r="\r",['"']='"',['\\']='\\'})
        i=j+1
        return val
    end
    local function read()
        local b=src:byte(i)
        if b==123 then
            local t={}
            i=i+1
            while src:byte(i)~=125 do
                local k=str()
                if k:sub(1,1)=="#" then k=assert(tonumber(k:sub(2))) end
                assert(src:byte(i)==58,i)
                i=i+1
                t[k]=read()
                local next=src:byte(i)
                if next==44 then i=i+1 else assert(next==125,i) end
            end
            i=i+1
            return t
        end
        if b==34 then return str() end
        if src:sub(i,i+3)=="true" then i=i+4;return true end
        if src:sub(i,i+4)=="false" then i=i+5;return false end
        local a,j=src:find('^[%d%.%+eE%-]+',i)
        assert(a and j,i)
        i=j+1
        return assert(tonumber(src:sub(a,j)))
    end
    local value=read()
    assert(i==#src+1)
    return G.restore(value)
end

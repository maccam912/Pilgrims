-- A one-way bridge to the test-only Android preview scene. Feed the device
-- an actual run of the simulation without putting a scenario editor in the game.
local G=require("sim.game")
local function stringify(x)
    local typ=type(x)
    if typ=="number" or typ=="boolean" then return tostring(x) end
    if typ=="string" then return string.format("%q",x):gsub("\\\n","\\n") end
    assert(typ=="table",typ)
    local out={}
    for k,v in pairs(x) do
        local key=type(k)=="number" and "#"..k or k
        out[#out+1]=stringify(key)..":"..stringify(v)
    end
    table.sort(out)
    return "{"..table.concat(out,",").."}"
end
return function(s,path)
    local file=assert(io.open(path,"wb"))
    file:write((stringify(G.pack(s))))
    assert(file:close())
end

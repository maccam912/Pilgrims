-- A snapshot taken when opening the book. Suggestions use exactly the same
-- survey as two hand-placed pins and don't order any clearing.
local W=require("sim.world")
local P=require("sim.paths")
local Projects=require("sim.projects")
local D=require("sim.data")
local M={}

local function routes(s,need)
    local list={}
    local function offer(k,name,icon,priority)
        local p=P.plan(s,W.center,k)
        if not p or not P.ready(s,p) then return end
        -- Respect tiles the player lifted or explicitly kept clear.
        for _,tile in ipairs(p.steps) do if s.tracks[tile]==-1 then return end end
        list[#list+1]={plan=p,name=name,icon=icon,priority=priority}
    end
    for _,b in ipairs(s.buildings) do
        if b.type=="bridge" and b.done then
            offer(b.k,D.building[b.type].name,b.type,1)
        elseif b.type=="hamlet" or b.type=="shed" then
            offer(b.k,D.building[b.type].name,b.type,1)
        end
    end
    for _,k in ipairs(s.map.sites) do
        local b,t=s.map.build[k],s.map.tiles[k]
        local spec=W.land.sites[t.site]
        if b then offer(k,D.building[b.type].name,b.type,1)
        else offer(k,spec.name,spec.icon,2) end
    end
    table.sort(list,function(a,b)
        local p,q=a.plan,b.plan
        -- During a road chapter put a route that can finish it within
        -- easy reach, even if the site has no workshop there yet.
        if need and (p.add>=need)~=(q.add>=need) then return p.add>=need end
        if a.priority~=b.priority then return a.priority<b.priority end
        local pc,qc=p.clear+p.stairs,q.clear+q.stairs
        if pc~=qc then return pc<qc end
        if p.add~=q.add then return p.add<q.add end
        return p.to<q.to
    end)
    return list
end

function M.report(s)
    local r={laid=0,queued=0,tracks={}}
    for _ in pairs(s.roads) do r.laid=r.laid+1 end
    for _,o in ipairs(s.orders) do if o.pave then r.queued=r.queued+1 end end
    for k,n in pairs(s.tracks) do
        if (n<0 or n>=W.faint_marks) and W.allowed(s,"road",k) then
            r.tracks[#r.tracks+1]={k=k,n=n}
        end
    end
    table.sort(r.tracks,function(a,b)
        if a.n~=b.n then return a.n>b.n end
        return a.k<b.k
    end)
    for i=s.chapterwork.stage+1,6 do
        for _,g in ipairs(Projects.chapter(s,i).goals) do
            if g[1]=="roads" then
                r.chapter,r.goal=i,g[3]
                if i==s.chapterwork.stage+1 and r.goal>r.laid+r.queued then
                    r.need=r.goal-r.laid-r.queued
                end
                break
            end
        end
        if r.chapter then break end
    end
    r.routes=routes(s,r.need)
    return r
end
return M

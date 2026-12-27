-- A snapshot taken when opening the book. Suggestions use exactly the same
-- survey as two hand-placed pins and don't order any clearing.
local W=require("sim.world")
local P=require("sim.paths")
local Projects=require("sim.projects")
local D=require("sim.data")
local M={}

local function routes(s,need)
    local list={}
    local function offer(k,name,icon,priority,crossing)
        local p=P.plan(s,W.center,k,true,crossing)
        if not p or not P.ready(s,p) then return end
        list[#list+1]={plan=p,name=name,icon=icon,priority=priority}
    end
    for _,b in ipairs(s.buildings) do
        if b.type=="bridge" and b.done then
            offer(W.span(s,b.k).far,D.building[b.type].name,b.type,1,b.k)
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
        if need then
            if (p.add>=need)~=(q.add>=need) then return p.add>=need end
            if p.add<need then
                -- If no single route finishes the chapter, favour useful
                -- distance over tiny repairs. Four clearances halve a
                -- route's score. Steps also cost a tool.
                local pp=p.add/(4+p.clear+2*p.stairs)
                local qq=q.add/(4+q.clear+2*q.stairs)
                if pp~=qq then return pp>qq end
            end
        end
        if a.priority~=b.priority then return a.priority<b.priority end
        local pc,qc=p.clear+p.stairs,q.clear+q.stairs
        if pc~=qc then return pc<qc end
        -- On routes with the same crew count, avoid spending a tool and
        -- several days on steps when a normal clearance would do.
        if p.stairs~=q.stairs then return p.stairs<q.stairs end
        if p.tree~=q.tree then return p.tree>q.tree end
        if p.add~=q.add then return p.add<q.add end
        return p.to<q.to
    end)
    return list
end

function M.queued(s)
    local n=0
    for _,o in ipairs(s.orders) do if o.pave then n=n+1 end end
    return n
end

function M.report(s)
    local r={laid=0,queued=M.queued(s),tracks={},formed={}}
    for k in pairs(s.roads) do
        r.laid=r.laid+1
        local day=W.formed(s,k)
        if day then r.formed[#r.formed+1]={k=k,day=day} end
    end
    table.sort(r.formed,function(a,b)
        if a.day~=b.day then return a.day>b.day end
        return a.k<b.k
    end)
    for k,n in pairs(s.tracks) do
        if P.kept(s,k) or n>=W.faint_marks and W.allowed(s,"road",k) then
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

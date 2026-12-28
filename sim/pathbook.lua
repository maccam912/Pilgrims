-- A paused snapshot of the current trails, busiest tracks and newest paths.
local W=require("sim.world")
local Projects=require("sim.projects")
local M={}
function M.report(s)
    local r={laid=0,total=0,tracks={},formed={}}
    for _ in pairs(s.pathHistory) do r.total=r.total+1 end
    for k in pairs(s.roads) do
        r.laid=r.laid+1
        r.formed[r.laid]={k=k,day=W.formed(s,k),n=s.tracks[k]}
    end
    table.sort(r.formed,function(a,b)
        if a.day~=b.day then return (a.day or -1)>(b.day or -1) end
        return a.k<b.k
    end)
    for k,n in pairs(s.tracks) do
        if not s.roads[k] and n>=W.faint_marks then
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
                break
            end
        end
        if r.chapter then break end
    end
    return r
end
return M

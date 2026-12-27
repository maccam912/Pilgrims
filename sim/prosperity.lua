-- A town earns one year at the thaw. Keep the causes for each missed
-- day, including simultaneous shortages, beside the original totals.
local C=require("sim.core")
local D=require("sim.data")
local P={target=75,population=28,coverage=.99,morale=60,history=3}
local floor,max=math.floor,math.max

-- Each bit is a failed condition. Zero is a good day. Missing entries
-- in a year begun on an older version have no recorded breakdown.
function P.check(s)
    local n=#s.people
    return (n<P.population and 1 or 0)+(C.beds(s)<n and 2 or 0)
        +(s.fed<P.coverage and 4 or 0)+(s.warm<P.coverage and 8 or 0)
        +(s.mood<P.morale and 16 or 0)+(s.over and 32 or 0)
end

function P.day(s)
    local p=s.chapterwork
    local flag=P.check(s)
    local day=(s.day-1)%D.year_length+1
    p.marks=p.marks or {}
    p.marks[day]=flag
    if flag==0 then p.healthy=p.healthy+1 end
    if day==D.year_length then
        if p.healthy>=P.target then p.years=p.years+1 end
        local list=p.yearbook or {}
        table.insert(list,1,{good=p.healthy,marks=p.marks})
        list[P.history+1]=nil
        p.yearbook=list
        p.healthy=0;p.marks=nil
    end
end

-- Offset zero is the open year. Older saves still know the current
-- total exactly. We can only recover individual days if that subtotal
-- proves every unrecorded day passed. Keep the save unchanged.
function P.report(s,offset,season)
    local p=s.chapterwork
    offset=C.clamp(offset or 0,0,#(p.yearbook or {}))
    local old=offset>0 and p.yearbook[offset]
    local marks=old and old.marks or p.marks or {}
    local good=old and old.good or p.healthy
    local elapsed=old and D.year_length or s.day%D.year_length
    local left=D.year_length-elapsed
    if elapsed>0 and not marks[1] then
        local failed=0
        for _,flag in pairs(marks) do if flag~=0 then failed=failed+1 end end
        if failed+good==elapsed then
            local restored={}
            for i=1,elapsed do restored[i]=marks[i] or 0 end
            marks=restored
        end
    end
    local result={year=C.year(s)-offset,good=good,elapsed=elapsed,left=left,marks=marks,
        need=max(0,P.target-good),possible=good+left>=P.target,met=good>=P.target,
        seasons={},missed={0,0,0,0,0},known=0,unknown=0}
    for i=1,4 do
        local tally={known=0,good=0,missing=0}
        result.seasons[i]=tally
        for j=1,D.season_length do
            local day=(i-1)*D.season_length+j
            if day>elapsed then break end
            local flag=marks[day]
            if flag then
                tally.known=tally.known+1
                if flag==0 then tally.good=tally.good+1 end
            else tally.missing=tally.missing+1 end
            if not season or season==i then
                if flag then
                    result.known=result.known+1
                    for bit=1,5 do
                        if floor(flag/2^(bit-1))%2==1 then
                            result.missed[bit]=result.missed[bit]+1
                        end
                    end
                else result.unknown=result.unknown+1 end
            end
        end
    end
    return result
end
return P

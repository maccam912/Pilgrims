-- Aggregate at the point of transfer. A small number of source totals per
-- season is enough to explain every stock change, even years into a town.
-- No per-citizen, per-batch or per-transaction log is passed to the save.
local D=require("sim.data")
local A={}
local min,max,abs,floor=math.min,math.max,math.abs,math.floor

function A.post(s,id,n,why)
    local ledger=s.entries
    if not ledger then ledger={};s.entries=ledger end
    local key=(n>0 and "+" or "-")..(why or "other")
    local line=ledger[key]
    if not line then line={};ledger[key]=line end
    line[id]=(line[id] or 0)+abs(n)
end

-- Zero is the season being played. Positive offsets are closed seasons,
-- newest first. Roll balances backwards so even older saves have a graph.
function A.series(s,id)
    local out={}
    local amount=s.stock[id]
    local high=max(1,amount)
    for i=0,#s.history do
        local data=i==0 and s or s.history[i]
        local gain=(data.made and data.made[id]) or 0
        local spent=(data.used and data.used[id]) or 0
        local value=amount-gain+spent
        local day=i==0 and s.day or data.day-1
        out[#out+1]={day=day,season=floor(day/D.season_length)%4+1,year=floor(day/D.year_length)+1,
            opening=max(0,value),closing=max(0,amount),gain=gain,spent=spent}
        high=max(high,amount)
        amount=value
    end
    return out,high
end

-- A negative offset combines the most recent four *closed* seasons. Never
-- mix a few days of the current season into an annual estimate.
function A.read(s,id,offset)
    local first,last=offset,offset
    if offset<0 then first=1;last=min(4,#s.history) end
    local out={gain=0,spent=0,made=0,prior=0,trade=0,count=max(0,last-first+1),rows={}}
    local sums={}
    for i=first,last do
        local data=i==0 and s or s.history[i]
        if data then
            local gain=(data.made and data.made[id]) or 0
            local spent=(data.used and data.used[id]) or 0
            out.gain=out.gain+gain;out.spent=out.spent+spent
            for key,line in pairs(data.entries or {}) do
                local n=line[id]
                if n then
                    sums[key]=(sums[key] or 0)+n
                    if key:sub(1,1)=="+" then gain=gain-n else spent=spent-n end
                    if key=="+production" then out.made=out.made+n end
                    local source=key:match("^.([^:]+)")
                    if id=="coin" and (source=="auto" or source=="standing" or source=="patron") then
                        out.trade=out.trade+(key:sub(1,1)=="+" and n or -n)
                    end
                end
            end
            -- Saves from before the account book retain their recorded totals.
            -- We cannot infer whether the goods were locally made or bought.
            for k,n in pairs({["+prior"]=gain,["-prior"]=spent}) do
                if n>1e-6 then sums[k]=(sums[k] or 0)+n;out.prior=out.prior+n end
            end
        end
    end
    for key,n in pairs(sums) do
        local sign,source,detail=key:match("^(.)([^:]+):?(.*)$")
        out.rows[#out.rows+1]={tag=key,source=source,detail=detail,n=n,credit=sign=="+"}
    end
    table.sort(out.rows,function(a,b)
        if a.n~=b.n then return a.n>b.n end
        return a.tag<b.tag
    end)
    out.net=out.gain-out.spent
    return out
end

function A.pace(s,id,left)
    local record=A.read(s,id,-1)
    if record.prior>0 or record.count<4 then return end
    if record.made==0 then return 0 end
    return record.made,math.ceil(left*D.year_length/record.made)
end
return A

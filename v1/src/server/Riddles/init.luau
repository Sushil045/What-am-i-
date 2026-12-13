local levels=require(game.ReplicatedStorage.Shared.Rules).levels
local B={lists={}}
local ids,questions={},{}
local function valid(s,n) return type(s)=="string" and s:find("%S") and #s<=n end
function B.check(q)
 assert(valid(q.id,100) and valid(q.question,160) and valid(q.explanation,120))
 assert(#q.decoys==3 and valid(q.answer,28))
 local seen={[q.answer:lower()]=true}
 for i=1,3 do local s=q.decoys[i] assert(valid(s,28) and not seen[s:lower()]) seen[s:lower()]=true end
end
for _,level in levels do
 local t={} B.lists[level]=t
 for i,q in require(script[level]) do
 if pcall(B.check,q) and not ids[q.id] and not questions[q.question] then
 ids[q.id]=true questions[q.question]=true q.level=level table.insert(t,q)
 else warn("Invalid riddle",level,i) end
 end
end
function B.pick(level,used)
 local j=table.find(levels,level)
 for offset=0,4 do for _,i in {j+offset,j-offset} do
 local options={}
 for _,q in B.lists[levels[i]] or {} do if not used[q.id] then table.insert(options,q) end end
 if #options>0 then return options[math.random(#options)] end
 end end
end
return B

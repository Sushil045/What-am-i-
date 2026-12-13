return function()
local B=require(game.ServerScriptService.Server.Riddles)
local used={}
for i,l in require(game.ReplicatedStorage.Shared.Rules).levels do
local rows=require(game.ServerScriptService.Server.Riddles[l])
assert(#rows>=({30,25,25,20,15})[i] and #B.lists[l]==#rows,l)
for _,q in rows do B.check(q) assert(not used[q.id]) used[q.id]=true end
end
assert(B.pick("Easy",used)==nil)
print("RiddlesTest passed")
end

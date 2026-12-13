return function()
local r=require(game.ReplicatedStorage.Shared.Rules)
for n=1,25 do local l,t=r.levelForRound(n)
local i=({1,1,1,2,2,3,3,4,4})[n] or 5
assert(l==r.levels[i] and t==({25,35,45,60,75})[i]) end
for i=1,100 do local a,j=r.shuffle("a",{"b","c","d"},Random.new(i)) assert(a[j]=="a") table.sort(a) assert(table.concat(a)=="abcd") end
local p={{userId=1,strikes=2},{userId=2,strikes=2},{userId=3,strikes=2}}
assert(not r.winners(p))
assert(#r.applyStrikes(p,{1,2,3})==0 and p[1].strikes==2)
local ids=r.strikesFor(p,{1,2},1) assert(#ids==2)
assert(#r.applyStrikes(p,ids)==2 and p[2].out and p[3].out and r.winners(p)[1]==1)
print("RulesTest passed")
end

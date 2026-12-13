local R={}
R.levels={"Easy","Medium","Hard","Expert","Legendary"}
function R.levelForRound(n)
 local i=n<=3 and 1 or n<=5 and 2 or n<=7 and 3 or n<=9 and 4 or 5
 return R.levels[i],({25,35,45,60,75})[i]
end
function R.shuffle(a,d,rng)
 local t={a,unpack(d)}
 for i=4,2,-1 do local j=rng:NextInteger(1,i) t[i],t[j]=t[j],t[i] end
 return t,table.find(t,a)
end
function R.strikesFor(ps,picks,correct)
 local ids={}
 for _,p in ps do if not p.out and picks[p.userId]~=correct then table.insert(ids,p.userId) end end
 return ids
end
function R.applyStrikes(ps,ids)
 local eliminated={}
 for _,p in ps do
 if not p.out and table.find(ids,p.userId) then p.strikes+=1 end
 end
 local all=true
 for _,p in ps do if not p.out and p.strikes<3 then all=false end end
 for _,p in ps do if not p.out and p.strikes>=3 then
 if all then p.strikes=2 else p.out=true table.insert(eliminated,p.userId) end
 end end
 return eliminated
end
function R.winners(ps,exhausted)
 local best,ids,count=4,{},0
 for _,p in ps do if not p.out then
 count+=1
 if p.strikes<best then best=p.strikes ids={} end
 if p.strikes==best then table.insert(ids,p.userId) end
 end end
 if count<=1 or exhausted then return ids end
end
return R

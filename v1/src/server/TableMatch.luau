local R=require(game.ReplicatedStorage.Shared.Rules)
local B=require(script.Parent.Riddles)
local M={} M.__index=M
function M.new(id,send,ghost,lock)
 return setmetatable({id=id,send=send,ghost=ghost,lock=lock,ps={},phase="Waiting",rev=0,round=0,picks={},used={},deadline=0},M)
end
function M:state()
 local ps={}
 for _,p in self.ps do table.insert(ps,{userId=p.userId,name=p.name,strikes=p.strikes,out=p.out,locked=self.picks[p.userId]~=nil}) end
 local q=self.q
 return {phase=self.phase,round=self.round,level=q and q.level,question=q and q.question,choices=self.choices,deadline=self.deadline,duration=self.duration,players=ps,reveal=self.reveal,lastEvent=self.event}
end
function M:publish() self.send(self:state()) end
function M:set(phase,seconds,callback)
 self.rev+=1 local rev=self.rev
 if self.timer then task.cancel(self.timer) self.timer=nil end
 self.phase=phase self.duration=seconds self.deadline=workspace:GetServerTimeNow()+seconds
 if callback then self.timer=task.delay(seconds,function()
 if self.rev==rev then self.timer=nil callback(self) end end) end
 self:publish()
end
function M:waiting()
 if #self.ps>=2 then
 if self.phase=="Countdown" then self:publish() else self:set("Countdown",10,M.nextRound) end
 else self:set("Waiting",0) end
end
function M:join(player)
 if self.phase~="Waiting" and self.phase~="Countdown" then return end
 for _,p in self.ps do if p.player==player then return end end
 table.insert(self.ps,{player=player,userId=player.UserId,name=player.DisplayName,strikes=0,out=false})
 self:waiting()
end
function M:reset()
 for _,p in self.ps do self.ghost(p.player,false) p.out=false p.strikes=0 end
 self.q=nil self.choices=nil self.reveal=nil self.event=nil self.round=0 self.used={} self.picks={}
 self.lock(false) self.phase="Waiting" self:waiting()
end
function M:finish(ids)
 if #ids==0 then self:reset() return end
 local names={}
 for _,p in self.ps do if table.find(ids,p.userId) then table.insert(names,p.name) end end
 self.event=#names==1 and names[1].." wins!" or "Joint winners: "..table.concat(names,", ")
 self.q=nil self.choices=nil self.reveal=nil self.picks={}
 self:set("MatchOver",5,M.reset)
end
function M:nextRound()
 local winners=R.winners(self.ps)
 if winners then self:finish(winners) return end
 self.lock(true) self.round+=1
 local level,seconds=R.levelForRound(self.round)
 local q=B.pick(level,self.used)
 if not q then self:finish(R.winners(self.ps,true)) return end
 self.used[q.id]=true self.q=q self.picks={} self.reveal=nil self.event="Choose one answer"
 self.choices,self.correct=R.shuffle(q.answer,q.decoys,Random.new())
 self:set("Question",seconds,M.show)
end
function M:show()
 local ids=R.strikesFor(self.ps,self.picks,self.correct)
 local out=R.applyStrikes(self.ps,ids)
 local names,picks={},{}
 for _,p in self.ps do
 picks[p.userId]=self.picks[p.userId] or 0
 if table.find(out,p.userId) then self.ghost(p.player,true) end
 if table.find(ids,p.userId) then table.insert(names,p.name) end
 end
 self.reveal={picks=picks,correct=self.correct,explanation=self.q.explanation}
 self.event=#ids==0 and "Everyone got it!" or "Missed: "..table.concat(names,", ")
 self:set("Reveal",6,M.nextRound)
end
function M:check()
 for _,p in self.ps do if not p.out and not self.picks[p.userId] then self:publish() return end end
 self:show()
end
function M:pick(player,n)
 if self.phase~="Question" or type(n)~="number" or n%1~=0 or n<1 or n>4 or workspace:GetServerTimeNow()>=self.deadline then return end
 for _,p in self.ps do if p.player==player and not p.out and not self.picks[p.userId] then
 self.picks[p.userId]=n self:check() return
 end end
end
function M:leave(player)
 for i,p in self.ps do if p.player==player then
 self.ghost(player,false) table.remove(self.ps,i)
 if self.phase=="Waiting" or self.phase=="Countdown" then self:waiting()
 elseif #self.ps==0 then self:reset()
 elseif self.phase=="MatchOver" then self:publish()
 else
 self.lock(true)
 local w=R.winners(self.ps)
 if w then self:finish(w) elseif self.phase=="Question" then self:check() else self:publish() end
 end return end end
end
return M

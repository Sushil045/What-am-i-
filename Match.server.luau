local Players=game:GetService("Players")
local event=game.ReplicatedStorage:WaitForChild("RiddleEvent")
local bank=require(script.Parent.Bank)
local Data=require(script.Parent.PlayerData)
local Analytics=require(script.Parent.Analytics)
local Leaderboard=require(script.Parent.Leaderboard)
local remotes=require(game.ReplicatedStorage.Shared.Remotes)
remotes.FinishTutorial.OnServerEvent:Connect(function(p) Data.finishTutorial(p) end)
remotes.ClaimDaily.OnServerEvent:Connect(function(p) Data.claimDaily(p) end)
local bookAsked={}
Players.PlayerRemoving:Connect(function(p) bookAsked[p]=nil end)
remotes.Book.OnServerEvent:Connect(function(p)
 if bookAsked[p] and os.clock()-bookAsked[p]<1 then return end -- the reply can be long: one a second
 bookAsked[p]=os.clock() remotes.Book:FireClient(p,Data.book(p))
end)
local rooms={}
local roster={}
local ROUNDS,TIME=10,20 -- one pool, no levels: every riddle gets the same time
-- Four right answers per riddle, in rarity order, plus a trap that breaks a clue. The rarer the answer you
-- spot, the more it scores; the trap scores nothing, so the oddest-looking button is a gamble.
local RARITY={[0]="Trap","Common","Rare","Epic","Legendary"}
local POINTS={[0]=0,100,150,250,400}
local function choices(q) -- {answer, rarity 0-4}: Legendary, two of the other three, the trap; shuffled
 local others={1,2,3}
 table.remove(others,math.random(3))
 local list={{q.answers[4],4},{q.answers[others[1]],others[1]},{q.answers[others[2]],others[2]},{q.trap,0}}
 for i=4,2,-1 do local j=math.random(i) list[i],list[j]=list[j],list[i] end
 return list
end
-- Bots fill a table when a player has sat alone for BOT_WAIT seconds. They are always shown as bots (🤖),
-- never count for the leaderboards, and go easier on a player after a losing streak in this server.
local BOT_WAIT=20
local BOT_NAMES={"Elf Bot","Frosty Bot","Jingle Bot","Cocoa Bot","Snowball Bot","Tinsel Bot","Sprout Bot"}
local WAITING="Practice alone, or wait: friends or bots join in "..BOT_WAIT.."s"
local losses={} -- [player] = matches lost in a row here; bots get worse as it grows
Players.PlayerRemoving:Connect(function(p) losses[p]=nil end)
local function makeBots(r,player)
 local names=table.clone(BOT_NAMES)
 local skill=0.6-0.1*math.min(losses[player] or 0,3) -- how often a bot spots the rarer answers: 0.6 down to 0.3
 local bots={}
 for i=1,math.min(r.cap-1,3) do
  table.insert(bots,{name=table.remove(names,math.random(#names)),score=0,solved=true,skill=skill+math.random(-10,10)/100})
 end
 return bots
end
-- A bot's pick for this round, weighted by rarity among the answers on show: a skilled bot reaches for rarer
-- answers but falls for the trap more often too. It answers 4-15 s in.
local function plan(r,b)
 local s=math.clamp(b.skill,0.1,0.9)
 local weight={[0]=0.15*s,1-s,s*0.6,s*0.3,s*0.15}
 local total=0
 for _,c in r.choices do total+=weight[c[2]] end
 local roll=math.random()*total
 for i,c in r.choices do
  roll-=weight[c[2]] b.pick=i
  if roll<=0 then break end
 end
 b.at=workspace:GetServerTimeNow()+math.random(40,150)/10 b.solved=false
end
local function deck()
 if #bank<ROUNDS then return end
 local pool={}
 for _,q in bank do if #q.answers==4 and q.trap then table.insert(pool,q) end end -- only rarity riddles with a trap play
 if #pool<ROUNDS then return end
 local list={}
 for i=1,ROUNDS do table.insert(list,table.remove(pool,math.random(#pool))) end
 return list
end
local function board(r)
 local lines={}
 for p,v in r.people do table.insert(lines,{p.DisplayName,v.score,p.UserId}) end
 for i,b in r.bots or {} do table.insert(lines,{"🤖 "..b.name,b.score,-i}) end -- bots get negative ids
 table.sort(lines,function(a,b)return a[2]>b[2] end)
 local names={}
 for _,v in lines do table.insert(names,v[1].."  "..v[2]) end
 return table.concat(names,"    "),#lines>1 and lines[1][2]==lines[2][2] and "Joint leaders" or (lines[1] and lines[1][1].." wins!" or ""),lines
end
local function send(r)
 local scores,_,table_=board(r) -- table_: {name, score, id} high to low, for the client's points table
 r.label.Text=r.cap.." PLAYERS  •  "..r.count.."/"..r.cap.."\n"..r.phase
 local texts
 if r.phase=="Solve" and r.choices then texts={} for i,c in r.choices do texts[i]=c[1] end end
 for p,v in r.people do
 event:FireClient(p,r.phase,r.message,r.deadline,scores,v.feedback,v.solved,r.round,texts,table_)
 end
end
local function phase(r,name,msg,seconds)
 r.phase=name r.message=msg r.deadline=seconds>0 and workspace:GetServerTimeNow()+seconds or 0 send(r)
end
local function run(r,solo,bots)
 if r.busy then return end
 local list=deck()
 if not list then phase(r,"Waiting","Waiting for the riddle bank",0) return end
 r.busy=true r.wait=nil
 if bots then r.bots=makeBots(r,next(r.people)) end
 local minimum=(solo or bots) and 1 or 2
 local function enough() return r.count>=minimum and not r.cancel end
 if not solo then
 phase(r,"Starting","Get ready",6)
 for i=1,24 do if not enough() then break end task.wait(.25) end
 end
 local started=time()
 if enough() then
 for p in r.people do
 Analytics.matchStarted(p)
 if solo then Analytics.custom(p,"PracticeStarted") end
 end
 end
 r.locked=true
 for _,s in r.seats do if not s.Occupant then s.Disabled=true end end
 for i,q in list do
 if not enough() then break end
 r.round=i r.q=q r.choices=choices(q)
 for _,v in r.people do v.feedback="" v.solved=false end
 for _,b in r.bots or {} do plan(r,b) end
 phase(r,"Solve","Riddle   •   "..i.." / "..ROUNDS.."\n"..q.question,TIME)
 repeat
 task.wait(.25)
 local now,done=workspace:GetServerTimeNow(),true
 for _,v in r.people do if not v.solved then done=false end end
 for _,b in r.bots or {} do
  if not b.solved and (done or now>=b.at) then -- everyone human has picked: bots pick now too
   local tier=r.choices[b.pick][2]
   local points=tier>0 and POINTS[tier]+math.floor(25*math.max(0,r.deadline-now)/TIME) or 0
   b.score+=points b.solved=true send(r)
  end
 end
 until done or not enough() or workspace:GetServerTimeNow()>=r.deadline
 if not enough() then break end
 local all={}
 for t=4,1,-1 do table.insert(all,RARITY[t]..": "..q.answers[t]) end
 table.insert(all,"Trap: "..q.trap)
 phase(r,"Reveal",table.concat(all,"   •   ").."\n"..(q.explanation or ""),6)
 task.wait(6)
 end
 if enough() then
 local high=-1
 for _,v in r.people do high=math.max(high,v.score) end
 for _,b in r.bots or {} do high=math.max(high,b.score) end
 for p,v in r.people do
 Analytics.matchFinished(p)
 if solo then Analytics.custom(p,"PracticeResult",v.score>=500 and 1 or 0)
 else
 losses[p]=v.score==high and 0 or (losses[p] or 0)+1
 if time()-started>=60 and v.score>0 then
 Data.addMatch(p,v.score==high and 50 or 10,v.score==high)
 if not bots then Leaderboard.add(p,v.score) end -- bot matches never count for the leaderboards
 end
 end
 end
 end
 local _,winner=board(r)
 if r.count>0 then
 phase(r,"Results",(not enough() and "Match cancelled") or (solo and "Practice complete") or winner,5)
 task.wait(5)
 end
 r.q=nil r.choices=nil r.bots=nil r.round=0 r.cancel=false r.locked=false r.busy=false
 for _,s in r.seats do s.Disabled=false end
 for _,v in r.people do v.score=0 v.feedback="" v.solved=false end
 r.waitForBots()
 if r.count>=2 then task.defer(run,r,false) end
end
for _,top in workspace.RiddlePark:GetChildren() do
 local cap=top:GetAttribute("Capacity")
 if not cap then continue end
 local r={cap=cap,people={},count=0,seats={},label=top.BillboardGui.Status,round=0}
 table.insert(rooms,r)
 -- Waiting: with one player seated, bots join after BOT_WAIT seconds unless someone sits or leaves first.
 function r.waitForBots()
  if r.busy then return end
  if r.count~=1 then r.wait=nil phase(r,"Waiting",WAITING,0) return end
  local token={} r.wait=token
  phase(r,"Waiting",WAITING,BOT_WAIT)
  task.delay(BOT_WAIT,function() if r.wait==token and r.count==1 and not r.busy then run(r,false,true) end end)
 end
 phase(r,"Waiting",WAITING,0)
 for _,s in top:GetChildren() do
 if not s:IsA("Seat") then continue end
 table.insert(r.seats,s)
 local prompt=s.ProximityPrompt
 prompt.Triggered:Connect(function(p)
 local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
 if h and h.RootPart and (h.RootPart.Position-s.Position).Magnitude<9 and not h.SeatPart and not roster[p] and not r.locked and not s.Occupant then s:Sit(h) end
 end)
 local old
 local function refresh()
 prompt.Enabled=not s.Disabled and not s.Occupant
 end
 s:GetPropertyChangedSignal("Disabled"):Connect(refresh)
 s:GetPropertyChangedSignal("Occupant"):Connect(function()
 refresh()
 if old then
 r.people[old]=nil roster[old]=nil r.count-=1
 if old.Parent then event:FireClient(old,"Lobby") end
 old=nil
 if r.locked then s.Disabled=true end
 if r.busy and r.count<2 then r.cancel=true end
 end
 local p=s.Occupant and Players:GetPlayerFromCharacter(s.Occupant.Parent)
 if p and not roster[p] and not r.locked then
 Analytics.step(p,2,"Sat down") old=p roster[p]=r r.count+=1 r.people[p]={score=0,feedback="",last=-1}
 end
 if r.count>=2 and not r.busy then run(r,false) else r.waitForBots() send(r) end
 end)
 end
end
event.OnServerEvent:Connect(function(p,action,answer,round)
 if action=="quick" and not roster[p] then
 local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
 if not h or h.SeatPart or h.Health<=0 or not h.RootPart then return end
 local best,cost=nil,math.huge
 for _,room in rooms do
 if not room.locked then for _,seat in room.seats do
 local d=(seat.Position-h.RootPart.Position).Magnitude+(room.count==0 and 500 or 0)
 if d<cost and not seat.Occupant and not seat.Disabled then best,cost=seat,d end
 end end end
 if best then best:Sit(h) end return
 end
 local r=roster[p]
 if not r then return end
 local v=r.people[p]
 if action=="leave" then
 local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
 if h then h.Sit=false end return end
 if os.clock()-v.last<.45 then return end v.last=os.clock()
 if action=="practice" and r.count==1 and not r.busy then run(r,true) return end
 local left=r.deadline-workspace:GetServerTimeNow()
 -- one pick per riddle: `answer` is the option's slot, 1 to 4
 if action~="pick" or r.phase~="Solve" or v.solved or round~=r.round or left<=0 or not r.choices then return end
 local c=type(answer)=="number" and r.choices[answer]
 if not c then return end
 local tier=c[2]
 local points=0
 if tier==0 then
 v.feedback="🪤 Trap! "..c[1].." doesn't fit the riddle.  +0"
 else
 points=POINTS[tier]+math.floor(25*left/TIME)
 v.feedback=({"","⭐ ","💜 ","✨ "})[tier]..RARITY[tier].." answer!  +"..points..(Data.solve(p,r.q) and "   📖 New page!" or "")
 end
 v.score+=points v.solved=true
 send(r)
end)

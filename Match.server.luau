local Players=game:GetService("Players")
local event=game.ReplicatedStorage:WaitForChild("RiddleEvent")
local bank=require(script.Parent.Bank)
local Data=require(script.Parent.PlayerData)
local Analytics=require(script.Parent.Analytics)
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
local levels={"Easy","Easy","Easy","Medium","Medium","Hard","Hard","Expert","Expert","Legendary"}
local times={Easy=25,Medium=35,Hard=45,Expert=60,Legendary=75}
local function normalize(s)
 return (s:lower():gsub("[^a-z0-9 ]",""):gsub("%s+"," "):match("^%s*(.-)%s*$"):gsub("^the ",""):gsub("^an ",""):gsub("^a ",""))
end
local function deck()
 local used,list={},{}
 for _,level in levels do
  local options={}
  for _,q in bank do if q.level==level and not used[q.question] then table.insert(options,q) end end
  if #options==0 then return end
  local q=options[math.random(#options)] used[q.question]=true table.insert(list,q)
 end
 return list
end
local function board(r)
 local lines={}
 for p,v in r.people do table.insert(lines,{p.DisplayName,v.score}) end
 table.sort(lines,function(a,b)return a[2]>b[2] end)
 local names={}
 for _,v in lines do table.insert(names,v[1].."  "..v[2]) end
 return table.concat(names,"    "),#lines>1 and lines[1][2]==lines[2][2] and "Joint leaders" or (lines[1] and lines[1][1].." wins!" or "")
end
local function send(r)
 local scores=board(r)
 r.label.Text=r.cap.." PLAYERS  •  "..r.count.."/"..r.cap.."\n"..r.phase
 for p,v in r.people do
 event:FireClient(p,r.phase,r.message,r.deadline,scores,v.feedback,v.solved,r.round)
 end
end
local function phase(r,name,msg,seconds)
 r.phase=name r.message=msg r.deadline=seconds>0 and workspace:GetServerTimeNow()+seconds or 0 send(r)
end
local function run(r,solo)
 if r.busy then return end
 local list=deck()
 if not list then phase(r,"Waiting","Waiting for the original riddle bank",0) return end
 r.busy=true
 local minimum=solo and 1 or 2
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
 r.round=i r.q=q
 for _,v in r.people do v.feedback="" v.solved=false end
 phase(r,"Solve",q.level.."   •   "..i.." / 10\n"..q.question,times[q.level])
 repeat
 task.wait(.25)
 local done=true
 for _,v in r.people do if not v.solved then done=false end end
 until done or not enough() or workspace:GetServerTimeNow()>=r.deadline
 if not enough() then break end
 phase(r,"Reveal","Answer   •   "..q.answers[1].."\n"..(q.explanation or ""),4)
 task.wait(4)
 end
 if enough() then
 local high=-1
 for _,v in r.people do high=math.max(high,v.score) end
 for p,v in r.people do
 Analytics.matchFinished(p)
 if solo then Analytics.custom(p,"PracticeResult",v.score>=500 and 1 or 0)
 elseif time()-started>=60 and v.score>0 then
 Data.addMatch(p,v.score==high and 50 or 10,v.score==high)
 end
 end
 end
 local _,winner=board(r)
 if r.count>0 then
 phase(r,"Results",(not enough() and "Match cancelled") or (solo and "Practice complete") or winner,5)
 task.wait(5)
 end
 r.q=nil r.round=0 r.cancel=false r.locked=false r.busy=false
 for _,s in r.seats do s.Disabled=false end
 for _,v in r.people do v.score=0 v.feedback="" v.solved=false end
 phase(r,"Waiting","Practice alone or play with friends",0)
 if r.count>=2 then task.defer(run,r,false) end
end
for _,top in workspace.RiddlePark:GetChildren() do
 local cap=top:GetAttribute("Capacity")
 if not cap then continue end
 local r={cap=cap,people={},count=0,seats={},label=top.BillboardGui.Status,round=0}
 table.insert(rooms,r)
 phase(r,"Waiting","Practice alone or play with friends",0)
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
 send(r)
 if r.count>=2 and not r.busy then run(r,false) end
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
 if action~="guess" or r.phase~="Solve" or v.solved or round~=r.round or left<=0 or type(answer)~="string" or #answer>100 then return end
 local guess=normalize(answer)
 v.feedback="Try again"
 for _,a in r.q.answers do
 if guess~="" and normalize(a)==guess then
 local points=100+math.floor(25*left/times[r.q.level])
 v.score+=points v.solved=true v.feedback="Correct!  +"..points..(Data.solve(p,r.q) and "   📖 New page!" or "") break
 end end
 event:FireClient(p,r.phase,r.message,r.deadline,board(r),v.feedback,v.solved,r.round)
end)

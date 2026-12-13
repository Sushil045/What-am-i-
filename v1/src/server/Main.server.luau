local Players=game.Players
local E=require(game.ReplicatedStorage.Shared.Remotes)
local Match=require(script.Parent.TableMatch)
local tables=require(script.Parent.Map).build()
local matches,last={},{}
local function ghost(p,on)
 if not p.Character then return end
 for _,d in p.Character:GetDescendants() do
 if d:IsA("BasePart") or d:IsA("Decal") then
 local old=d:GetAttribute("BeforeGhost")
 if on and old==nil then d:SetAttribute("BeforeGhost",d.Transparency) d.Transparency=math.max(.6,d.Transparency)
 elseif not on and old~=nil then d.Transparency=old d:SetAttribute("BeforeGhost",nil) end
 end end
end
for _,v in workspace.GhostMap:GetDescendants() do
 if v.Name=="ShopPrompt" then v.Enabled=false end
 if v:IsA("TextLabel") then
 if v.Text:find("GHOST /") then v.Text="RIDDLE PARK"
 elseif v.Text:find("Don't Spell") then v.Text="Don't Overthink It!"
 elseif v.Text:find("SHOP") then v.Text="3 HEARTS" end end
end
for _,t in tables do
 local function lock(on)
 for _,s in t.seats do s.Disabled=on and not s.Occupant end end
 local function send(a)
 t.title.Text=a.question and ("Round "..a.round.." • "..a.level) or (#a.players.." / "..t.maxPlayers.." seated")
 t.letters.TextWrapped=true t.letters.TextScaled=true
 t.letters.Text=a.question or (a.phase=="MatchOver" and a.lastEvent or "Sit to play")
 t.status.Text=a.phase=="Waiting" and "Don't Overthink It!" or a.phase
 E.TableState:FireAllClients(t.id,a)
 end
 local m=Match.new(t.id,send,ghost,lock) matches[t.id]=m
 for _,s in t.seats do
 s:SetAttribute("RiddleTable",t.id)
 local old
 local prompt=s:FindFirstChildOfClass("ProximityPrompt")
 local function refresh() if prompt then prompt.Enabled=not s.Disabled and s.Occupant==nil end end
 if prompt then prompt.Triggered:Connect(function(p)
 local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
 if h and h.Health>0 and not h.SeatPart and h.RootPart and not s.Disabled and not s.Occupant and (h.RootPart.Position-s.Position).Magnitude<=prompt.MaxActivationDistance+3 then s:Sit(h) end end) end
 s:GetPropertyChangedSignal("Disabled"):Connect(refresh)
 s:GetPropertyChangedSignal("Occupant"):Connect(function()
 local p=s.Occupant and Players:GetPlayerFromCharacter(s.Occupant.Parent)
 if old and old~=p then m:leave(old) end
 if p and p~=old then m:join(p) end
 old=p refresh()
 end)
 end
 m:publish()
end
E.PickAnswer.OnServerEvent:Connect(function(p,id,n)
 local now=os.clock()
 if now-(last[p] or -1)<.2 then return end last[p]=now
 local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
 if type(id)=="number" and matches[id] and h and h.SeatPart and h.SeatPart:GetAttribute("RiddleTable")==id then matches[id]:pick(p,n) end
end)
Players.PlayerRemoving:Connect(function(p) last[p]=nil for _,m in matches do m:leave(p) end end)

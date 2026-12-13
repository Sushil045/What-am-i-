local me=game.Players.LocalPlayer
local E=require(game.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local gui=Instance.new("ScreenGui",me:WaitForChild("PlayerGui"))
gui.Name="Overthink" gui.ResetOnSpawn=false gui.Enabled=false
local service=game:GetService("GuiService")
local touch=service.TouchControlsEnabled
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
 service.TouchControlsEnabled=touch and not gui.Enabled
end)
local color=Color3.fromHex
local function make(parent,class,x,y,w,h,bg,txt)
 local v=Instance.new(class) v.Position=UDim2.fromScale(x,y) v.Size=UDim2.fromScale(w,h)
 v.BackgroundColor3=color(bg) v.BorderSizePixel=0
 Instance.new("UICorner",v).CornerRadius=UDim.new(0,10)
 if txt then
 v.Text=txt v.TextScaled=true v.TextWrapped=true v.Font=Enum.Font.FredokaOne v.TextColor3=color("FFFFFF")
 local limit=Instance.new("UITextSizeConstraint",v) limit.MaxTextSize=26
 end
 v.Parent=parent return v
end
local f=make(gui,"Frame",.5,.5,.96,.96,"FFBE35")
f.AnchorPoint=Vector2.new(.5,.5)
Instance.new("UISizeConstraint",f).MaxSize=Vector2.new(780,490)
local border=Instance.new("UIStroke",f) border.Thickness=4 border.Color=color("372038")
local g=Instance.new("UIGradient",f) g.Rotation=90 g.Color=ColorSequence.new(Color3.new(1,1,1),color("FF9148"))
local title=make(f,"TextLabel",.02,.02,.72,.105,"512C62","")
local leave=make(f,"TextButton",.76,.02,.22,.11,"A73150","Leave")
local question=make(f,"TextLabel",.02,.145,.96,.19,"312347","")
local bar=make(f,"Frame",.02,.344,.96,.022,"16AF91")
local note=make(f,"TextLabel",.02,.73,.96,.12,"493451","")
local roster=make(f,"TextLabel",.02,.865,.96,.115,"312347","")
local buttons,cache={},{}
local id,state,choice
local colors={"2662BF","8A40BC","146F80","B54B21"}
local letters={"A","B","C","D"}
local rays=Instance.new("Frame",f) rays.AnchorPoint=Vector2.new(.5,.5) rays.Position=UDim2.fromScale(.5,.55) rays.Size=UDim2.fromScale(.27,.29) rays.BackgroundTransparency=1
Instance.new("UIAspectRatioConstraint",rays)
for i=1,8 do local ray=make(rays,"Frame",.47,0,.06,1,"FFF6AB") ray.Rotation=i*22.5 ray.BackgroundTransparency=.45 end
local function draw(a)
 if not a then gui.Enabled=false return end
 local mine,names=nil,{}
 for _,p in a.players do
 if p.userId==me.UserId then mine=p end
 local mark=p.out and "👻" or string.rep("❤️",3-p.strikes)..string.rep("🩶",p.strikes)
 local pick=a.reveal and (letters[a.reveal.picks[p.userId]] or "–") or (p.locked and "✓" or "")
 table.insert(names,(p.out and '<font color="#B5ADBF">' or '')..p.name.." "..mark.." "..pick..(p.out and '</font>' or ''))
 end
 gui.Enabled=mine~=nil
 if not mine then return end
 if not state or state.round~=a.round or a.phase=="Waiting" or a.phase=="Countdown" then choice=nil end
 state=a roster.RichText=true roster.Text=table.concat(names,"    ")
 title.Text=a.level and ("Round "..a.round.."   •   "..string.upper(a.level)) or "Don't Overthink It!"
 question.Text=a.question or (a.phase=="MatchOver" and a.lastEvent or a.phase=="Countdown" and "Get ready!" or "Waiting for another player")
 note.Text=a.reveal and a.reveal.explanation or (mine.out and "Watching as a ghost" or mine.locked and "Answer locked!" or a.lastEvent or "Three hearts • Last player standing wins")
 rays.Visible=a.choices~=nil or a.phase=="MatchOver"
 if not a.choices then
 question.Position=UDim2.fromScale(.02,.33)
 question.Size=UDim2.fromScale(.96,.27)
 question.ZIndex=3
 else
 question.Position=UDim2.fromScale(.02,.145)
 question.Size=UDim2.fromScale(.96,.19)
 question.ZIndex=1
 end
 for i,b in buttons do
 b.Visible=a.choices~=nil
 if b.Visible then
 b.Text=letters[i]..".  "..a.choices[i]
 b.Active=a.phase=="Question" and not mine.out and not mine.locked
 b.BackgroundColor3=color(a.reveal and (a.reveal.correct==i and "14854E" or a.reveal.picks[me.UserId]==i and "C4263F" or "625672") or (mine.locked and choice~=i or mine.out) and "625672" or colors[i])
 b.UIStroke.Thickness=choice==i and 4 or 1
 b.Text=choice==i and "✓ "..b.Text or b.Text
 end end
end
for i=1,4 do
 local b=make(f,"TextButton",.02+(i-1)%2*.49,.38+math.floor((i-1)/2)*.173,.47,.16,colors[i],"")
 Instance.new("UISizeConstraint",b).MinSize=Vector2.new(0,44)
 local edge=Instance.new("UIStroke",b) edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border edge.Color=color("FFF5BD")
 buttons[i]=b
 b.Activated:Connect(function() if b.Active and id and state.phase=="Question" then choice=i for _,other in buttons do other.Active=false end E.PickAnswer:FireServer(id,i) end end)
end
local function watch(c)
 local h=c:WaitForChild("Humanoid")
 local function update()
 id=h.SeatPart and h.SeatPart:GetAttribute("RiddleTable") state=nil choice=nil draw(cache[id])
 end h:GetPropertyChangedSignal("SeatPart"):Connect(update) update()
end
leave.Activated:Connect(function() if me.Character then me.Character.Humanoid.Sit=false end end)
E.TableState.OnClientEvent:Connect(function(k,a) cache[k]=a if k==id then draw(a) end end)
me.CharacterAdded:Connect(watch) if me.Character then task.spawn(watch,me.Character) end
while gui.Parent do
 if gui.Enabled and state then
 local remain=math.max(0,state.deadline-workspace:GetServerTimeNow())
 bar.Size=UDim2.fromScale(.96*math.clamp(remain/math.max(1,state.duration),0,1),.022)
 if state.phase=="Reveal" then title.Text=state.lastEvent elseif state.phase=="MatchOver" then title.Text="Match over" elseif state.duration>0 then title.Text=(state.level and ("Round "..state.round.." • "..state.level) or state.phase).."   "..math.ceil(remain).."s" end
 if rays.Visible and not game.GuiService.ReducedMotionEnabled then rays.Rotation+=1 end
 end task.wait(.06)
end

local p=game.Players.LocalPlayer
local event=game.ReplicatedStorage:WaitForChild("RiddleEvent")
local gui=Instance.new("ScreenGui",p:WaitForChild("PlayerGui"))
gui.Name="WhatAmI" gui.ResetOnSpawn=false
local function box(parent,class,x,y,w,h,color,txt,size)
 local b=Instance.new(class)
 b.Position=UDim2.fromScale(x,y) b.Size=UDim2.fromScale(w,h)
 b.BackgroundColor3=Color3.fromHex(color) b.BorderSizePixel=0
 if class~="Frame" then
 b.Text=txt b.TextColor3=Color3.new(1,1,1) b.TextScaled=true b.TextWrapped=true b.Font=Enum.Font.GothamBold
 local c=Instance.new("UITextSizeConstraint",b) c.MaxTextSize=size or 22
 end
 Instance.new("UICorner",b).CornerRadius=UDim.new(0,12)
 b.Parent=parent return b
end
local hud=require(script.Parent:WaitForChild("HudBar"))
local guide=hud.tile("▶","Play",0,Color3.fromRGB(28,181,119))
guide.Activated:Connect(function() event:FireServer("quick") end)
local help=hud.tile("rbxassetid://74734477549926","Rules",1,Color3.fromRGB(94,117,239))
local sheet,show=hud.window("RiddleHelp","How to play",460,330)
local pages={"Choose a table or press Play. Sit alone for practice or invite friends to compete.","Read the clue and type your answer privately. Try again until time runs out.","Solve 10 riddles. Each is worth 100 points plus up to 25 for speed. Highest score wins!"}
local page=1
local body=box(sheet,"TextLabel",0,0,1,0,"283961",pages[1],22)
body.Size=UDim2.new(1,-32,0,128) body.LayoutOrder=2
local pad=Instance.new("UIPadding",body)
pad.PaddingLeft=UDim.new(0,12) pad.PaddingRight=UDim.new(0,12)
local nextPage=box(sheet,"TextButton",0,0,1,0,"087B70","Next")
nextPage.Size=UDim2.new(1,-32,0,52) nextPage.LayoutOrder=3
local function start()
 page=1 body.Text=pages[1] nextPage.Text="Next" show(true)
end
help.Activated:Connect(start)
nextPage.Activated:Connect(function()
 if page==3 then game.ReplicatedStorage.Remotes.FinishTutorial:FireServer() show(false) return end
 page+=1 body.Text=pages[page] nextPage.Text=page==3 and "Got it" or "Next"
end)
task.delay(2,function()
 if p:GetAttribute("TutorialDone")==false and p.Character and not p.Character.Humanoid.SeatPart then start() end
end)
local f=box(gui,"Frame",.5,.5,.94,.87,"162344")
f.AnchorPoint=Vector2.new(.5,.5) f.Visible=false
Instance.new("UISizeConstraint",f).MaxSize=Vector2.new(640,410)
local title=box(f,"TextLabel",.04,.04,.5,.1,"162344","WHAT AM I?")
title.TextColor3=Color3.fromHex("FFDC74")
local timer=box(f,"TextLabel",.56,.04,.16,.1,"364770","")
local leave=box(f,"TextButton",.75,.04,.21,.1,"A53659","Leave",17)
local clue=box(f,"TextLabel",.04,.18,.92,.31,"283961","",25)
local input=box(f,"TextBox",.04,.53,.63,.15,"F1F4FF","")
input.TextColor3=Color3.fromHex("172544") input.PlaceholderText="Type your answer" input.ClearTextOnFocus=false
local submit=box(f,"TextButton",.69,.53,.27,.15,"087B70","Submit")
local practice=box(f,"TextButton",.22,.53,.56,.15,"087B70","Solo practice")
local feedback=box(f,"TextLabel",.04,.7,.92,.09,"162344","",17)
local scores=box(f,"TextLabel",.04,.81,.92,.15,"283961","",17)
local guiService=game:GetService("GuiService")
local touchWasEnabled=guiService.TouchControlsEnabled
local function syncControls()
 local coins=p.PlayerGui:FindFirstChild("Coins")
 if coins then coins.Enabled=not f.Visible end
 guiService.TouchControlsEnabled=touchWasEnabled and not f.Visible
end
f:GetPropertyChangedSignal("Visible"):Connect(syncControls)
p.PlayerGui.ChildAdded:Connect(function(child) if child.Name=="Coins" then syncControls() end end)
local deadline,current,previous=0
local function guess()
 if input.Visible and input.Text~="" then event:FireServer("guess",input.Text,current) input.Text="" end
end
submit.Activated:Connect(guess)
input.FocusLost:Connect(function(enter) if enter then guess() end end)
practice.Activated:Connect(function() event:FireServer("practice") end)
leave.Activated:Connect(function() event:FireServer("leave") end)
event.OnClientEvent:Connect(function(state,msg,finish,points,note,solved,round)
 f.Visible=state~="Lobby"
 if not f.Visible then return end
 show(false)
 if current~=round or previous~=state then input.Text="" end
 previous=state current=round deadline=finish
 title.Text=string.upper(state) clue.Text=msg scores.Text=points feedback.Text=note or ""
 input.Visible=state=="Solve" and not solved submit.Visible=input.Visible practice.Visible=state=="Waiting"
end)
while gui.Parent do
 if f.Visible then timer.Text=deadline>0 and math.max(0,math.ceil(deadline-workspace:GetServerTimeNow())).."s" or "—" end
 task.wait(.25)
end

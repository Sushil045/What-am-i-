local p=game.Players.LocalPlayer
local event=game.ReplicatedStorage:WaitForChild("RiddleEvent")
local gui=Instance.new("ScreenGui",p:WaitForChild("PlayerGui"))
gui.Name="WhatAmI" gui.ResetOnSpawn=false
local function box(parent,class,x,y,w,h,color,txt,size)
 local b=Instance.new(class)
 b.Position=UDim2.fromScale(x,y) b.Size=UDim2.fromScale(w,h)
 b.BackgroundColor3=Color3.fromHex(color) b.BorderSizePixel=0
 if class~="Frame" then
 b.Text=txt b.TextColor3=Color3.new(1,1,1) b.TextScaled=true b.TextWrapped=true b.Font=Enum.Font.FredokaOne
 local c=Instance.new("UITextSizeConstraint",b) c.MaxTextSize=size or 22
 end
 Instance.new("UICorner",b).CornerRadius=UDim.new(0,12)
 b.Parent=parent return b
end
-- Textured cartoon style: the art is 9-slice images (panel, 3D buttons, frosty card and rows, night pill) designed
-- in Figma ("What Am I? - Match UI") and rendered by tools/render_ui.py. Corners keep their shape at any size.
local INK=Color3.fromHex("1A2238")
local ART={ -- id, slice centre in image pixels, corner scale
 panel={80753834060541,Rect.new(50,50,590,370),.5},
 card={137385198496141,Rect.new(36,36,524,124),.5},
 row={102710651415507,Rect.new(30,30,430,54),.45},
 rowGold={123626224867418,Rect.new(30,30,430,54),.45},
 pill={126984243727707,Rect.new(44,41,156,43),.45},
 green={127391446666194,Rect.new(34,30,246,64),.45},
 gold={76298388458846,Rect.new(34,30,246,64),.45},
 grey={76123943970394,Rect.new(34,30,246,64),.45},
 red={119299745909636,Rect.new(34,30,246,64),.45},
}
local BUTTON={["2dbe4b"]="green",ffb81f="gold",["9aa3b5"]="grey",e23b3b="red"} -- BackgroundColor3 -> art
local function skin(o,key)
 local a=ART[key]
 local s=Instance.new("ImageLabel")
 s.Name="Skin" s.BackgroundTransparency=1 s.Size=UDim2.fromScale(1,1) s.ZIndex=0
 s.Image="rbxassetid://"..a[1] s.ScaleType=Enum.ScaleType.Slice s.SliceCenter=a[2] s.SliceScale=a[3]
 s.Parent=o return s
end
-- a TextLabel's own text draws under its children, so its art goes behind it as a sibling
local function backed(o,key)
 local s=skin(o.Parent,key) s.Name="Back" s.Position=o.Position s.Size=o.Size s.AnchorPoint=o.AnchorPoint
 o.BackgroundTransparency=1 return o
end
local function inked(t,th)
 t.Font=Enum.Font.FredokaOne
 local s=Instance.new("UIStroke") s.ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual s.Color=INK s.Thickness=th or 2.5 s.Parent=t return t
end
local function plain(t) t.BackgroundTransparency=1 return t end
-- Turns a box() button into a textured 3D one. Its BackgroundColor3 and Text still drive the look (paint() and
-- the round code set them): the colour picks the art, the text is mirrored onto an outlined label.
local function chunky(b)
 local size=b:FindFirstChildOfClass("UITextSizeConstraint")
 b.BackgroundTransparency=1 b.TextTransparency=1 b.AutoButtonColor=false
 local face=Instance.new("ImageLabel") face.Name="Face" face.BackgroundTransparency=1 face.Size=UDim2.fromScale(1,1)
 face.ScaleType=Enum.ScaleType.Slice face.Parent=b
 local label=inked(plain(Instance.new("TextLabel")),2.5)
 label.Size=UDim2.new(1,-20,.88,-8) label.Position=UDim2.fromOffset(10,3)
 label.TextScaled=true label.TextWrapped=true label.TextColor3=Color3.new(1,1,1) label.Parent=face
 Instance.new("UITextSizeConstraint",label).MaxTextSize=size and size.MaxTextSize or 22
 local function sync()
  local a=ART[BUTTON[b.BackgroundColor3:ToHex():lower()] or "green"]
  face.Image="rbxassetid://"..a[1] face.SliceCenter=a[2] face.SliceScale=a[3] label.Text=b.Text
 end
 b:GetPropertyChangedSignal("BackgroundColor3"):Connect(sync) b:GetPropertyChangedSignal("Text"):Connect(sync) sync()
 local function press(down) face.Position=UDim2.fromOffset(0,down and 3 or 0) end
 b.MouseButton1Down:Connect(function() press(true) end)
 b.MouseButton1Up:Connect(function() press(false) end)
 b.MouseLeave:Connect(function() press(false) end)
 return b
end
local function panel(o) o.BackgroundTransparency=1 skin(o,"panel").ZIndex=-1 return o end -- under backed() art
local hud=require(script.Parent:WaitForChild("HudBar"))
local guide=hud.tile("▶","Play",0,Color3.fromRGB(28,181,119))
guide.Activated:Connect(function() event:FireServer("quick") end)
local help=hud.tile("❓","Rules",1,Color3.fromRGB(94,117,239))
local sheet,show=hud.window("RiddleHelp","How to play",460,330)
local pages={"Choose a table or press Play. Practice alone, invite friends, or wait 20 seconds and bots (🤖) join you.","Each riddle shows 3 right answers of different rarity and 1 trap that breaks a clue. Pick the rarest right one. One pick per riddle!","Common 100, Rare 150, Epic 250, Legendary 400, plus up to 25 for speed. The trap scores 0. After 10 riddles the highest score wins!"}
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
local f=panel(box(gui,"Frame",.5,.5,.94,.87,"162344"))
f.AnchorPoint=Vector2.new(.5,.5) f.Visible=false
Instance.new("UISizeConstraint",f).MaxSize=Vector2.new(640,410)
local title=inked(plain(box(f,"TextLabel",.04,.03,.5,.12,"162344","WHAT AM I?",30)),3.5)
local timer=backed(inked(box(f,"TextLabel",.56,.04,.16,.1,"1A2238","",22),2),"pill")
timer.TextColor3=Color3.fromHex("FFE27A")
local leave=chunky(box(f,"TextButton",.75,.035,.21,.115,"E23B3B","Leave",20))
local clue=box(f,"TextLabel",.04,.17,.92,.33,"EEF8FF","",28) -- the question on top: a frosty card, dark text
clue.Font=Enum.Font.FredokaOne clue.TextColor3=INK backed(clue,"card")
local cluePad=Instance.new("UIPadding",clue) cluePad.PaddingLeft=UDim.new(0,14) cluePad.PaddingRight=UDim.new(0,14)
local options={} -- the 4 answers under it, in a 2x2 grid
for i=1,4 do options[i]=chunky(box(f,"TextButton",i%2==1 and .04 or .51,i<=2 and .535 or .7,.45,.145,"2DBE4B","",24)) end
local practice=chunky(box(f,"TextButton",.22,.58,.56,.15,"2DBE4B","Solo practice",26))
local feedback=inked(plain(box(f,"TextLabel",.04,.865,.92,.1,"162344","",22)),2.5)
-- 🏆 Points table on the left: highest first. Rows slide to their new place when the order changes, a new
-- score counts up and pops, and your own row is gold.
local TweenService=game:GetService("TweenService")
local SLIDE=TweenInfo.new(.5,Enum.EasingStyle.Quint,Enum.EasingDirection.Out)
local ROW,TOP=46,54 -- pixels: row step and header height
local board=panel(box(gui,"Frame",0,.5,0,0,"162344"))
board.AnchorPoint=Vector2.new(0,.5) board.Position=UDim2.new(0,14,.5,0) board.Size=UDim2.fromOffset(250,TOP) board.Visible=false
board.ClipsDescendants=true
local boardScale=Instance.new("UIScale",board)
local cup=Instance.new("ImageLabel") cup.BackgroundTransparency=1 cup.Image="rbxassetid://138074776873949"
cup.Position=UDim2.fromOffset(12,6) cup.Size=UDim2.fromOffset(40,40) cup.Parent=board
local head=inked(plain(box(board,"TextLabel",0,0,0,0,"162344","Points",26)),3)
head.Position=UDim2.fromOffset(56,8) head.Size=UDim2.new(1,-68,0,38) head.TextXAlignment=Enum.TextXAlignment.Left
local rows={} -- [id] = {frame, rank, name, score, value (NumberValue)}
local MEDAL={"🥇","🥈","🥉"}
local function newRow(id)
 local r={}
 local me=id==p.UserId
 r.frame=box(board,"Frame",0,0,0,0,"EEF8FF") -- your row is gold, the rest frosty white
 r.frame.Size=UDim2.new(1,-20,0,ROW-6) r.frame.BackgroundTransparency=1 skin(r.frame,me and "rowGold" or "row")
 r.rank=plain(box(r.frame,"TextLabel",.02,.1,.16,.8,"283961","",22)) r.rank.TextColor3=INK -- #4 and below: dark on the light row
 r.name=plain(box(r.frame,"TextLabel",.19,.12,.53,.76,"283961","",19)) r.name.TextXAlignment=Enum.TextXAlignment.Left r.name.TextColor3=INK
 r.score=inked(plain(box(r.frame,"TextLabel",.71,.1,.26,.8,"283961","0",22)),2) r.score.TextXAlignment=Enum.TextXAlignment.Right
 r.pop=Instance.new("UIScale",r.score)
 r.value=Instance.new("NumberValue")
 r.value.Changed:Connect(function(v) r.score.Text=tostring(math.floor(v+.5)) end)
 rows[id]=r
 return r
end
local function showTable(list)
 board.Visible=list~=nil and #list>0
 local seen={}
 for i,e in list or {} do
  local r=rows[e[3]] local fresh=r==nil
  r=r or newRow(e[3])
  seen[e[3]]=true
  r.name.Text=e[1] r.rank.Text=MEDAL[i] or "#"..i
  local target=UDim2.fromOffset(10,TOP+(i-1)*ROW)
  if fresh then r.frame.Position=target-UDim2.fromOffset(280,0) end -- new rows slide in from the left
  TweenService:Create(r.frame,SLIDE,{Position=target}):Play()
  if r.value.Value~=e[2] then
   TweenService:Create(r.value,TweenInfo.new(.8,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Value=e[2]}):Play()
   if not fresh then
    r.pop.Scale=1.35
    TweenService:Create(r.pop,TweenInfo.new(.4,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
   end
  end
 end
 for id,r in rows do
  if not seen[id] then rows[id]=nil r.frame:Destroy() r.value:Destroy() end
 end
 TweenService:Create(board,SLIDE,{Size=UDim2.fromOffset(250,TOP+#(list or {})*ROW+6)}):Play()
end
-- On narrow screens the panel moves right so the points table never covers it.
local function fit()
 local view=workspace.CurrentCamera.ViewportSize
 boardScale.Scale=math.clamp(view.Y/620,.6,1)
 local wide=view.X-2*(14+250*boardScale.Scale)>=640
 f.Position=wide and UDim2.fromScale(.5,.5) or UDim2.new(.5,(14+250*boardScale.Scale)/2,.5,0)
 f.Size=wide and UDim2.fromScale(.94,.87) or UDim2.new(.94,-(14+250*boardScale.Scale),.87,0)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()
local guiService=game:GetService("GuiService")
local touchWasEnabled=guiService.TouchControlsEnabled
local function syncControls()
 local coins=p.PlayerGui:FindFirstChild("Coins")
 if coins then coins.Enabled=not f.Visible end
 guiService.TouchControlsEnabled=touchWasEnabled and not f.Visible
end
f:GetPropertyChangedSignal("Visible"):Connect(syncControls)
p.PlayerGui.ChildAdded:Connect(function(child) if child.Name=="Coins" then syncControls() end end)
local deadline,current,previous,picked=0
local function paint(solved)
 for i,b in options do
  b.AutoButtonColor=not solved
  b.BackgroundColor3=Color3.fromHex(not solved and "2DBE4B" or i==picked and "FFB81F" or "9AA3B5") -- green, gold pick, grey
 end
end
for i,b in options do
 b.Activated:Connect(function()
  if picked then return end
  picked=i paint(true) event:FireServer("pick",i,current)
 end)
end
practice.Activated:Connect(function() event:FireServer("practice") end)
leave.Activated:Connect(function() event:FireServer("leave") end)
event.OnClientEvent:Connect(function(state,msg,finish,points,note,solved,round,texts,list)
 f.Visible=state~="Lobby"
 if not f.Visible then showTable(nil) return end
 show(false)
 if current~=round or previous~=state then picked=nil end
 previous=state current=round deadline=finish
 title.Text=string.upper(state) clue.Text=msg feedback.Text=note or ""
 showTable(list)
 for i,b in options do b.Visible=texts~=nil b.Text=texts and texts[i] or "" end
 paint(solved or picked~=nil) practice.Visible=state=="Waiting"
end)
while gui.Parent do
 if f.Visible then timer.Text=deadline>0 and math.max(0,math.ceil(deadline-workspace:GetServerTimeNow())).."s" or "—" end
 task.wait(.25)
end

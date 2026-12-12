local park=Instance.new("Model",workspace)
park.Name="RiddlePark"
local V=Vector3.new
local function part(name,pos,size,color,shape)
 local p=Instance.new("Part")
 p.Name=name p.Anchored=true p.Size=size p.Position=pos p.Color=Color3.fromHex(color)
 p.Material=Enum.Material.SmoothPlastic p.CanTouch=false p.CastShadow=false
 if shape then p.Shape=Enum.PartType[shape] end
 p.Parent=park return p
end
local function disc(pos,d,h,c)
 local p=part("Ring",pos,V(h,d,d),c,"Cylinder")
 p.Orientation=V(0,0,90) return p
end
local function sign(p,title,offset)
 local b=Instance.new("BillboardGui",p)
 b.Size=UDim2.fromOffset(152,46) b.StudsOffset=V(0,offset,0) b.MaxDistance=46
 local l=Instance.new("TextLabel",b) l.Size=UDim2.fromScale(1,1) l.BackgroundColor3=Color3.fromHex("192544") l.TextColor3=Color3.new(1,1,1) l.TextSize=16 l.Font=Enum.Font.GothamBold l.Text=title l.Name="Status"
 Instance.new("UICorner",l) return l
end
part("Lawn",V(0,-.55,0),V(118,1,118),"83CF92")
for _,axis in {0,90} do
 part("Path",V(0,axis/9000,0),V(10,.12,112),"FFE2AC").Orientation=V(0,axis,0)
end
disc(V(0,.1,0),25,.2,"FFF2CC")
disc(V(0,.55,0),14,1,"32466B")
disc(V(0,1.1,0),13,.2,"55DCE7")
disc(V(0,2,0),4,2,"FFF0CB")
local gem=part("Mystery",V(0,6,0),V(5,5,5),"7451CC")
gem.Orientation=V(0,20,0)
for _,face in {"Front","Back","Left","Right"} do
 local g=Instance.new("SurfaceGui",gem) g.Face=Enum.NormalId[face]
 local t=Instance.new("TextLabel",g) t.Size=UDim2.fromScale(1,1) t.BackgroundTransparency=1 t.Text="?" t.TextScaled=true t.Font=Enum.Font.FredokaOne t.TextColor3=Color3.fromHex("FFDF68")
end
sign(gem,"WHAT AM I?",4)
for i,c in {"34AFA2","EE775A","7860D7","DB548D"} do
 local x=i%2==1 and -1 or 1 local z=i<=2 and 1 or -1
 local n=({2,3,4,8})[i]
 for j=1,2 do
 local center=V(x*(j==1 and 16 or 38),0,z*(j==1 and 31 or 16))
 disc(center+V(0,.08,0),21,.2,"FFEDCD")
 disc(center+V(0,1.45,0),3,2.7,"483345")
 local top=disc(center+V(0,3,0),n==8 and 11 or 8,.65,c)
 top.Name="Desk"..((i-1)*2+j) top:SetAttribute("Capacity",n)
 sign(top,n.." PLAYERS\n0 / "..n,4)
 for k=1,n do
 local pos=center+V(math.sin(k*math.pi*2/n),0,math.cos(k*math.pi*2/n))*(n==8 and 7.6 or 6)
 local s=Instance.new("Seat") s.Name="Chair" s.Anchored=true s.Size=V(3,.6,3) s.Color=top.Color s.CFrame=CFrame.lookAt(pos,center)+V(0,1.7,0) s.Parent=top
 part("Base",pos+V(0,.85,0),V(2,1.4,2),"543F57")
 local q=Instance.new("ProximityPrompt",s) q.ActionText="Sit" q.ObjectText=n.." players" q.MaxActivationDistance=6 q.RequiresLineOfSight=false
 end end
 for k=-3,3 do
 local pos=V(54*x,0,k*15)
 if z==1 then pos=V(k*15,0,54*x) end
 part("Hedge",pos+V(0,1.5,0),z==1 and V(15,3,3) or V(3,3,15),"419870")
 if k%2~=0 then
 disc(pos+V(0,4,0),2,8,"855646")
 part("Crown",pos+V(0,10,0),V(10,12,10),k>0 and "58B76D" or "349976","Ball")
 end end end
workspace.SpawnLocation.CFrame=CFrame.new(0,.6,43)
workspace.SpawnLocation.Transparency=1 workspace.SpawnLocation.Duration=0
workspace.Baseplate.Color=Color3.fromHex("83CF92")
workspace.CurrentCamera.CFrame=CFrame.lookAt(V(0,56,80),V(0,0,4))
return #park:GetDescendants()

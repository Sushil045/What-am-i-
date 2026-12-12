local park=workspace.RiddlePark
local V=Vector3.new
local C=CFrame.new
local A=CFrame.Angles
local function prop(name,cf,size,color,shape)
 local p=Instance.new("Part") p.Name=name p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false p.Size=size p.CFrame=cf p.Color=Color3.fromHex(color) p.Material=Enum.Material.SmoothPlastic
 if shape then p.Shape=Enum.PartType[shape] end p.Parent=park return p
end
park.Mystery:Destroy()
local rng=Random.new(154)
for _,p in park:GetChildren() do
 if p.Name=="Crown" then
 local center=p.Position
 p.Color=Color3.fromHex("339576")
 for k=1,5 do
 local a=k*1.257
 prop("Leaves",C(center+V(math.sin(a)*4,k%2*3,math.cos(a)*4)),V(9,9,9),({"66C55A","A3D655","49AD74"})[k%3+1],"Ball")
 end
 prop("Leaves",C(center+V(0,6,0)),V(11,9,10),"A2D957","Ball")
 elseif p:GetAttribute("Capacity") then
 local color=p.Color
 local n=p:GetAttribute("Capacity")
 local radius=n==8 and 11 or 8
 prop("Gilt edge",C(p.Position-V(0,.35,0))*A(0,0,math.pi/2),V(.23,radius+.12,radius+.12),"FFC05C","Cylinder")
 for _,s in p:GetChildren() do if s:IsA("Seat") then
 local back=prop("Petal",s.CFrame*C(0,1.15,1.35)*A(-.15,0,0),V(3.3,3.8,.65),"FFFFFF","Ball") back.Color=color
 prop("Button",s.CFrame*C(0,1.9,1.86),V(.55,.55,.3),"FFDB77","Ball")
 end end
 end
end
for i,name in {"Frog","Fox","Bunny","Dragon","Butterfly"} do
 local m=park[name] local cf=m:GetBoundingBox()
 m:PivotTo(cf*A(0,math.pi,0)*cf:ToObjectSpace(m:GetPivot()))
 if i<5 then
 for j=1,3 do
 prop("Story volume",C(cf.X,j*.65-.25,cf.Z)*A(0,.3*j,0),V(11,.65,9),({"7357BC","FFB542","E26575"})[j])
 end
 m:PivotTo(m:GetPivot()+V(0,2,0))
 end end
for _,side in {-1,1} do
 local hinge=C(0,3.2,0)*A(.36,0,0)
 for j=0,5 do
 local cf=hinge*A(0,0,side*(.12+j*.045))*C(side*4,j*.12,0)
 prop("Page",cf,V(j==0 and 8.6 or 8,j==0 and .5 or .14,j==0 and 10.6 or 10),j==0 and "633B9F" or j%2==0 and "F0C985" or "FFF1C8")
 if j==5 then
 for k=1,6 do prop("Ink",cf*C(0,.09,k-3.5),V(k%3==0 and 4 or 5.7,.04,.16),"AD704E") end
 end end
 for j=1,14 do
 local x=side*rng:NextNumber(2,10)
 local s=rng:NextNumber(.14,.43)
 local spark=prop("Stardust",C(x,rng:NextNumber(6,15),rng:NextNumber(-2,2))*A(.2,.3,.78),V(s,s,.12),"FFDB62")
 spark.Material=Enum.Material.Neon
 end end
for i=1,32 do
 local a=i*math.pi/16 local h=rng:NextNumber(20,54)
 prop("Hills",C(math.sin(a)*91,-3,math.cos(a)*91),V(44,h,43),({"77BC96","60AD99","8ACA87"})[i%3+1],"Ball")
end
local root=prop("Title",C(0,16,0),V(.1,.1,.1),"FFFFFF") root.Transparency=1
local b=Instance.new("BillboardGui",root) b.Size=UDim2.fromOffset(265,65) b.MaxDistance=85
local l=Instance.new("TextLabel",b) l.Size=UDim2.fromScale(1,1) l.BackgroundTransparency=1 l.Font=Enum.Font.FredokaOne l.Text="What Am I?" l.TextColor3=Color3.fromHex("FFDF68") l.TextScaled=true
local stroke=Instance.new("UIStroke",l) stroke.Color=Color3.fromHex("302457") stroke.Thickness=3
workspace.CurrentCamera.CFrame=CFrame.lookAt(V(0,11,45),V(0,6,0))
return #park:GetDescendants()

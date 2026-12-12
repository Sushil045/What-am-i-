local park=workspace.RiddlePark
for _,p in park:GetChildren() do
 if p.Name=="Peak" then
 if p.Position.Y>0 then p:Destroy() else
 local h=p.Size.X
 local face=CFrame.lookAt(p.Position,Vector3.zero)
 for _,side in {-1,1} do
 for j=1,2 do
 local w=j==1 and h*.73 or h*.21
 local m=Instance.new("WedgePart") m.Name="Alpine" m.Anchored=true m.CanCollide=false m.CanTouch=false m.CastShadow=false m.Material=Enum.Material.SmoothPlastic
 m.Size=Vector3.new(j==1 and 20 or 21,w,w)
 m.CFrame=face*CFrame.new(side*w/2,j==1 and h*.34 or h*.605,0)*CFrame.Angles(0,-side*math.pi/2,0)
 m.Color=j==1 and p.Color or Color3.fromHex("F4FAFF") m.Parent=park
 end end p:Destroy() end
 elseif p.Name=="Orchard" and math.abs(p.Position.X)>23 and math.abs(p.Position.X)<35 and math.abs(p.Position.Z)>37 and math.abs(p.Position.Z)<50 then p.Position=p.Position+Vector3.new(0,0,math.sign(p.Position.Z)*13) end end
workspace.CurrentCamera.CFrame=CFrame.lookAt(Vector3.new(0,14,49),Vector3.new(0,5,0))
return #park:GetDescendants()


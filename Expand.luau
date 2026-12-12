do
local park=workspace.RiddlePark
assert(not park:GetAttribute("Expanded"))
local V=Vector3.new
local function spread(v,k) return V(v.X*k,0,v.Z*k) end
local desks={}
for _,p in park:GetChildren() do if p:GetAttribute("Capacity") then desks[p]=p.Position end end
local i=0 local delta
for _,p in park:GetChildren() do
if p:IsA("Model") then
 if p.Name~="Butterfly" then p:PivotTo(p:GetPivot()+spread(p:GetBoundingBox().Position,.56)) end
elseif p:IsA("BasePart") then
local v=p.Position
if desks[p] or p.Name=="Base" or p.Name=="Button" or p.Name=="Petal" or (p.Name=="Ring" and math.abs(v.X)>9) then
 for d,pos in desks do if (v-pos).Magnitude<11 then
 local offset=spread(pos,.43)
 p.Position+=offset
 if desks[p] then
 p.BillboardGui.MaxDistance=34
 for _,s in p:GetChildren() do if s:IsA("Seat") then s.Position+=offset end end end
 break end end
elseif p.Name=="Story volume" then p.Position+=spread(v,.56)
elseif p.Name=="Orchard" then
 i+=1
 if i%2==1 then delta=spread(v,math.max(math.abs(v.X),math.abs(v.Z))<24 and .55 or .43) end
 p.Position+=delta
elseif p.Name=="Hedge" then p.Position+=spread(v,.44) p.Size=V(p.Size.X>10 and 21.6 or 3,3,p.Size.Z>10 and 21.6 or 3)
elseif p.Name=="Hills" then p.Position+=spread(v,.31)
elseif p.Name=="Path" then p.Size=V(8,.2,155)
end end end
for _,pos in desks do
local dest=pos*1.43*V(1,0,1)
local path=park.Path:Clone() path.Size=V(4,.2,dest.Magnitude)
path.CFrame=CFrame.lookAt(dest/2,dest)+V(0,.19,0) path.Parent=park
end
workspace.SpawnLocation.Position=V(0,.6,59)
workspace.CurrentCamera.CFrame=CFrame.lookAt(V(0,23,70),V(0,4,0))
park:SetAttribute("Expanded",true)

end
do
local park=workspace.RiddlePark
local V=Vector3.new
local trees={}
local spots={}
for k=0,3 do for j=-2,2 do table.insert(spots,CFrame.Angles(0,k*math.pi/2,0)*V(j*28,0,92)) end end
for _,x in {-1,1} do for _,z in {-1,1} do table.insert(spots,V(25*x,0,22*z)) end end
for _,p in park:GetChildren() do
if p.Name=="Orchard" then table.insert(trees,p)
elseif p.Name=="Gilt edge" then p.Position=V(p.Position.X*1.43,2.565,p.Position.Z*1.43)
elseif p.Name=="Story volume" then p.Position+=V(0,.125,0)
elseif p.Name=="Path" and p.Size.X==4 then
local len=p.Size.Z p.Size=V(4,.2,len-22.8) p.CFrame*=CFrame.new(0,0,-1)
elseif p.Name=="Hills" then p.Position*=V(1.16,1,1.16)
elseif p.Name=="Button" then p.Size=V(.55,.55,.55)
end end
for i=1,#trees,2 do
local a,b=trees[i],trees[i+1]
local spot=spots[(i+1)/2]
if spot then
local shift=spot-a.Position*V(1,0,1)
a.Position+=shift b.Position+=shift a:SetAttribute("Wind",true)
else a:Destroy() b:Destroy() end end
for _,v in workspace.SpawnLocation:GetChildren() do if v:IsA("Decal") then v.Transparency=1 end end
park.Butterfly:PivotTo(park.Butterfly:GetPivot()+V(0,1,0))

end
do
local list={}
for _,p in workspace.RiddlePark:GetChildren() do if p.Name=="Orchard" then table.insert(list,p) end end
for i=1,#list,2 do
local a,b=list[i],list[i+1]
local origin=a.Position*Vector3.new(1,0,1)
local target=origin.Magnitude<50 and 13 or 19
local ratio=target/(a.Position.Y+a.Size.Y/2)
for _,p in {a,b} do p.Position=origin+(p.Position-origin)*ratio p.Size*=ratio end end
end
for _,p in workspace.RiddlePark:GetChildren() do if p.Name=="Button" then p:Destroy() elseif p:IsA("Model") then p.ModelStreamingMode=Enum.ModelStreamingMode.Persistent end end

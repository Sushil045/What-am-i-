local info={}
for i,id in {72630522499763,81447205416344,116947260883254,111227433554917,125308057625611} do
local ok,m=pcall(function() return game:GetService("InsertService"):LoadAsset(id) end)
if ok then
for _,d in m:GetDescendants() do
if d:IsA("LuaSourceContainer") then d:Destroy() elseif d:IsA("BasePart") then d.Anchored=true d.CanCollide=false d.CanTouch=false d.CanQuery=false d.CastShadow=false end end
m.Name=({"Frog","Fox","Bunny","Dragon","Butterfly"})[i]
local pos=({Vector3.new(-38,0,35),Vector3.new(38,0,35),Vector3.new(-38,0,-35),Vector3.new(38,0,-35),Vector3.new(0,7,0)})[i]
m:ScaleTo((i==5 and 6 or 9)/m:GetExtentsSize().Y)
local cf,size=m:GetBoundingBox()
m:PivotTo(CFrame.lookAt(pos+Vector3.yAxis*size.Y/2,Vector3.new(0,pos.Y+size.Y/2,44))*cf:ToObjectSpace(m:GetPivot()))
m.Parent=workspace.RiddlePark
table.insert(info,m.Name..#m:GetDescendants())
else table.insert(info,tostring(m)) end end return table.concat(info,",")

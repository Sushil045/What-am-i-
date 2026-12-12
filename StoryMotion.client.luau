local park=workspace:WaitForChild("RiddlePark")
for _,name in {"Frog","Fox","Bunny","Butterfly","Dragon"} do park:WaitForChild(name,5) end
local sin=math.sin
local rot=CFrame.Angles
local rest={}
local actors,trees,glints={},{},{}
for _,m in park:GetChildren() do
 if m:IsA("Model") then
 local bones={}
 for _,b in m:GetDescendants() do if b:IsA("Bone") then bones[b.Name]=b rest[b]=b.CFrame end end
 m.DescendantAdded:Connect(function(d) if d:IsA("Bone") then bones[d.Name]=d rest[d]=d.CFrame end end)
 table.insert(actors,{m,m:GetPivot(),bones})
 elseif m:GetAttribute("Wind") then table.insert(trees,{m,m.CFrame})
 elseif m.Name=="Stardust" then table.insert(glints,{m,m.CFrame}) end
end
local elapsed=0
game:GetService("RunService").Heartbeat:Connect(function(dt)
 elapsed+=dt
 if elapsed<.05 or not workspace.CurrentCamera then return end
 elapsed=0
 local t=time()
 local eye=workspace.CurrentCamera.CFrame.Position
 for i,a in actors do
 local m,cf,b=a[1],a[2],a[3]
 if not b.head or not b.head.Parent then
 for _,joint in m:GetDescendants() do
 if joint:IsA("Bone") then b[joint.Name]=joint rest[joint]=rest[joint] or joint.CFrame end end
 end
 local fly=m.Name=="Butterfly"
 if not fly and (eye-cf.Position).Magnitude>100 then continue end
 if fly then
 m:PivotTo(cf*CFrame.new(2.4*sin(t*.78),.54*sin(t*2.7),.7*sin(t*1.56))*rot(0,.35*sin(t),.1*sin(t*2)))
 end
 local u=t+i*1.75
 local wave=sin(u*2.3)
 if b.head then b.head.CFrame=rest[b.head]*rot(.11*wave,.32*sin(u*1.35),.12*sin(u)) end
 if b.tail then b.tail.CFrame=rest[b.tail]*rot(0,.55*sin(u*4),.15*wave) end
 for j,side in {"L","R"} do
 local s=j==1 and 1 or -1
 local wing=b["wing"..side]
 if wing then wing.CFrame=rest[wing]*rot(0,s*(fly and .84*sin(t*10) or .34*wave),s*.13*wave) end
 local ear=b["ear"..side]
 if ear then ear.CFrame=rest[ear]*rot(.14*wave,0,s*.22*sin(4*u)*math.max(0,sin(u))) end
 end
 if m.Name=="Frog" or m.Name=="Bunny" then
 local hop=math.max(0,sin(u*1.4))^6
 m:PivotTo(cf+CFrame.identity.UpVector*hop*1.35)
 end
 end
 for i,a in trees do if (eye-a[2].Position).Magnitude<105 then a[1].CFrame=a[2]*rot(.026*sin(t+i),0,.055*sin(t*1.55+i)) end end
 if eye.Magnitude<80 then for i,a in glints do
 a[1].CFrame=a[2]*CFrame.new(0,.65*sin(t*1.7+i),0)*rot(0,t+i,0)
 a[1].Transparency=.45+.4*sin(t*3+i)
 end end
end)

local r={}
for _,name in {"PickAnswer","TableState"} do
 if game:GetService("RunService"):IsServer() and not script:FindFirstChild(name) then
 local e=Instance.new("RemoteEvent") e.Name=name e.Parent=script end
 r[name]=script:WaitForChild(name)
end
return r

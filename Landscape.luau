local park=workspace.RiddlePark
local V=Vector3.new
local C=CFrame.new
local trees={}
for i,d in game.HttpService:JSONDecode([==[[["rbxassetid://112594697294528",[21.601112365722658,18.040870666503908,12.593718528747559],[0,12.35700798034668,0,0.9999991059303284,0,0,0,0.9999996423721314,0,0,0,1] ],["rbxassetid://130424216431074",[10.480677604675293,14.904327392578125,3.8791801929473879],[0.5651473999023438,7.45197868347168,0.01276397705078125,0.9999991059303284,0,0,0,0.9999996423721314,0,0,0,1] ],["rbxassetid://84704261997757",[21.343870162963868,9.562678337097168,10.544659614562989],[0,12.170969009399414,0.0002593994140625,-5.960498583590379e-8,0,-1,0,1,0,1,0,-5.960498583590379e-8] ],["rbxassetid://87451308404397",[13.633769035339356,11.982376098632813,3.8621885776519777],[-1.3639907836914063,5.9911041259765629,-0.1378173828125,-5.960498583590379e-8,0,-1,0,1,0,1,0,-5.960498583590379e-8] ]] ]==]) do
 local m=game.AssetService:CreateMeshPartAsync(Content.fromUri(d[1]),{})
 m.Size=V(unpack(d[2])) m.CFrame=C(unpack(d[3])) m.Anchored=true m.CanCollide=false m.CanQuery=false m.CanTouch=false m.CastShadow=false m.Color=Color3.fromRGB(170,90,53)
 trees[i]=m
end
local count=0
local function tree(pos,scale)
 count+=1
 local cf=C(pos)*CFrame.Angles(0,count*2.4,0)
 local start=count%2*2+1
 for i=start,start+1 do
 local p=trees[i]:Clone() p.Name="Orchard" p.Size*=scale
 p.CFrame=cf*C(p.Position*scale)*p.CFrame.Rotation
 if i==start then p.Color=Color3.fromHex(({"46AA3C","FFA0C3","64C34B","EB8228","6EBE46"})[count%5+1]) end p.Parent=park
 end
end
local lawn=park.Lawn lawn.Size=V(1150,1,1150) lawn.Position=V(0,-.4,0) lawn.Material=Enum.Material.Plastic lawn.TopSurface=Enum.SurfaceType.Studs lawn.Color=Color3.fromRGB(90,200,70)
workspace.Baseplate.Position=V(0,-workspace.Baseplate.Size.Y/2-2,0)
for _,p in park:GetChildren() do
 if p.Name=="Path" then p.Material=Enum.Material.Plastic p.TopSurface=Enum.SurfaceType.Studs p.Color=Color3.fromRGB(225,225,230) p.Size=V(7,.2,108) p.Position+=V(0,.2,0)
 elseif p.Name=="Ring" and p.Size.X==.2 and p.Size.Y>18 then p.Position=V(p.Position.X,.3,p.Position.Z) p.Color=Color3.fromRGB(240,235,220)
 elseif p.Name=="Crown" then tree(p.Position-V(0,10,0),1) p:Destroy()
 elseif p.Name=="Leaves" or (p.Name=="Ring" and p.Size.X==8) then p:Destroy()
 elseif p.Name=="Petal" then p.Shape=Enum.PartType.Cylinder p.Size=V(.55,3.4,3.4) p.CFrame*=CFrame.Angles(0,math.pi/2,0)
 elseif p.Name=="Hills" then p.Color=Color3.fromHex("549E85") end end
for _,x in {-1,1} do for _,z in {-1,1} do
 tree(V(15*x,0,13*z),.68) tree(V(29*x,0,44*z),.73)
 for k=1,5 do tree(V(x*k*12,0,z*64),1.25) end
end end
local rng=Random.new(76)
for i=1,30 do
 local a=i*math.pi/15 local h=rng:NextNumber(45,115)
 local center=V(math.sin(a)*160,0,math.cos(a)*160)
 for j=1,2 do
 local p=Instance.new("Part") p.Name="Peak" p.Anchored=true p.CanCollide=false p.CanTouch=false p.CastShadow=false
 local w=j==1 and h or h*.31
 p.Size=V(w,w,w) p.CFrame=C(center+V(0,j==1 and 0 or h*.51,0))*CFrame.Angles(0,a,math.pi/4)
 p.Color=j==1 and Color3.fromHex(i%2==0 and "6984AC" or "748DB9") or Color3.fromHex("F4F8FF") p.Material=Enum.Material.SmoothPlastic p.Parent=park
 end end
local cl=Instance.new("Clouds",workspace.Terrain) cl.Cover=.52 cl.Density=.65
local at=game.Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere",game.Lighting)
at.Density=.33 at.Haze=1.6 at.Color=Color3.fromHex("CFEAFF")
workspace.CurrentCamera.CFrame=CFrame.lookAt(V(0,10,46),V(0,6,0))
return count
